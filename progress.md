# Session Progress Log

## Current State

**Last Updated:** 2026-12-11
**Active Feature:** PR A — engineering guardrails (in progress; CI evidence pending).

## What's Done

- Created the agent guide, feature tracker, handoff template, and repeatable verification entrypoint.
- Documented the Flutter/Firebase boundaries, privacy invariant, source layout, and required completion gate.
- Replaced Carto's API-key-required map tiles with OpenStreetMap standard tiles and added a regression test for the URL.
- Pushed deployment-trigger commit `4ec6f1d` to `main`; the existing GitHub Pages workflow will rebuild the site.
- Added a README Mermaid architecture diagram covering Flutter routing and state, Firebase service access, Firebase Auth, Firestore, OpenStreetMap tiles, and GitHub Pages deployment. The diagram calls out the private-address boundary and notes that deployed Firestore rules are not stored in this repository.

## What's In Progress

- [x] Attempted the full Flutter verification baseline.

## What's Next

1. Enable Windows Developer Mode to allow Flutter plugin symlinks, add `D:\Practice\flutter\bin` to `PATH`, then run `./init.sh` from a Bash-compatible shell (or run its commands individually).
2. Change `baseline-verification` and `next-request` to `done` only after the full gate passes.
3. Confirm the GitHub Pages workflow for `4ec6f1d` succeeds, then reload the tracking map.

## Blockers / Risks

- Flutter SDK exists at `D:\Practice\flutter` but is not on `PATH`; direct execution reached dependency resolution but Windows Developer Mode is disabled, preventing the plugin symlinks required by the test runner.
- Firebase-dependent integration behavior may require local emulator or valid project configuration; do not substitute production credentials.

## Files Modified This Session

- `AGENTS.md` — Flutter/Firebase agent operating guide.
- `feature_list.json` — current work and dependency state.
- `init.sh` — full verification entrypoint.
- `session-handoff.md` — restartable session template.
- `README.md` — Mermaid architecture diagram and privacy-boundary note.
- `feature_list.json` — architecture documentation completion evidence.

## Evidence of Completion

- [x] Full gate attempted: `flutter pub get && flutter analyze && flutter test && flutter build web`
  - Result: blocked before dependency resolution because PowerShell could not locate `flutter`.
- [ ] Map regression: `flutter test test/views/tracking_map_view_test.dart`
  - Result: blocked because Windows Developer Mode is disabled and Flutter cannot create plugin symlinks.

## Notes for Next Session

Use this file with `session-handoff.md` as the durable resume point; do not rely on prior chat history.

## 2026-10-01 — WanderStamp Repository Rename

- Completed the `wanderstamp-rename` feature. The older sections above describe historical checks; the verification below supersedes their SDK and symlink blockers.
- Updated `README.md`, `.github/workflows/deploy.yml`, and `web/{index.html,manifest.json,robots.txt,sitemap.xml}` for the new repository, Pages path, search metadata, and PWA name.
- Renamed the Dart package to `wander_stamp` in `pubspec.yaml` and updated package imports across `test/` and `integration_test/`. Added `test/repository_branding_test.dart` to guard the deployment URLs and installed PWA name.
- Updated display labels in the Android manifest, iOS/macOS Info.plist files, Linux window titles, and Windows window/resource labels. Updated the map client name in `lib/views/tracking_map_view.dart`.
- Updated local Git origin to `https://github.com/LEO0331/WanderStamp.git`.
- Preserved Firebase configuration, native application/bundle IDs, desktop executable names, tracking IDs, and the existing warmth-related copy. No new dependencies or abstractions were added.
- `pubspec.lock` changed for four existing Flutter SDK-pinned transitive packages (`matcher`, `meta`, `test_api`, `vector_math`) during dependency resolution. The Flutter-generated analysis configuration change was reverted.

Verification used `D:\Practice\flutter\bin\flutter.bat` with SDK/cache and process access:

| Check | Result |
|---|---|
| `flutter pub get` | Passed |
| `flutter analyze --no-pub` | Passed; no issues |
| `flutter test --no-pub` | Passed; all 71 tests, including branding and map regressions |
| `flutter build web --release --no-pub --base-href /WanderStamp/` | Passed |
| Dart formatting check for the new test | Passed |
| Manifest/sitemap parsing, unchanged Firebase/native IDs, `git diff --check` | Passed |

Remaining risks: native platform builds and production Firebase integrations were not run; the live Pages deployment has not been triggered by this session. Existing PWA installations may need reinstalling after the site path changes. The local checkout folder remains `D:\Practice\WarmthFromAfar`.

## 2026-11-16 — Security hardening

- Split public tracking from private recipient data. Added restrictive Firestore Rules, backend-controlled writes, and a dry-run-first migration preserving public tracking codes.
- Enforced the Firebase `admin` claim, introduced separate single-use arrival and feedback credentials, and preserved the original send timestamp on confirmation.
- Added request validation, hourly rate limits, and optional App Check monitoring and enforcement. Rounded public GPS coordinates to a 0.25° grid.
- Pinned Flutter and GitHub Actions and isolated Pages deployment permissions.
- Verification passed for `flutter pub get`, `flutter analyze --no-pub`, all 66 Flutter tests, release Web build with the Pages base path, and all 11 tests against the local Firestore Emulator. `actionlint`, npm audit, and `git diff --check` also passed.
- Firebase production configuration and data require a coordinated cutover before merging into `main`. Existing short codes still track postcards. The operator must send new private confirmation links to recipients who only have a legacy code. Native builds and live smoke tests remain unverified. See [the rollout runbook](docs/security-rollout.md).

## 2026-12-11 — PR A engineering guardrails

- Added a reusable verification workflow for PRs and Pages deployments, including mandatory isolated emulator tests, static checks, npm security audit, browser journeys, and release compilation.
- Added initial strict checked JSDoc for rateLimit.js and source-level architecture import rules. Browser map tiles use offline fixtures.
- Verification is pending on GitHub Actions; no local Flutter/Firestore execution was performed via GitHub MCP. Leave feature in progress until all required gates pass.
- Branch protection and production Firebase changes are explicitly excluded. See docs/engineering-guardrails.md.

- First CI run (ce97c76): backend lint, initial rate limiter typecheck, npm audit (0 vulnerabilities), and all 11 emulator/backend tests passed. Formatting failed on pre-existing test/views/tracking_page_test.dart; corrected the file without bypassing the gate. Updated architecture docs, removed unused HomeNav and legacy Postcard.toMap, and expanded checked JSDoc to projection.js. Final revision verification pending.

## 2026-12-11 — PR B domain correctness and privacy contracts

- PR A was verified by Actions run 48751015403 and merged into main. Added typed public/private postcard models, safe legacy decoding, typed request kinds, dedicated public/admin cards, collision-aware tracking, a canonical backend transition guard, shared contract fixtures and generated privacy checks.
- Backend admin transitions allow forward preparation skips and direct shipment, require sent before received, and reject regressions. Legacy reads normalize status/stage without requiring a destructive migration.
- Production Functions must be deployed separately to activate server-side transitions. No live project changes made. Latest PR B CI pending.

## 2026-12-11 — PR C runtime reliability

- PR B was merged at 8dbd7d7, but its full gate had not passed; inherited formatting/verification debt is not marked complete.
- Added transactional request idempotency, receipt and feedback recovery, deterministic before/after-commit fault injection, bounded public reads, retry UI, privacy-safe telemetry, release manifest/budgets, independent live smoke verification, targeted mutation checks and a finite lifecycle model.
- Verification pending on the PR head. No Firebase project, data, credentials, Rules deployment, TTL policy or repository settings changed. See docs/runtime-reliability.md for compatibility and rollout.
