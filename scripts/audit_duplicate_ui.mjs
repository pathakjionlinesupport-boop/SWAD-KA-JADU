import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';
import { pathToFileURL } from 'node:url';

export async function findDuplicateUiIdentities(root = process.cwd()) {
  const screens = path.join(root, 'lib', 'screens');
  const findings = [];
  async function walk(directory) {
    let entries;
    try { entries = await readdir(directory, { withFileTypes: true }); }
    catch (error) {
      if (error.code === 'ENOENT') return;
      throw error;
    }
    for (const entry of entries.sort((a, b) => a.name.localeCompare(b.name))) {
      const absolute = path.join(directory, entry.name);
      if (entry.isDirectory()) await walk(absolute);
      else if (entry.isFile() && entry.name.endsWith('.dart')) {
        const source = await readFile(absolute, 'utf8');
        const seen = new Map();
        const keyPattern = /\b(?:ValueKey|Key)\s*(?:<[^>]+>)?\s*\(\s*(['"])([^'"]+)\1/g;
        for (const match of source.matchAll(keyPattern)) {
          const identity = match[2].trim();
          if (!identity) continue;
          const line = source.slice(0, match.index).split('\n').length;
          if (seen.has(identity)) findings.push({file:path.relative(root,absolute).split(path.sep).join('/'),identity,firstLine:seen.get(identity),duplicateLine:line});
          else seen.set(identity,line);
        }
      }
    }
  }
  await walk(screens);
  return findings;
}
if (process.argv[1] && import.meta.url === pathToFileURL(path.resolve(process.argv[1])).href) {
  const findings = await findDuplicateUiIdentities(process.cwd());
  if (findings.length) {
    for (const item of findings) console.error(item.file + ': duplicate UI key "' + item.identity + '" at lines ' + item.firstLine + ' and ' + item.duplicateLine);
    process.exitCode = 1;
  } else console.log('Duplicate UI audit passed: explicit Key/ValueKey identities are unique within each screen.');
}
