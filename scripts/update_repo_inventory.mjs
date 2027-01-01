import { execFileSync } from 'node:child_process';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';

const run = (args) => execFileSync('git', args, { encoding: 'utf8' }).trim();
const directory = process.env.REPO_INVENTORY_DIR || path.join(process.env.RUNNER_TEMP || '/tmp', 'repo-inventory');
await mkdir(directory, { recursive: true });
const manifestPath = path.join(directory, 'inventory.json');
const headSha = run(['rev-parse', 'HEAD']);
const branch = process.env.GITHUB_REF_NAME || run(['branch', '--show-current']) || 'unknown';
let previous = null;
try { previous = JSON.parse(await readFile(manifestPath, 'utf8')); } catch {}

let paths = [];
let changedPaths = [];
let deletedPaths = [];
let initialInventory = true;
if (previous && previous.version === 1 && previous.branch === branch &&
    /^[a-f0-9]{40}$/i.test(previous.headSha || '') && previous.headSha !== headSha) {
  try {
    run(['merge-base', previous.headSha, headSha]);
    paths = Array.isArray(previous.paths) ? [...previous.paths] : [];
    const changes = run(['diff', '--name-status', previous.headSha + '..' + headSha]).split('\n').filter(Boolean);
    const pathSet = new Set(paths);
    for (const line of changes) {
      const fields = line.split('\t');
      const status = fields[0];
      const oldPath = fields[1];
      const newPath = fields.at(-1);
      if (status.startsWith('D')) {
        pathSet.delete(oldPath);
        deletedPaths.push(oldPath);
      } else {
        if (status.startsWith('R') || status.startsWith('C')) pathSet.delete(oldPath);
        pathSet.add(newPath);
        changedPaths.push(newPath);
      }
    }
    paths = [...pathSet].sort();
    initialInventory = false;
  } catch {
    paths = run(['ls-files', '-z']).split('\0').filter(Boolean).sort();
    changedPaths = [...paths];
  }
} else if (previous && previous.version === 1 && previous.branch === branch && previous.headSha === headSha) {
  paths = Array.isArray(previous.paths) ? [...previous.paths] : [];
  changedPaths = Array.isArray(previous.changedPaths) ? [...previous.changedPaths] : [];
  deletedPaths = Array.isArray(previous.deletedPaths) ? [...previous.deletedPaths] : [];
  initialInventory = false;
} else {
  paths = run(['ls-files', '-z']).split('\0').filter(Boolean).sort();
  changedPaths = [...paths];
}
const manifest = {
  version: 1,
  branch,
  headSha,
  previousSha: previous?.headSha || null,
  initialInventory,
  pathCount: paths.length,
  paths,
  changedPaths: [...new Set(changedPaths)].sort(),
  deletedPaths: [...new Set(deletedPaths)].sort(),
};
await writeFile(manifestPath, JSON.stringify(manifest, null, 2) + '\n', 'utf8');
if (process.env.GITHUB_OUTPUT) {
  const { appendFile } = await import('node:fs/promises');
  await appendFile(process.env.GITHUB_OUTPUT, 'path_count=' + manifest.pathCount + '\n');
  await appendFile(process.env.GITHUB_OUTPUT, 'changed_count=' + manifest.changedPaths.length + '\n');
  await appendFile(process.env.GITHUB_OUTPUT, 'initial_inventory=' + String(manifest.initialInventory) + '\n');
}
console.log('REPOSITORY_INVENTORY ' + JSON.stringify({
  branch, headSha, pathCount: manifest.pathCount,
  changedCount: manifest.changedPaths.length, deletedCount: manifest.deletedPaths.length,
  initialInventory: manifest.initialInventory,
}));
