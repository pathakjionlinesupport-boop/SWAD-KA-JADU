export const BUILD_FAILURE_DRAFT_TYPE = 'record_build_failure';

export function buildFailureDraftPayload({taskId,runId,runNumber,file,error,logEvidence,attempts,blocker,solution}) {
  const normalizedRunNumber=String(runNumber??'').trim();
  if(!/^\d+$/.test(normalizedRunNumber)) throw new Error('A numeric BUILD_RUN_NUMBER is required for a Build-failure Draft.');
  return {taskId,runId,runNumber:normalizedRunNumber,file,error,logEvidence,attempts,blocker,solution};
}

// Current records use actionPayload; older records may use payload or root-level fields.
export function readBuildFailureDraftFields(draft) {
  const actionPayload=draft?.actionPayload;
  const legacyPayload=draft?.payload;
  return {
    type:actionPayload?.type??legacyPayload?.type??draft?.type,
    runNumber:actionPayload?.runNumber??legacyPayload?.runNumber??draft?.runNumber,
  };
}

export function isObsoleteBuildFailureDraft(draft,latestBuild) {
  const fields=readBuildFailureDraftFields(draft);
  if(draft?.status!=='pending'||fields.type!==BUILD_FAILURE_DRAFT_TYPE)return false;
  const rawRunNumber=String(fields.runNumber??'').trim();
  if(!/^\d+$/.test(rawRunNumber))return false;
  const runNumber=Number(rawRunNumber);
  return Number.isSafeInteger(runNumber)&&runNumber>0&&Number.isSafeInteger(latestBuild)&&latestBuild>0&&runNumber<latestBuild;
}

export function matchesBuildFailureRunNumber(draft,runNumber) {
  const fields=readBuildFailureDraftFields(draft);
  return fields.type===BUILD_FAILURE_DRAFT_TYPE&&String(fields.runNumber??'').trim()===String(runNumber);
}
