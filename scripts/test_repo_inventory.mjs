import assert from 'node:assert/strict';
import { mkdtemp, mkdir, readFile, writeFile, rm } from 'node:fs/promises';
import { execFileSync, spawnSync } from 'node:child_process';
import os from 'node:os';
import path from 'node:path';

const root = await mkdtemp(path.join(os.tmpdir(), 'repo-inventory-test-'));
const repo = path.join(root, 'repo');
const cache = path.join(root, 'cache');
const output = path.join(root, 'github-output');
await mkdir(repo, { recursive: true });
const git = (args) => execFileSync('git', args, { cwd: repo, encoding: 'utf8', stdio: 'pipe' }).trim();
const script = new URL('./update_repo_inventory.mjs', import.meta.url);
const env = { ...process.env, REPO_INVENTORY_DIR: cache, GITHUB_REF_NAME: 'main', GITHUB_OUTPUT: output, RUNNER_TEMP: root };
async function runInventory() {
  const result = spawnSync(process.execPath, [script.pathname], { cwd: repo, env, encoding: 'utf8' });
  if (result.status !== 0) throw new Error(result.stderr || result.stdout);
  return JSON.parse(await readFile(path.join(cache, 'inventory.json'), 'utf8'));
}
try {
  git(['init']);
  git(['config', 'user.name', 'Inventory Test']);
  git(['config', 'user.email', 'inventory@example.invalid']);
  await mkdir(path.join(repo, 'lib'));
  await writeFile(path.join(repo, 'lib/a.dart'), 'class A {}');
  await writeFile(path.join(repo, 'lib/b.dart'), 'class B {}');
  git(['add', '.']);
  git(['commit', '-m', 'initial']);
  let manifest = await runInventory();
  assert.equal(manifest.initialInventory, true);
  assert.ok(manifest.pathCount >= manifest.changedPaths.length);
  assert.deepEqual(manifest.changedPaths, ['lib/a.dart', 'lib/b.dart']);

  await writeFile(path.join(repo, 'lib/a.dart'), 'class A { int value = 1; }');
  await writeFile(path.join(repo, 'lib/c.dart'), 'class C {}');
  git(['add', '.']);
  git(['commit', '-m', 'change two paths']);
  manifest = await runInventory();
  assert.equal(manifest.initialInventory, false);
  assert.ok(manifest.pathCount >= manifest.changedPaths.length);
  assert.deepEqual(manifest.changedPaths, ['lib/a.dart', 'lib/c.dart']);
  assert.deepEqual(manifest.deletedPaths, []);

  manifest = await runInventory();
  assert.deepEqual(manifest.changedPaths, []);
  assert.deepEqual(manifest.deletedPaths, []);

  git(['rm', 'lib/b.dart']);
  git(['commit', '-m', 'remove one path']);
  manifest = await runInventory();
  assert.ok(manifest.pathCount >= manifest.deletedPaths.length);
  assert.ok(manifest.deletedPaths.includes('lib/b.dart'));
  console.log('PASS: initial repository inventory is saved once; later runs update only changed/deleted paths.');
} finally {
  await rm(root, { recursive: true, force: true });
}
