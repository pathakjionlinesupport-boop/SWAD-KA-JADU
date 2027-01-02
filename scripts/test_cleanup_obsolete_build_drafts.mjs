import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  BUILD_FAILURE_DRAFT_TYPE,
  buildFailureDraftPayload,
  isObsoleteBuildFailureDraft,
  matchesBuildFailureRunNumber,
  readBuildFailureDraftFields,
} from './build_failure_draft_contract.mjs';

const publisherSource = readFileSync(new URL('./publish_build_failure_draft.mjs', import.meta.url), 'utf8');
const cleanupSource = readFileSync(new URL('./cleanup_obsolete_build_drafts.mjs', import.meta.url), 'utf8');
const registryWorkflow = readFileSync(new URL('../.github/workflows/daily-admin-gemini-registry.yml', import.meta.url), 'utf8');

assert.match(publisherSource, /actionPayload:\s*\{[\s\S]*type:\s*'record_build_failure'/);
assert.match(publisherSource, /buildFailureDraftPayload\(/);
assert.match(cleanupSource, /payload\.type\s*===\s*'record_build_failure'/);
assert.match(cleanupSource, /failedBuild\s*<\s*latestBuild/);
assert.match(cleanupSource, /readBuildFailureDraftFields/);
assert.match(cleanupSource, /matchesBuildFailureRunNumber/);
assert.match(cleanupSource, /db\.listCollections\(\)/);
assert.match(cleanupSource, /collectionGroup\('localAdminDrafts'\)/);
assert.match(cleanupSource, /documentPath: doc\.ref\.path/);
assert.match(cleanupSource, /doc\.id === String\(target\.draftNumber\)/);
assert.match(cleanupSource, /matchedBy: matchesDocumentId \? 'document-id' : 'build-run-number'/);
assert.match(cleanupSource, /Authorization:\s*'Bearer ' \+ token/);
assert.match(cleanupSource, /await fetch\(url,/);
assert.match(registryWorkflow, /GH_TOKEN:\s*\$\{\{\s*github\.token\s*\}\}/);
assert.match(registryWorkflow, /actions:\s*read/);

const makeDraft = (runNumber, documentId, status = 'pending') => ({
  id: documentId,
  status,
  actionPayload: {
    type: BUILD_FAILURE_DRAFT_TYPE,
    ...buildFailureDraftPayload({
      taskId: 'existing-task', runId: 'run-' + runNumber, runNumber,
      file: 'scripts/example.mjs', error: 'failure', logEvidence: 'log',
      attempts: 'read-only', blocker: 'none', solution: 'review',
    }),
  },
});
const draft2127 = makeDraft(2127, 'sha256-hash-not-the-build-number');
const draft2129 = makeDraft(2129, 'another-sha256-hash-not-the-build-number');
const acceptedDraft = makeDraft(2127, 'accepted-record', 'accepted');
const otherType = {status:'pending',actionPayload:{type:'customer_order',runNumber:'2127'}};
const invalidDraft = {status:'pending',actionPayload:{type:BUILD_FAILURE_DRAFT_TYPE,runNumber:'unknown'}};
const legacyPayloadDraft = {status:'pending',payload:{type:BUILD_FAILURE_DRAFT_TYPE,runNumber:'2127'}};
const legacyRootDraft = {status:'pending',type:BUILD_FAILURE_DRAFT_TYPE,runNumber:'2129'};

assert.equal(BUILD_FAILURE_DRAFT_TYPE, 'record_build_failure');
assert.notEqual(draft2127.id, String(draft2127.actionPayload.runNumber));
assert.equal(draft2127.actionPayload.type, 'record_build_failure');
assert.equal(draft2127.actionPayload.runNumber, '2127');
assert.equal(matchesBuildFailureRunNumber(draft2127, 2127), true);
assert.equal(matchesBuildFailureRunNumber(draft2127, 2129), false);
assert.equal(isObsoleteBuildFailureDraft(draft2127, 2297), true);
assert.equal(matchesBuildFailureRunNumber(legacyPayloadDraft, 2127), true);
assert.equal(isObsoleteBuildFailureDraft(legacyPayloadDraft, 2297), true);
assert.equal(matchesBuildFailureRunNumber(legacyRootDraft, 2129), true);
assert.equal(isObsoleteBuildFailureDraft(legacyRootDraft, 2297), true);
assert.deepEqual(readBuildFailureDraftFields(draft2127), {type:'record_build_failure',runNumber:'2127'});
assert.deepEqual(readBuildFailureDraftFields(legacyPayloadDraft), {type:'record_build_failure',runNumber:'2127'});
assert.equal(isObsoleteBuildFailureDraft(draft2129, 2297), true);
assert.equal(isObsoleteBuildFailureDraft(acceptedDraft, 2297), false);
assert.equal(isObsoleteBuildFailureDraft(otherType, 2297), false);
assert.equal(isObsoleteBuildFailureDraft(makeDraft(2297, 'current'), 2297), false);
assert.equal(isObsoleteBuildFailureDraft(invalidDraft, 2297), false);
assert.equal(isObsoleteBuildFailureDraft(makeDraft(2000, 'invalid-latest'), 0), false);

console.log('PASS: publisher writes the real actionPayload.type and actionPayload.runNumber contract; cleanup searches both exact Draft document IDs and current/legacy Build run-number fields; SHA IDs are never treated as Build numbers.');
console.log('PASS: only pending, obsolete record_build_failure Drafts qualify for deletion; accepted, other-type, current and invalid records are retained.');
