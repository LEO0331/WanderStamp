# Runtime and production reliability

## Operation contract

- The web request form retains only a cryptographically random 256-bit operation key in tab session storage until a successful response. If storage is unavailable, it is retained in memory. Retry the same normalized details; a changed payload under the same key is rejected. No addresses or receipt tokens are persisted by this mechanism. Clearing tab storage, changing tabs or using an old client can lose deduplication identity.
- The backend hashes the operation key for the private request-outcome index, HMACs the normalized payload with the key, and writes the index, private record, public projection, mapping and receipt credential in one transaction. Replays return the original public ID. Deletion replaces the outcome with a non-identifying tombstone to prevent resurrection. Old clients without keys retain legacy non-idempotent behavior until retired.
- Receipt recovery is opt-in: the original private receipt bearer can retrieve the same committed feedback credential within one hour; it cannot transition the lifecycle again. Feedback retries must use the original token and identical normalized feedback. The outcome is replayed, not rewritten. Different feedback is rejected. Manual admin receipt does not create a recovery credential.
- Recovery collections are denied to clients by the existing catch-all Firestore Rules. Explicit expiration checks apply even without TTL. Configure TTL on expiresAt for postcardReceiptOutcomes and postcardFeedbackOutcomes during operator rollout; do not set TTL on request tombstones. Deletion removes recovery records and strips request-outcome links. Review retention/cost and secret rotation separately.
- Traffic limits still apply to recovery attempts. The client times out after 30 seconds and offers a retry with the same operation identity. No automatic unbounded retry or backoff loop.

## Read budgets

The recent tracker and topic insights each read at most 100 public records per query/listener snapshot. A stable stream avoids re-subscribing for every UI rebuild. Explicit lookup reads at most 20 matches for a short code, or one document for a full public ID. Shared links now use the full public ID; legacy codes remain supported when trackingCode is populated. Counts/queue positions are recent-window estimates; targeted lookup omits queue rank. Limits are client-side cost controls, not a server-enforced global quota; legacy clients and direct public Firestore queries are not constrained by this change.

## Verification and release

- Before/after-commit injected failures, concurrent replay, changed-payload rejection, expiry and deletion are covered against the demo Firestore Emulator. Logging has an allowlisted operation/outcome/duration schema, never request data, tokens, IDs, raw exception text or IP. Firebase platform logs are not controlled by this application schema.
- Three critical source mutations must be killed by assertions, and an exhaustive finite lifecycle abstraction checks reachable-state invariants. This is not exhaustive mutation coverage or a proof of the production system.
- Release budgets start at 80 MiB raw output, 25 MiB gzip tar estimate and 8 MiB main.dart.js, relative to the audit's ~13.56 MiB artifact. CI reports exact measured sizes. Recalibrate from successful builds rather than silently relaxing budgets.
- The packaged build includes a revision/hash manifest. A separate post-deploy job fetches the live manifest and critical files (index, bootstrap, main JS) and verifies the manifest digest against the build job and the exact Git SHA; a mismatch fails the workflow. It does not perform live writes or prove full production Firebase integration. Non-critical assets are recorded but not all downloaded by the smoke job.

## Operator rollout

Deploy and test the new callable Functions in staging before publishing the new client: old deployed Functions reject new operationId/recover fields. Coordinate Functions and Pages release, enable TTL policies, confirm App Check and Rules remain correctly configured, monitor sanitized operation outcomes, and inspect the independent smoke job. Do not merge or deploy until the mandatory checks pass. No production settings were changed by this PR.
