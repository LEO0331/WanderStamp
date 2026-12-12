const {initializeApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {defineBoolean, defineSecret} = require('firebase-functions/params');
const {HttpsError, onCall} = require('firebase-functions/v2/https');
const {createPostcardHandlers} = require('./postcards');
const {info} = require('firebase-functions/logger');
const {instrument} = require('./observability');
const {createRateLimiter} = require('./rateLimit');

initializeApp();
const db = getFirestore();
const rateLimitKey = defineSecret('POSTCARD_RATE_LIMIT_KEY');
const enforceAppCheck = defineBoolean('ENFORCE_APP_CHECK', {default: false});
const handlers = createPostcardHandlers(
  db,
  createRateLimiter(db, () => rateLimitKey.value()),
);

function callable(operation, handler, secrets = []) {
  return onCall({region: 'us-central1', maxInstances: 4, secrets}, instrument(operation, (request) => {
    if (enforceAppCheck.value() && !request.app) {
      throw new HttpsError('unauthenticated', 'Please reload and try again.');
    }
    return handler(request);
  }, event => info('postcard_callable', event)));
}

exports.submitPostcard = callable('submit', handlers.submitPostcard, [rateLimitKey]);
exports.confirmPostcard = callable('receipt', handlers.confirmPostcard, [rateLimitKey]);
exports.submitPostcardFeedback = callable('feedback', handlers.submitPostcardFeedback, [rateLimitKey]);
exports.managePostcard = callable('manage', handlers.managePostcard);
