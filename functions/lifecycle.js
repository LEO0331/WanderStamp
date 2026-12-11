'use strict';

const stages = Object.freeze(['requested', 'writing', 'packed', 'sent', 'received']);
const preparation = stages.slice(0, 3);

/** @param {unknown} stage */
function statusFor(stage) {
  return stage === 'sent' || stage === 'received' ? stage : 'pending';
}

/**
 * Existing status is authoritative. Missing or malformed preparation stages
 * fall back to requested; a contradictory stage never promotes a record.
 * @param {unknown} status
 * @param {unknown} stage
 */
function decodeStage(status, stage) {
  if (status === 'sent' || status === 'received') return status;
  return typeof stage === 'string' && preparation.includes(stage)
    ? stage : 'requested';
}

/** @param {string} from @param {string} to */
function canAdvance(from, to) {
  const current = stages.indexOf(from);
  const target = stages.indexOf(to);
  if (current < 0 || target < 0) return false;
  if (current === target) return true;
  // Admin shipment can skip preparation steps; receipt requires shipment.
  return current < 3 ? target > current && target <= 3
    : current === 3 && target === 4;
}

module.exports = {stages, statusFor, decodeStage, canAdvance};
