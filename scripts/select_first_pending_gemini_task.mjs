const timestamp = (value) => {
  if (value && typeof value.toMillis === 'function') return value.toMillis();
  if (value instanceof Date) return value.getTime();
  if (typeof value === 'number') return value;
  if (typeof value === 'string') return Date.parse(value) || 0;
  return 0;
};

const normalizedTitle = (value) => String(value || '').toLowerCase()
  .replace(/[^a-z0-9\u0900-\u097f]+/g, ' ').trim();

const workKey = (record) => {
  const explicit = String(record.duplicateGroupId || record.workGroupId || record.canonicalWorkId || '').trim();
  if (explicit) return 'group:' + explicit;
  const title = normalizedTitle(record.title);
  return title ? 'title:' + title : 'record:' + record.id;
};

export function selectFirstPendingGeminiTask(records) {
  const newestFirst = [...records].sort((a, b) => timestamp(b.updatedAt) - timestamp(a.updatedAt));
  const priorityRank = (value) => value === 'high' ? 0 : value === 'low' ? 2 : 1;
  const safePath = value => typeof value === 'string' &&
    /^(lib\/(services|models|screens|widgets)\/[a-z0-9_]+\.dart|test\/[a-z0-9_]+_test\.dart|scripts\/[a-z0-9_]+\.mjs)$/i.test(value) &&
    (value === 'lib/screens/admin_work_registry_screen.dart' || !/manual.?setting|admin.?work.?registry|registry|customer|private|credential|secret/i.test(value));
  // Filter malformed/ineligible entries before de-duplicating. Otherwise a newer
  // broken record with the same title can hide a valid Gemini task indefinitely.
  const eligibleCandidates = newestFirst.filter((record) => {
    if (record.owner !== 'Gemini') return false;
    const status = String(record.status || 'pending');
    const normalizedStatus = status === 'done' &&
      (typeof record.evidence !== 'string' || !record.evidence.trim()) ? 'pending' : status;
    if (!['pending','blocked'].includes(normalizedStatus) || typeof record.permissionRequired !== 'boolean') return false;
    if (normalizedStatus === 'blocked' && record.permissionRequired !== true &&
        !['waiting-for-quota','waiting-for-secret','waiting-for-provider','waiting-for-safe-instruction'].includes(record.agentWaitReason)) return false;
    if (!Array.isArray(record.sourcePaths) || !record.sourcePaths.length || record.sourcePaths.length > 30 ||
        record.sourcePaths.some(path => !safePath(path))) return false;
    if (record.permissionRequired) {
      return ['requiredRuleId','requiredRuleText','permissionReason','permissionPurpose','permissionRisk','permissionAlternative']
        .every(key => typeof record[key] === 'string' && record[key].trim()) &&
        record.requiredRuleId !== 'RULE_DETAILS_MISSING';
    }
    return typeof record.agentSafeInstruction === 'string' &&
      record.agentSafeInstruction.trim().length > 0 && record.agentSafeInstruction.length <= 2000;
  });
  const unique = new Map();
  for (const record of eligibleCandidates) {
    const key = workKey(record);
    if (!unique.has(key)) unique.set(key, record);
  }
  const eligible = [...unique.values()];
  eligible.sort((a, b) => {
    const priority = priorityRank(a.priority || 'medium') - priorityRank(b.priority || 'medium');
    if (priority) return priority;
    const aSequence = Number(a.sequence ?? a.order ?? a.sortOrder ?? 0);
    const bSequence = Number(b.sequence ?? b.order ?? b.sortOrder ?? 0);
    if (aSequence > 0 && bSequence > 0 && aSequence !== bSequence) return aSequence - bSequence;
    return timestamp(a.createdAt) - timestamp(b.createdAt);
  });
  return eligible[0] || null;
}

export function makeRulePermissionDraft(taskId, task) {
  const ruleId = String(task.requiredRuleId || 'RULE_DETAILS_MISSING');
  const ruleText = String(task.requiredRuleText || 'इस Task में वास्तविक नियम ID/Text दर्ज नहीं है; Admin को पहले स्पष्ट करना होगा।');
  const reason = String(task.permissionReason || task.reason || 'काम लागू नियम से टकरा रहा है; इसलिए सुरक्षित रूप से रोक दिया गया।');
  const purpose = String(task.permissionPurpose || task.details || task.title || 'उसी Task को नियम के अनुसार आगे बढ़ाना।');
  const risk = String(task.permissionRisk || task.risk || 'Admin की अनुमति के बिना नियम उल्लंघन हो सकता है।');
  const alternative = String(task.permissionAlternative || 'बिना अनुमति नियम-संगत तरीका खोजें; केवल स्वीकृत फाइलों और सुरक्षित निर्देश तक सीमित रहें।');
  return {
    id: 'rule_block_' + taskId,
    title: 'नियम रुकावट — ' + ruleId,
    details: 'नियम: ' + ruleId + ' — ' + ruleText +
      '\n\nकाम क्यों रुका: ' + reason +
      '\n\nपरमिशन देने से क्या होगा: ' + purpose +
      '\n\nजोखिम: ' + risk +
      '\n\nबिना अनुमति विकल्प: ' + alternative +
      '\n\nTask ID: ' + taskId,
    category: 'नियम अनुमति',
    cost: '0',
    costType: 'मुफ्त',
    createdAt: new Date().toISOString(),
    status: 'pending',
    agentName: 'Gemini',
    actionPayload: {
      type: 'approve_rule_block_permission',
      taskId,
      ruleId,
      ruleText: ruleText.slice(0, 300),
      purpose: purpose.slice(0, 1000),
      risk: risk.slice(0, 1000),
      alternative: alternative.slice(0, 1000),
    },
  };
}
