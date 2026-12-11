'use strict';
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {spawnSync} = require('node:child_process');

const root = path.resolve(__dirname, '../..');
const source = path.join(root, 'functions');
const cases = [
  ['lifecycle.js', 'if (current === target) return true;', 'if (current === target) return false;'],
  ['projection.js', "status === 'received' && data.showOnWall === true &&", "status === 'received' &&"],
  ['projection.js', '    stage,', '    stage, address: data.address,'],
];
const temp = fs.mkdtempSync(path.join(root, '.mutation-'));
try {
  for (const name of ['lifecycle.js', 'projection.js', 'validation.js', 'lifecycle.test.js']) {
    fs.copyFileSync(path.join(source, name), path.join(temp, name));
  }
  fs.symlinkSync(path.join(source, 'node_modules'), path.join(temp, 'node_modules'), 'junction');
  const run = () => spawnSync(process.execPath, ['--test', path.join(temp, 'lifecycle.test.js')], {
    encoding: 'utf8', timeout: 30000,
  });
  assert.equal(run().status, 0, 'Unmodified contract must pass');
  for (const [name, original, mutant] of cases) {
    const file = path.join(temp, name);
    const baseline = fs.readFileSync(file, 'utf8');
    assert.ok(baseline.includes(original), 'Mutation target changed');
    fs.writeFileSync(file, baseline.replace(original, mutant));
    const result = run();
    fs.writeFileSync(file, baseline);
    assert.equal(result.status, 1, 'Mutant must fail: ' + name);
    assert.match(result.stdout, /ERR_ASSERTION/, 'Mutant must fail an assertion, not setup');
    console.log('Killed critical mutant:', name, original);
  }
} finally {
  fs.rmSync(temp, {recursive: true, force: true});
}
