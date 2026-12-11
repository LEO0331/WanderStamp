'use strict';

const address = process.env.FIRESTORE_EMULATOR_HOST ?? '';
if (!/^127\.0\.0\.1:\d+$/.test(address)) {
  console.error('CI requires a local Firestore emulator at 127.0.0.1.');
  process.exit(1);
}
