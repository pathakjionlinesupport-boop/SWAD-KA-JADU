import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, rm } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { readFile } from 'node:fs/promises';
import { findDuplicateUiIdentities } from './audit_duplicate_ui.mjs';
import { hasIncompletePlaceholder, hasConflictMarkers } from './prebuild_audit_helpers.mjs';

const source = await readFile(new URL('./prebuild_readiness_audit.mjs', import.meta.url), 'utf8');
assert.match(source, /existsWithExactCase/);
assert.match(source, /conflict marker/);
assert.match(source, /tracked\.filter/);
assert.match(source, /process\.execPath, \['--check'/);
assert.equal(hasIncompletePlaceholder(['TODO', 'IMPLEMENT'].join('_')), true);
assert.equal(hasIncompletePlaceholder(['Unimplemented', 'Error'].join('') + '   ('), true);
assert.equal(hasIncompletePlaceholder(['Unimplemented', 'Error'].join('') + 'ish'), false);
assert.equal(hasConflictMarkers('<<<<<<< HEAD\\nconflict\\n>>>>>>> branch'), true);
assert.equal(hasConflictMarkers('ordinary source text'), false);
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
