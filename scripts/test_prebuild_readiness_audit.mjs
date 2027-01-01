import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, rm } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { readFile } from 'node:fs/promises';
import { findDuplicateUiIdentities } from './audit_duplicate_ui.mjs';

const source = await readFile(new URL('./prebuild_readiness_audit.mjs', import.meta.url), 'utf8');
assert.ok(source.includes(String.raw`/(?:import|export|part)\s+`), 'Dart import regex must use a real whitespace matcher.');
assert.ok(source.includes(String.raw`/^(<<<<<<<|=======|>>>>>>>)\s*$/m`), 'Conflict marker regex must use a real whitespace matcher.');
assert.ok(!source.includes(String.raw`\\s+`), 'Dart import regex must not be double escaped.');
assert.ok(!source.includes(String.raw`\\s*`), 'Conflict marker regex must not be double escaped.');
assert.ok(source.includes(String.raw`UnimplementedError\s*\(`), 'UnimplementedError detector must use real whitespace and parenthesis matchers.');
assert.ok(!source.includes(String.raw`UnimplementedError\\s`), 'UnimplementedError detector must not be double escaped.');
const root = await mkdtemp(path.join(os.tmpdir(), 'duplicate-ui-audit-'));
try {
  await mkdir(path.join(root, 'lib/screens'), { recursive: true });
  await writeFile(path.join(root, 'lib/screens/one.dart'), "const a = ValueKey<String>('header');\nconst b = Key('content');\n");
  await writeFile(path.join(root, 'lib/screens/two.dart'), "const a = ValueKey<String>('header');\n");
  await writeFile(path.join(root, 'lib/screens/duplicate.dart'), "const a = Key('same');\nconst b = ValueKey('same');\n");
  const findings = await findDuplicateUiIdentities(root);
  assert.equal(findings.length, 1);
  assert.equal(findings[0].file, 'lib/screens/duplicate.dart');
  assert.equal(findings[0].identity, 'same');
  assert.equal(findings[0].firstLine, 1);
  assert.equal(findings[0].duplicateLine, 2);
  console.log('Readiness regex and Duplicate UI identity tests passed.');
} finally { await rm(root, { recursive: true, force: true }); }
