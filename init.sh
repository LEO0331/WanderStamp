#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze --no-pub
python3 -m unittest discover -s scripts -p 'test_*.py'
python3 scripts/check_architecture.py
flutter test --no-pub
npm --prefix functions ci
npm --prefix functions run lint
npm --prefix functions run typecheck
npm --prefix functions run test:mutations
npm --prefix functions audit --audit-level=high
npm exec --yes --package=firebase-tools@15.0.0 -- firebase --config firebase.ci.json emulators:exec --project demo-wanderstamp --only firestore "npm --prefix functions run test:ci"
flutter build web --release --no-pub --base-href "/WanderStamp/"

echo "Local checks passed. Run the Chrome integration command in docs/engineering-guardrails.md separately."
