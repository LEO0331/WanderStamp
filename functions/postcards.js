const {createHash, createHmac, randomBytes, timingSafeEqual} = require('node:crypto');
const {FieldValue, Timestamp} = require('firebase-admin/firestore');
const {HttpsError} = require('firebase-functions/v2/https');
const {projectPostcard} = require('./projection');
const {decodeStage, statusFor, canAdvance} = require('./lifecycle');
const {
  requestInput, receiptInput, feedbackInput, managementInput, tokenPattern,
} = require('./validation');

const hourMs = 60 * 60 * 1000;
const hashToken = (token) => createHash('sha256').update(token).digest('hex');
const fingerprint = (key, value) => createHmac('sha256', key).update(JSON.stringify(value)).digest('hex');
const newToken = () => randomBytes(32).toString('base64url');

function tokenMatches(expected, actual) {
  return typeof expected === 'string' && tokenPattern.test(expected) &&
    timingSafeEqual(Buffer.from(expected, 'ascii'), Buffer.from(actual, 'ascii'));
}

function unavailableReceipt() {
  return new HttpsError('failed-precondition', 'This receipt code is unavailable.');
}

function createPostcardHandlers(db, limitTraffic, now = Date.now, fault = async () => {}) {
  const postcards = db.collection('postcards');
  const tracking = db.collection('postcardTracking');
  const projections = db.collection('postcardProjection');
  const receipts = db.collection('postcardReceipts');
  const feedbackTokens = db.collection('postcardFeedbackTokens');

  const requests = db.collection('postcardRequestOutcomes');
  const receiptOutcomes = db.collection('postcardReceiptOutcomes');
  const feedbackOutcomes = db.collection('postcardFeedbackOutcomes');

  // Test-only injectable fault boundaries. Production supplies no hook.
  async function commit(operation, body) {
    const result = await db.runTransaction(async tx => {
      const value = await body(tx);
      await fault(operation, 'before-commit');
      return value;
    });
    await fault(operation, 'after-commit');
    return result;
  }

  async function readPair(tx, id) {
    const privateRef = postcards.doc(id);
    const [postcard, mapping] = await Promise.all([
      tx.get(privateRef),
      tx.get(projections.doc(id)),
    ]);
    if (!postcard.exists || !mapping.exists) return null;
    return {
      privateRef,
      publicRef: tracking.doc(mapping.get('publicId')),
      data: postcard.data(),
    };
  }

  function writePair(tx, pair, updates) {
    const data = {...pair.data, ...updates};
    const stage = decodeStage(data.status, data.stage);
    const lifecycle = {status: statusFor(stage), stage};
    Object.assign(data, lifecycle);
    tx.update(pair.privateRef, {...updates, ...lifecycle});
    tx.set(pair.publicRef, projectPostcard(data));
  }

  async function submitPostcard(request) {
    const input = requestInput(request.data);
    await limitTraffic('request', request, 12);
    const privateRef = postcards.doc();
    const publicRef = tracking.doc();
    const publicId = publicRef.id;
    const receiptToken = newToken();
    const data = {
      ...input,
      publicId,
      trackingCode: publicId.slice(-4).toUpperCase(),
      receiptToken,
      status: 'pending',
      stage: 'requested',
      requestDate: FieldValue.serverTimestamp(),
    };

    const operationId = request.data.operationId;
    const requestHash = operationId ? hashToken(operationId) : null;
    const outcomeRef = requestHash ? requests.doc(requestHash) : null;
    const digest = operationId ? fingerprint(operationId, input) : null;
    return commit('submit', async tx => {
      if (outcomeRef) {
        const outcome = await tx.get(outcomeRef);
        if (outcome.exists) {
          if (outcome.get('deleted') === true || outcome.get('digest') !== digest) {
            throw new HttpsError('failed-precondition', 'This request cannot be retried with different details.');
          }
          return {publicId: outcome.get('publicId')};
        }
        data.requestOutcomeHash = requestHash;
        tx.create(outcomeRef, {digest, publicId});
      }
      tx.create(privateRef, data);
      tx.create(publicRef, projectPostcard(data));
      tx.create(projections.doc(privateRef.id), {publicId});
      tx.create(receipts.doc(hashToken(receiptToken)), {postcardId: privateRef.id});
      return {publicId};
    });
  }

  async function confirmPostcard(request) {
    const token = receiptInput(request.data);
    await limitTraffic('receipt', request, 60);
    const receiptRef = receipts.doc(hashToken(token));
    const feedbackToken = newToken();
    const feedbackHash = hashToken(feedbackToken);

    const recover = request.data.recover === true;
    const outcomeRef = receiptOutcomes.doc(receiptRef.id);
    return commit('receipt', async tx => {
      const outcome = recover ? await tx.get(outcomeRef) : null;
      if (outcome?.exists) {
        if (outcome.get('expiresAt').toMillis() <= now()) throw unavailableReceipt();
        return {feedbackToken: outcome.get('feedbackToken')};
      }
      const receipt = await tx.get(receiptRef);
      if (!receipt.exists) throw unavailableReceipt();
      const id = receipt.get('postcardId');
      const pair = await readPair(tx, id);
      if (pair?.data.status !== 'sent' || !tokenMatches(pair.data.receiptToken, token)) {
        throw unavailableReceipt();
      }
      writePair(tx, pair, {
        status: 'received',
        stage: 'received',
        receiptToken: FieldValue.delete(),
        feedbackTokenHash: feedbackHash,
        ...(recover ? {receiptOutcomeHash: receiptRef.id} : {}),
      });
      tx.delete(receiptRef);
      const expiresAt = Timestamp.fromMillis(now() + hourMs);
      tx.create(feedbackTokens.doc(feedbackHash), {postcardId: id, expiresAt});
      if (recover) tx.create(outcomeRef, {feedbackToken, expiresAt});
      return {feedbackToken};
    });
  }

  async function submitPostcardFeedback(request) {
    const {token, feedback} = feedbackInput(request.data);
    await limitTraffic('feedback', request, 60);
    const tokenHash = hashToken(token);
    const tokenRef = feedbackTokens.doc(tokenHash);
    const recover = request.data.recover === true;
    const outcomeRef = feedbackOutcomes.doc(tokenHash);
    const digest = fingerprint(token, feedback);
    return commit('feedback', async tx => {
      const outcome = recover ? await tx.get(outcomeRef) : null;
      if (outcome?.exists) {
        if (outcome.get('expiresAt').toMillis() <= now() || outcome.get('digest') !== digest) {
          throw unavailableReceipt();
        }
        return {ok: true};
      }
      const feedbackDoc = await tx.get(tokenRef);
      if (!feedbackDoc.exists || feedbackDoc.get('expiresAt').toMillis() <= now()) {
        throw unavailableReceipt();
      }
      const pair = await readPair(tx, feedbackDoc.get('postcardId'));
      if (pair?.data.status !== 'received' || pair.data.feedbackTokenHash !== tokenHash) {
        throw unavailableReceipt();
      }
      writePair(tx, pair, {...feedback, feedbackTokenHash: FieldValue.delete(),
        ...(recover ? {feedbackOutcomeHash: tokenHash} : {})});
      tx.delete(tokenRef);
      if (recover) tx.create(outcomeRef, {digest, expiresAt: Timestamp.fromMillis(now() + hourMs)});
      return {ok: true};
    });
  }

  async function managePostcard(request) {
    if (request.auth?.token?.admin !== true) {
      throw new HttpsError('permission-denied', 'Administrator access is required.');
    }
    const {id, action, updates: requestedUpdates} = managementInput(request.data);

    await db.runTransaction(async (tx) => {
      const pair = await readPair(tx, id);
      if (!pair) throw new HttpsError('not-found', 'This postcard is unavailable.');
      const {data, privateRef, publicRef} = pair;
      const updates = {...requestedUpdates};

      if (action === 'delete') {
        if (data.requestOutcomeHash) tx.set(requests.doc(data.requestOutcomeHash), {deleted: true});
        if (data.receiptOutcomeHash) tx.delete(receiptOutcomes.doc(data.receiptOutcomeHash));
        if (data.feedbackOutcomeHash) tx.delete(feedbackOutcomes.doc(data.feedbackOutcomeHash));
        if (data.receiptToken) tx.delete(receipts.doc(hashToken(data.receiptToken)));
        if (data.feedbackTokenHash) tx.delete(feedbackTokens.doc(data.feedbackTokenHash));
        tx.delete(publicRef);
        tx.delete(projections.doc(id));
        tx.delete(privateRef);
        return;
      }
      const current = decodeStage(data.status, data.stage);
      const target = updates.stage ?? current;
      if (!canAdvance(current, target)) {
        throw new HttpsError('failed-precondition', 'This journey transition is not allowed.');
      }
      updates.stage = target;
      updates.status = statusFor(target);
      if (updates.status === 'sent') {
        if (data.sentDate == null) updates.sentDate = FieldValue.serverTimestamp();
        if (!data.receiptToken) {
          const receiptToken = newToken();
          updates.receiptToken = receiptToken;
          tx.create(receipts.doc(hashToken(receiptToken)), {postcardId: id});
        }
      }
      if (updates.status === 'received' && data.receiptToken) {
        tx.delete(receipts.doc(hashToken(data.receiptToken)));
        updates.receiptToken = FieldValue.delete();
      }
      if (updates.status !== 'received' && data.feedbackTokenHash) {
        tx.delete(feedbackTokens.doc(data.feedbackTokenHash));
        updates.feedbackTokenHash = FieldValue.delete();
      }
      if (Object.keys(updates).length) writePair(tx, pair, updates);
    });
    return {ok: true};
  }

  return {submitPostcard, confirmPostcard, submitPostcardFeedback, managePostcard};
}

module.exports = {createPostcardHandlers};
