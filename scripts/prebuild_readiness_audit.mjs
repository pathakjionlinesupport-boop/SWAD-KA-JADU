import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { appendFile, readFile, readdir, stat } from 'node:fs/promises';
import path from 'node:path';

const run = (args) => execFileSync('git', args, { encoding: 'utf8' }).trim();
const tracked = run(['ls-files']).split('\n').filter(Boolean);
const trackedSet = new Set(tracked);
const status = run(['diff', '--name-status', 'origin/main...HEAD']).split('\n').filter(Boolean);
const changed = status.map((line) => {
  const parts = line.split('\t');
  return { code: parts[0], file: parts.at(-1) };
});
if (!changed.length) {
  const parent = run(['rev-parse', 'HEAD^']);
  const local = run(['diff', '--name-status', parent, 'HEAD']).split('\n').filter(Boolean);
  changed.push(...local.map((line) => { const p = line.split('\t'); return { code: p[0], file: p.at(-1) }; }));
}

const auditPhase = process.env.PREBUILD_AUDIT_PHASE === 'initial' ? 'initial' : 'final';
const findings = [];
const score = [];
const add = (name, points, passed, evidence, pending = false) => {
  score.push({
    name,
    points: pending ? 0 : (passed ? points : 0),
    max: pending ? 0 : points,
    availablePoints: points,
    passed: pending ? null : passed,
    pending,
    evidence,
  });
  if (!passed && !pending) findings.push(name + ': ' + evidence);
};
async function existsWithExactCase(relative) {
  const parts = relative.split('/').filter(Boolean);
  let current = process.cwd();
  for (let i = 0; i < parts.length; i += 1) {
    const names = await readdir(current);
    if (!names.includes(parts[i])) return false;
    current = path.join(current, parts[i]);
    if (i < parts.length - 1 && !(await stat(current)).isDirectory()) return false;
  }
  return true;
}

let importErrors = [];
for (const file of tracked.filter((item) => item.endsWith('.dart'))) {
  const source = await readFile(file, 'utf8');
  const regex = /(?:import|export|part)\s+['"]([^'"]+)['"]/g;
  for (const match of source.matchAll(regex)) {
    if (!match[1].startsWith('.')) continue;
    const target = path.posix.normalize(path.posix.join(path.posix.dirname(file), match[1]));
    if (!await existsWithExactCase(target)) importErrors.push(file + ' -> ' + target);
  }
}
const caseValid = importErrors.length === 0 && changed.every((item) => trackedSet.has(item.file) || item.code.startsWith('A'));
add('लैबोरेट्री के exact case/path नाम', 20, caseValid, importErrors.length ? importErrors.slice(0, 10).join('; ') : 'सभी relative Dart imports और बदले paths exact-case में मिले।');

const missing = [];
for (const item of changed) {
  if (item.code.startsWith('D')) continue;
  if (!await existsWithExactCase(item.file)) missing.push(item.file);
}
add('सभी बदली फाइलें मौजूद', 15, missing.length === 0, missing.length ? missing.join(', ') : 'हर बदली फाइल working tree में मौजूद है।');

let incomplete = [];
for (const item of changed) {
  if (item.code.startsWith('D')) continue;
  const source = await readFile(item.file, 'utf8');
  if (!source.trim()) incomplete.push(item.file + ': खाली');
  if (/^(<<<<<<<|=======|>>>>>>>)\s*$/m.test(source)) incomplete.push(item.file + ': conflict marker');
  const placeholderMarkers = [['TODO', 'IMPLEMENT'].join('_'), ['Unimplemented', 'Error'].join('')];
  const regexEscape = String.fromCharCode(92);
  const placeholderPattern = new RegExp(
    placeholderMarkers[0] + '|' + placeholderMarkers[1] + regexEscape + 's*' + regexEscape + '(',
  );
  if (placeholderPattern.test(source)) incomplete.push(item.file + ': incomplete placeholder');
  if (item.file.endsWith('.mjs')) {
    try { execFileSync(process.execPath, ['--check', item.file], { stdio: 'pipe' }); }
    catch { incomplete.push(item.file + ': node --check failed'); }
  }
}
for (const file of tracked.filter((item) => /\.(?:mjs|cjs|js)$/.test(item))) {
  if (changed.some((change) => change.file === file)) continue;
  try { execFileSync(process.execPath, ['--check', file], { stdio: 'pipe' }); }
  catch (error) { incomplete.push(file + ': ' + String(error.stderr || error.message || 'syntax error').trim().slice(0, 300)); }
}

const flutterChecksPassed = process.env.PREBUILD_ANALYZE_PASSED === 'true' && process.env.PREBUILD_WIDGET_TESTS_PASSED === 'true';
add(
  'कोड अधूरा/conflict-free और JS/Flutter checks-valid',
  15,
  incomplete.length === 0 && flutterChecksPassed,
  auditPhase === 'initial'
    ? (incomplete.length ? incomplete.slice(0, 10).join('; ') : 'Static source checks पूरे; Flutter Analyze और Widget Tests अगले चरण में चलेंगे।')
    : (incomplete.length ? incomplete.slice(0, 10).join('; ') : (flutterChecksPassed ? 'Flutter Analyze, Widget Tests और JS syntax checks सफल।' : 'Flutter Analyze या Widget Tests की सफलता का प्रमाण उपलब्ध नहीं।')),
  auditPhase === 'initial',
);

const deleted = changed.filter((item) => item.code.startsWith('D'));
add('पुरानी सेवा/सुरक्षा/काम हटाया नहीं', 15, deleted.length === 0, deleted.length ? 'Deleted: ' + deleted.map((x) => x.file).join(', ') : 'इस Task diff में कोई file deletion नहीं।');

const duplicates = tracked.length !== new Set(tracked).size || changed.length !== new Set(changed.map((x) => x.file)).size;
let providerUnique = true;
try {
  const config = await import('./agent_provider_config.mjs');
  const ids = config.AGENT_PROVIDERS.map((p) => p.id);
  providerUnique = ids.length === new Set(ids).size;
} catch { providerUnique = false; }
let duplicateUiValid = false;
let duplicateUiEvidence = 'Duplicate UI identity audit did not run.';
try {
  execFileSync(process.execPath, ['scripts/audit_duplicate_ui.mjs'], { stdio: 'pipe' });
  duplicateUiValid = true;
  duplicateUiEvidence = 'हर Screen के explicit Key/ValueKey पहचान-चिह्न unique हैं; अलग Screens में समान Key वैध है।';
} catch (error) {
  duplicateUiEvidence = String(error.stderr || error.message || 'Duplicate UI identity found').trim().slice(0, 1200);
}
add('डुप्लीकेट फाइल/Agent ID/UI identity नहीं', 10, !duplicates && providerUnique && duplicateUiValid,
  duplicates || !providerUnique ? 'Duplicate path या Agent ID मिला।' : duplicateUiEvidence);

let buttonsConsistent = false;
try { execFileSync(process.execPath, ['scripts/test_rule_blocked_draft_contract.mjs'], { stdio: 'pipe' }); buttonsConsistent = true; } catch {}
add('Accept/Reject/दूसरा विकल्प नाम समान', 10, buttonsConsistent, buttonsConsistent ? 'मौजूदा Draft Box contract test पास।' : 'Draft Box contract test असफल।');


const regressionTests = [
  'scripts/test_admin_draft_lifecycle_contract.mjs',
  'scripts/test_rule_blocked_draft_contract.mjs',
  'scripts/test_gemini_task_sandbox.mjs',
  'scripts/test_agent_provider_config.mjs',
  'scripts/test_agent_provider_runtime.mjs',
  'scripts/test_task_agent_failover.mjs',
  'scripts/test_repo_inventory.mjs',
];
const failedTests = [];
for (const test of regressionTests) {
  try { execFileSync(process.execPath, [test], { stdio: 'pipe' }); }
  catch { failedTests.push(test); }
}
add('पुरानी गलतियाँ दोबारा नहीं', 10, failedTests.length === 0, failedTests.length ? 'Failed: ' + failedTests.join(', ') : 'Sandbox, Agent failover और Task checkpoint regression tests पास।');

const security = [];
for (const file of ['scripts/test_gemini_task_sandbox.mjs', 'scripts/test_task_agent_failover.mjs']) {
  if (!trackedSet.has(file)) security.push(file + ' missing');
}
const firestorePassed = process.env.PREBUILD_FIRESTORE_RULES_PASSED === 'true';
add(
  'सुरक्षा नियम नहीं टूटे',
  5,
  security.length === 0 && firestorePassed,
  auditPhase === 'initial'
    ? (security.length ? security.join(', ') : 'सुरक्षा फाइलें मौजूद; Firestore Emulator जाँच अगले चरण में चलेगी।')
    : (security.length ? security.join(', ') : (firestorePassed ? 'Firestore Emulator rules test, Sandbox और same-Task checkpoint contracts सफल।' : 'Firestore Emulator rules test की सफलता का प्रमाण उपलब्ध नहीं।')),
  auditPhase === 'initial',
);

const total = score.reduce((sum, item) => sum + item.points, 0);
const maximum = score.reduce((sum, item) => sum + item.max, 0);
const pendingPoints = score.reduce((sum, item) => sum + (item.pending ? item.availablePoints : 0), 0);
const passed = auditPhase === 'final' ? total >= 95 : null;
const heading = auditPhase === 'initial' ? 'EARLY PRE-BUILD READINESS SCORE' : 'FINAL PRE-BUILD READINESS SCORE';
console.log(`${heading}: ${total}/${maximum}${pendingPoints ? ` (${pendingPoints} points pending)` : ''}`);
const report = {
  phase: auditPhase,
  score: total,
  maximum,
  pendingPoints,
  threshold: 95,
  passed,
  criteria: score,
  findings,
};
console.log(JSON.stringify(report, null, 2));
if (process.env.GITHUB_STEP_SUMMARY) {
  const summary = [
    auditPhase === 'initial' ? '## प्रारंभिक 95% Readiness जाँच' : '## अंतिम 95% Readiness जाँच',
    `**अंक:** ${total}/${maximum}${pendingPoints ? ` — ${pendingPoints} अंक आगे की जाँचों के बाद मिलेंगे` : ''}`,
    auditPhase === 'initial'
      ? 'यह शुरुआती स्रोत-जाँच है; Flutter Analyze, Widget Tests और Firestore Emulator के अंक अंतिम रिपोर्ट में जुड़ेंगे।'
      : `**95% लक्ष्य:** ${passed ? 'पूरा' : 'पूरा नहीं'}`,
    findings.length ? '**कमियाँ:**' : '**कमियाँ:** कोई नहीं',
    ...findings.map((item) => `- ${item}`),
    '',
  ].join('\n');
  await appendFile(process.env.GITHUB_STEP_SUMMARY, summary, 'utf8');
}
if (auditPhase === 'final' && total < 95) process.exitCode = 1;
