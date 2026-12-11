# Domain and privacy contracts

The client uses separate PublicPostcard and PrivatePostcard types. The public model has no recipient name, address, gift details or receipt credential. Public UI uses PublicFirebaseService, a restricted facade without admin reads or management calls. Public UI imports of private models, the unrestricted FirebaseService and admin UI are rejected. The Firestore Rules and callable authorization remain authoritative.

## Lifecycle

The canonical JourneyStage enum and backend lifecycle module derive the existing wire status from a single stage. The shared fixture at contracts/postcard-lifecycle.json covers the 25 state pairs and legacy parsing.

- requested → writing → packed → sent → received.
- Admin may skip preparation stages or mark directly as sent (existing Locate & Send operation).
- Only sent can advance to received, either by authorized admin or single-use receipt confirmation.
- Same-stage metadata updates are allowed; backward transitions and reopening received are rejected. No privileged correction/reopen endpoint is introduced.
- Validation occurs inside the Firestore transaction, before any credential mutation. Both documents receive the same canonical state.
- Legacy recognized sent/received status wins over stage; otherwise valid preparation stages are accepted, contradictory/malformed stage defaults to requested. Optional malformed values are discarded rather than crashing the whole stream. Missing historical sent dates remain readable. Existing data is not bulk rewritten; writes normalize the touched records.

## Tracking

Preserve the existing W-XXXX code and legacy suffix fallback. Short-code collisions show all matching records and an explicit warning; exact full public document ID takes precedence. Expanded public cards display the full public ID. Neither short nor full public IDs are receipt credentials. Tracking no longer searches recipient names.

## Release

PR B changes both Flutter and Cloud Functions. Before exposing the new UI, review and deploy the Functions to the intended staging project, verify lifecycle and receipt behavior, then coordinate the production Functions rollout and Pages release. No Firebase rules, credentials, config, or production data are changed by the PR itself. The older client can still use the same wire fields and operations, but illegal transitions are rejected by the updated Functions. No PR C retry/idempotency changes are included.
