import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  BUILD_FAILURE_DRAFT_TYPE,
  buildFailureDraftPayload,
  isObsoleteBuildFailureDraft,
  matchesBuildFailureRunNumber,
} from './build_failure_draft_contract.mjs';

const publisherSource = readFileSync(new URL('./publish_build_failure_draft.mjs', import.meta.url), 'utf8');
const cleanupSource = readFileSync(new URL('./cleanup_obsolete_build_drafts.mjs', import.meta.url), 'utf8');
const registryWorkflow = readFileSync(new URL('../.github/workflows/daily-admin-gemini-registry.yml', import.meta.url), 'utf8');

assert.match(publisherSource, /actionPayload:\s*buildFailureDraftPayload\(/);
assert.match(cleanupSource, /actionPayload\.runNumber/);
assert.match(cleanupSource, /actionPayload\.type/);
assert.match(cleanupSource, /Authorization:\s*'Bearer ' \+ token/);
assert.match(cleanupSource, /await fetch\(url,/);
assert.match(registryWorkflow, /GH_TOKEN:\s*\$\{\{\s*github\.token\s*\}\}/);
assert.match(registryWorkflow, /actions:\s*read/);

const makeDraft = (runNumber, documentId, status = 'pending', type = BUILD_FAILURE_DRAFT_TYPE) => ({
  id: documentId,
  status,
  actionPayload: buildFailureDraftPayload({
    taskId: 'existing-task', runId: 'run-' + runNumber, runNumber,
    file: 'scripts/example.mjs', error: 'failure', logEvidence: 'log',
    attempts: 'read-only', blocker: 'none', solution: 'review',
  }),
});
const draft2127 = makeDraft(2127, 'sha256-hash-not-the-build-number');
const draft2129 = makeDraft(2129, 'another-sha256-hash-not-the-build-number');
const acceptedDraft = makeDraft(2127, 'accepted-record', 'accepted');
const otherType = {status:'pending',actionPayload:{type:'customer_order',runNumber:'2127'}};

assert.equal(BUILD_FAILURE_DRAFT_TYPE, 'record_build_failure');
assert.notEqual(draft2127.id, String(draft2127.actionPayload.runNumber));
assert.equal(draft2127.actionPayload.type, 'record_build_failure');
assert.equal(draft2127.actionPayload.runNumber, '2127');
assert.equal(matchesBuildFailureRunNumber(draft2127.actionPayload, 2127), true);
assert.equal(matchesBuildFailureRunNumber(draft2127.actionPayload, 2129), false);
assert.equal(isObsoleteBuildFailureDraft(draft2127, 2297), true);
assert.equal(draft2129.actionPayload.runNumber, '2129');
assert.equal(isObsoleteBuildFailureDraft(draft2129, 2297), true);
assert.equal(isObsoleteBuildFailureDraft(acceptedDraft, 2297), false);
assert.equal(isObsoleteBuildFailureDraft(otherType, 2297), false);
assert.equal(isObsoleteBuildFailureDraft(makeDraft(2297, 'current'), 2297), false);
assert.equal(isObsoleteBuildFailureDraft(makeDraft('unknown', 'invalid'), 2297), false);
assert.equal(isObsoleteBuildFailureDraft(makeDraft(2000, 'invalid-latest'), 0), false);

console.log('PASS: publisher, cleanup and contract test share actionPayload.type and actionPayload.runNumber; SHA document IDs are never treated as Build numbers.');
console.log('PASS: only pending, obsolete record_build_failure Drafts qualify for deletion; accepted, other-type, current and unverified records are retained.');
