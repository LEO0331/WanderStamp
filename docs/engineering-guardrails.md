# Engineering guardrails

PRs targeting main and Pages deployments call the same reusable workflow,
`.github/workflows/verify.yml`. Pages build and deploy depend on successful
verification, including manual dispatches on main. No production Firebase
credentials are used by verification. The deploy job retains its existing
limited Pages permissions and App Check site-key configuration.

## Required checks

- Flutter 3.47.2: locked dependency resolution, Dart formatting, analyzer,
  architecture checker and unit/widget tests.
- Node 22: lockfile install, ESLint correctness checks, initial strict
  TypeScript checkJs coverage of rateLimit.js and projection.js, and npm audit (high/critical).
  The other backend modules are linted but are not yet under checkJs. The npm audit gate covers the backend lockfile, not Dart advisories or tool-only transitive packages.
- Local Firestore emulator: separate firebase.ci.json, loopback only,
  demo-wanderstamp project, isolated synthetic test projects. test:ci rejects
  a missing/non-loopback emulator; it must not silently skip the rules,
  migration or transaction suites.
- Headless Chrome integration journeys: mocked FirebaseService and AuthProvider,
  with offline map tiles. These do not replace real emulator backend tests or
  establish end-to-end production Firebase integration.
- Flutter Web release compilation. Pages deployment rebuilds with its public
  App Check site key after verification.

Local commands (Bash, Flutter 3.47.2, Node 22, Java 21, Python 3):

```sh
bash init.sh
# Start compatible ChromeDriver on port 4444 in a separate terminal.
flutter drive --no-pub --driver=test_driver/integration_test.dart --target=integration_test/app_e2e_test.dart -d web-server --browser-name=chrome --headless
```

The tool versions (Firebase CLI, TypeScript, ESLint) are explicitly pinned in
commands; their tool-only transitive dependencies are not locked by the app
lockfiles. No new runtime dependencies are introduced.

The architecture checker enforces direct import/export boundaries, not a full
Dart AST/security analysis. The shared Postcard model remains a privacy
refactoring target for PR B. Firestore Rules and callable authorization remain
the actual security boundary.

## Repository enforcement

Branch protection is a separate repository setting; it is not enabled by this
PR. After CI is green, require the shared workflow's four job checks for main,
require branches to be up to date, and prohibit bypass/direct pushes as
appropriate. Until then, verification prevents Pages deployment on a failing
revision but does not prevent someone from merging or pushing directly.

Do not merge before reviewing all checks. Production Functions, Rules, data
migration, secrets, Firebase project configuration, and branch settings are
outside this change.
