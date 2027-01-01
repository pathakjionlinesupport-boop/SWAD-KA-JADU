import { createHash } from 'node:crypto';
import { copyFile, mkdir, readFile, lstat, writeFile } from 'node:fs/promises';
import path from 'node:path';

const root = path.resolve(process.env.GITHUB_WORKSPACE || process.cwd());
const sandbox = path.resolve(process.env.GEMINI_TASK_SANDBOX || path.join(process.env.RUNNER_TEMP || '/tmp', 'gemini-task-sandbox'));
const deny = [
  /(^|\/)\.git(\/|$)/i, /(^|\/)\.github(\/|$)/i, /(^|\/)\.env/i,
  /(^|\/)secrets?(\/|$)/i, /manual.?setting/i, /admin.?work.?registry/i,
  /registry/i, /customer/i, /private/i, /credential/i, /service.?account/i,
];
const allow = [
  /^lib\/services\/[a-z0-9_]+\.dart$/i,
  /^lib\/models\/[a-z0-9_]+\.dart$/i,
  /^lib\/screens\/[a-z0-9_]+\.dart$/i,
  /^lib\/widgets\/[a-z0-9_]+\.dart$/i,
  /^test\/[a-z0-9_]+_test\.dart$/i,
  /^scripts\/[a-z0-9_]+\.mjs$/i,
];
function safePath(value) {
  if (typeof value !== 'string' || value.includes('\\') || value.startsWith('/') || value.split('/').includes('..')) return false;
  const approvedRegistryUi = value === 'lib/screens/admin_work_registry_screen.dart';
  if (!approvedRegistryUi && deny.some((pattern) => pattern.test(value))) return false;
  return allow.some((pattern) => pattern.test(value));
}
export async function createTaskSandbox({ approvedPaths, sourceRoot = root, target = sandbox }) {
  if (!Array.isArray(approvedPaths) || approvedPaths.length < 1 || approvedPaths.length > 30) {
    throw new Error('Active Task must provide 1–30 approved source paths.');
  }
  const unique = [...new Set(approvedPaths)];
  if (unique.length !== approvedPaths.length || unique.some((item) => !safePath(item))) {
    throw new Error('Task path list contains a duplicate or a path outside the safe allowlist.');
  }
  const destination = path.resolve(target);
  if (destination === sourceRoot || destination.startsWith(sourceRoot + path.sep)) {
    throw new Error('Sandbox must be outside the repository checkout.');
  }
  await mkdir(destination, { recursive: true });
  const manifest = [];
  for (const relative of unique) {
    const source = path.resolve(sourceRoot, relative);
    if (!source.startsWith(sourceRoot + path.sep)) throw new Error('Path escaped source root.');
    const info = await lstat(source);
    if (!info.isFile() || info.isSymbolicLink()) throw new Error('Only regular source files may enter the sandbox.');
    const targetFile = path.join(destination, relative);
    await mkdir(path.dirname(targetFile), { recursive: true });
    await copyFile(source, targetFile);
    const bytes = await readFile(targetFile);
    manifest.push({ path: relative, sha256: createHash('sha256').update(bytes).digest('hex') });
  }
  const settings = {
    general: { defaultApprovalMode: 'auto_edit' },
    tools: {
      sandbox: false,
      sandboxAllowedPaths: [],
      sandboxNetworkAccess: false,
      core: ['read_file', 'replace', 'write_file'],
    },
    telemetry: { enabled: false },
  };
  await mkdir(path.join(destination, '.gemini'), { recursive: true });
  await writeFile(path.join(destination, '.gemini', 'settings.json'), JSON.stringify(settings, null, 2));
  await writeFile(path.join(destination, 'approved-manifest.json'), JSON.stringify(manifest, null, 2));
  return { sandbox: destination, manifest };
}
