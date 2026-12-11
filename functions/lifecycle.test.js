'use strict';

const assert = require('node:assert/strict');
const test = require('node:test');
const {stages, decodeStage, statusFor, canAdvance} = require('./lifecycle');
const {projectPostcard, topics} = require('./projection');
const {requestInput} = require('./validation');
const fixture = require('../contracts/postcard-lifecycle.json');

test('shared lifecycle contract exhaustively covers all state pairs', () => {
  assert.deepEqual(stages, fixture.states.map(({stage}) => stage));
  for (const {stage, status} of fixture.states) assert.equal(statusFor(stage), status);
  assert.equal(fixture.transitions.length, stages.length ** 2);
  for (const {from, to, allowed} of fixture.transitions) {
    assert.equal(canAdvance(from, to), allowed, from + ' -> ' + to);
  }
  assert.equal(canAdvance('bad', 'sent'), false);
  for (const {status, stage, expected} of fixture.legacy) {
    assert.equal(decodeStage(status, stage), expected);
    assert.equal(projectPostcard({status, stage}).stage, expected);
  }
});

test('request kind contract retains existing wire values', () => {
  for (const requestType of fixture.requestKinds) {
    const input = {name: 'synthetic', address: 'synthetic', topic: [...topics][0], requestType};
    if (requestType === 'gift') input.giftFromName = 'synthetic';
    assert.equal(requestInput(input).requestType, requestType);
  }
  assert.throws(() => requestInput({requestType: 'unknown'}), {code: 'invalid-argument'});
});

test('generated projections exclude private and unknown keys across all lifecycle states', () => {
  const allowed = new Set(['trackingCode','status','stage','topic','campaign','requestDate',
    'sentDate','lat','lng','sentCity','travelerNote','travelerPhotoUrl','etaDays',
    'showOnWall','recipientMessage','recipientReaction']);
  const privateKeys = ['receiverName','address','receiptToken','publicId','giftFromName',
    'giftMessage','requestType','feedbackTokenHash','privateId','unknownField'];
  for (const {status, stage} of fixture.states) {
    for (const consent of [true, false, null, 'true']) {
      for (const value of ['private-marker', {nested: 'private-marker'}, ['private-marker'], 123]) {
        const input = Object.fromEntries(privateKeys.map(key => [key, value]));
        const projection = projectPostcard({...input, status, stage,
          showOnWall: consent, recipientMessage: 'synthetic feedback', recipientReaction: '❤️'});
        assert.ok(Object.keys(projection).every(key => allowed.has(key)));
        assert.ok(privateKeys.every(key => !Object.hasOwn(projection, key)));
        assert.ok(!JSON.stringify(projection).includes('private-marker'));
        assert.equal(projection.showOnWall === true, stage === 'received' && consent === true);
      }
    }
  }
});
