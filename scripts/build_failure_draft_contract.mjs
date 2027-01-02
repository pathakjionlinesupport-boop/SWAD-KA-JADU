export const BUILD_FAILURE_DRAFT_TYPE = 'record_build_failure';

export function buildFailureDraftPayload({taskId,runId,runNumber,file,error,logEvidence,attempts,blocker,solution}) {
  const normalizedRunNumber=String(runNumber??'').trim();
  if(!/^\d+$/.test(normalizedRunNumber)) throw new Error('A numeric BUILD_RUN_NUMBER is required for a Build-failure Draft.');
  return {type:BUILD_FAILURE_DRAFT_TYPE,taskId,runId,runNumber:normalizedRunNumber,file,error,logEvidence,attempts,blocker,solution};
}

export function isObsoleteBuildFailureDraft(draft,latestBuild) {
  const actionPayload=draft?.actionPayload;
  if(draft?.status!=='pending'||!actionPayload||actionPayload.type!==BUILD_FAILURE_DRAFT_TYPE)return false;
  const runNumber=Number(actionPayload.runNumber);
  return Number.isSafeInteger(runNumber)&&runNumber>0&&Number.isSafeInteger(latestBuild)&&latestBuild>0&&runNumber<latestBuild;
}

export function matchesBuildFailureRunNumber(actionPayload,runNumber) {
  return Boolean(actionPayload)&&String(actionPayload.runNumber??'').trim()===String(runNumber);
}
