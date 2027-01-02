export const RETRYABLE_GEMINI_STATUSES = new Set([429, 500, 502, 503, 504]);

export function isRetryableGeminiFailure(error) {
  const status = Number(error?.status || error?.response?.status || 0);
  const code = String(error?.code || '');
  return RETRYABLE_GEMINI_STATUSES.has(status) ||
    ['ECONNRESET', 'ETIMEDOUT', 'EAI_AGAIN', 'ECONNREFUSED'].includes(code) ||
    /fetch failed|network error|socket hang up/i.test(String(error?.message || error || ''));
}

export async function retryGeminiOperation(operation, {
  attempts = 4,
  baseDelayMs = 1500,
  wait = ms => new Promise(resolve => setTimeout(resolve, ms)),
  onRetry = () => {},
} = {}) {
  let lastError;
  for (let attempt = 1; attempt <= attempts; attempt++) {
    try { return await operation(); }
    catch (error) {
      lastError = error;
      if (!isRetryableGeminiFailure(error) || attempt === attempts) throw error;
      const delayMs = baseDelayMs * (2 ** (attempt - 1));
      onRetry({ attempt, nextAttempt: attempt + 1, delayMs, error });
      await wait(delayMs);
    }
  }
  throw lastError;
}

export function isProtectedWorkStatus(status) {
  return ['running', 'done'].includes(String(status || 'pending'));
}

export function isRepairCandidate(record, allowedPaths) {
  const d = record || {};
  const status = String(d.status || 'pending');
  const owner = String(d.owner || 'Admin');
  const safePath = value => typeof value === 'string' &&
    /^(lib\/(services|models|screens|widgets)\/[a-z0-9_]+\.dart|test\/[a-z0-9_]+_test\.dart|scripts\/[a-z0-9_]+\.mjs)$/i.test(value) &&
    (value === 'lib/screens/admin_work_registry_screen.dart' || !/manual.?setting|admin.?work.?registry|registry|customer|private|credential|secret/i.test(value));
  const paths = Array.isArray(d.sourcePaths) ? d.sourcePaths : [];
  const permissionKeys = ['requiredRuleId','requiredRuleText','permissionReason','permissionPurpose','permissionRisk','permissionAlternative'];
  const missingPermission = d.permissionRequired === true &&
    (permissionKeys.some(key => typeof d[key] !== 'string' || !d[key].trim()) || d.requiredRuleId === 'RULE_DETAILS_MISSING');
  const missingInstruction = owner === 'Gemini' && d.permissionRequired !== true &&
    ['pending','running','blocked'].includes(status) &&
    (typeof d.agentSafeInstruction !== 'string' || !d.agentSafeInstruction.trim() || d.agentSafeInstruction.length > 2000);
  return !String(d.title || '').trim() || !String(d.details || '').trim() ||
    !['pending','running','partial','done','blocked','cancelled'].includes(status) ||
    !['Gemini','रजिया','Admin'].includes(owner) ||
    (owner === 'Gemini' && (!paths.length || paths.some(path => !safePath(path) || !allowedPaths.includes(path)))) ||
    missingPermission || missingInstruction ||
    (Object.hasOwn(d, 'permissionRequired') && typeof d.permissionRequired !== 'boolean') ||
    (status === 'done' && (typeof d.evidence !== 'string' || !d.evidence.trim())) ||
    (typeof d.id === 'string' && d.id && d.id !== record.id);
}
