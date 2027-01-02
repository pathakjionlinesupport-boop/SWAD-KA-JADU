export function parseAdminAuditTasks(rawValue) {
  const raw = String(rawValue || '').trim();
  const repairMaskedDelimiters = (value) => {
    if (!value.includes('***') || /[{}]/.test(value)) return value;
    return value
      .replace(/\*\*\*(?=\s*"(?:tasks|title)"\s*:)/g, '{')
      .replace(/\*\*\*(?=\s*[,\]}])/g, '}')
      .replace(/\*\*\*(?=\s*$)/g, '}');
  };
  const repaired = repairMaskedDelimiters(raw);
  const candidates = [repaired, repaired.match(/```(?:json)?\s*([\s\S]*?)\s*```/)?.[1]];
  for (const candidate of candidates) {
    if (!candidate) continue;
    const start = candidate.indexOf('{');
    const end = candidate.lastIndexOf('}');
    if (start < 0 || end <= start) continue;
    try {
      const parsed = JSON.parse(candidate.slice(start, end + 1));
      if (Array.isArray(parsed.tasks)) return parsed.tasks;
    } catch {}
  }
  return [];
}
