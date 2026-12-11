'use strict';

const operations = new Set(['submit', 'receipt', 'feedback', 'manage']);
const codes = new Set(['invalid-argument', 'failed-precondition', 'permission-denied',
  'unauthenticated', 'resource-exhausted', 'not-found', 'unavailable',
  'deadline-exceeded', 'aborted', 'internal']);

function instrument(operation, handler, logger, now = Date.now) {
  if (!operations.has(operation)) throw new Error('Unknown operation');
  return async request => {
    const start = now();
    let outcome = 'ok';
    try {
      return await handler(request);
    } catch (error) {
      outcome = codes.has(error?.code) ? error.code : 'internal';
      throw error;
    } finally {
      // Explicit allowlist: never pass a request, exception, token, ID or IP.
      logger({event: 'postcard_callable', operation, outcome,
        durationMs: Math.max(0, now() - start)});
    }
  };
}
module.exports = {instrument};
