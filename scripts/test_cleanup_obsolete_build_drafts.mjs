import assert from 'node:assert/strict';
const isObsoleteBuildFailure = (payload, latestBuild) =>
  payload?.type === 'record_build_failure' &&
  Number.isSafeInteger(Number(payload.runNumber)) &&
  Number(payload.runNumber) > 0 &&
  Number(payload.runNumber) < latestBuild;
assert.equal(isObsoleteBuildFailure({type:'record_build_failure',runNumber:2127},2297),true);
assert.equal(isObsoleteBuildFailure({type:'record_build_failure',runNumber:2297},2297),false);
assert.equal(isObsoleteBuildFailure({type:'record_build_failure'},2297),false);
assert.equal(isObsoleteBuildFailure({type:'customer_order',runNumber:2000},2297),false);
assert.equal(isObsoleteBuildFailure({type:'admin_permission',runNumber:2000},2297),false);
console.log('PASS: only verified obsolete Build-failure Drafts qualify for deletion; all other Draft types are retained.');
