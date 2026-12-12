'use strict';
const assert = require('node:assert/strict');
const {test} = require('node:test');
const {instrument} = require('./observability');

test('observability emits only allowlisted fields even on sensitive exceptions', async () => {
  const events = [];
  const marker = 'private-marker';
  let time = 10;
  const log = event => events.push(event);
  const ok = instrument('submit', async () => ({publicId: marker}), log, () => time++);
  await ok({data: {address: marker}, rawRequest: {ip: marker}});
  const bad = instrument('receipt', async () => {
    throw Object.assign(new Error(marker), {code: marker});
  }, log, () => time++);
  await assert.rejects(bad({data: {token: marker}}));
  assert.deepEqual(events, [
    {event: 'postcard_callable', operation: 'submit', outcome: 'ok', durationMs: 1},
    {event: 'postcard_callable', operation: 'receipt', outcome: 'internal', durationMs: 1},
  ]);
  assert.ok(!JSON.stringify(events).includes(marker));
});
