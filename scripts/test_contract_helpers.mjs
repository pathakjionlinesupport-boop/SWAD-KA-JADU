import assert from 'node:assert/strict';
export function dartMethodBody(source, name) {
  const declaration = new RegExp('(?:^|\\n)\\s*(?:Future\\s*<[^;{}]+>|[A-Za-z_$][\\w$<>?, ]*)\\s+' + name + '\\s*\\(', 'm');
  const match = declaration.exec(source);
  assert.ok(match, 'Dart method ' + name + ' must exist.');
  const openParen = source.indexOf('(', match.index + match[0].lastIndexOf(name));
  let depth = 0, closeParen = -1;
  for (let i = openParen; i < source.length; i++) {
    if (source[i] === '(') depth++;
    else if (source[i] === ')' && --depth === 0) { closeParen = i; break; }
  }
  assert.ok(closeParen >= 0, 'Dart method ' + name + ' parameter list must be balanced.');
  const bodyStart = source.indexOf('{', closeParen);
  const expressionEnd = source.indexOf(';', closeParen);
  assert.ok(bodyStart >= 0 && (expressionEnd < 0 || bodyStart < expressionEnd), 'Dart method ' + name + ' must have a block body.');
  let braces = 0, quote = null, escaped = false, lineComment = false, blockComment = false;
  for (let i = bodyStart; i < source.length; i++) {
    const ch = source[i], next = source[i + 1];
    if (lineComment) { if (ch === '\n') lineComment = false; continue; }
    if (blockComment) { if (ch === '*' && next === '/') { blockComment = false; i++; } continue; }
    if (quote) { if (escaped) escaped = false; else if (ch === '\\') escaped = true; else if (ch === quote) quote = null; continue; }
    if (ch === '/' && next === '/') { lineComment = true; i++; continue; }
    if (ch === '/' && next === '*') { blockComment = true; i++; continue; }
    if (ch === "'" || ch === '"') { quote = ch; continue; }
    if (ch === '{') braces++;
    if (ch === '}' && --braces === 0) return source.slice(bodyStart + 1, i);
  }
  assert.fail('Dart method ' + name + ' body has unbalanced braces.');
}
export function assertNoNode20Runtime(workflows) {
  const declarations = [...workflows.matchAll(/node-version\s*:\s*['"]?([^\s'"#]+)/g)].map(m => m[1]);
  assert.ok(declarations.length > 0, 'At least one explicit Node runtime must be configured.');
  for (const value of declarations) {
    const major = Number(/^v?(\d+)/.exec(value)?.[1] || 0);
    assert.ok(major >= 24, 'Workflow Node runtime must not use Node 20 or an older runtime: ' + value);
  }
  assert.doesNotMatch(workflows, /NODE_OPTIONS[^\n]*node20|node-version[^\n]*\b20(?:\.0)?\b/i);
  return declarations;
}

export function assertActionMajorAtLeast(workflow, action, minimum) {
  const matches = [...workflow.matchAll(/uses\s*:\s*([A-Za-z0-9_.-]+)@v(\d+)/g)].filter(match => match[1] === action);
  assert.ok(matches.length > 0, 'Workflow must use ' + action + '.');
  for (const match of matches) {
    assert.ok(Number(match[2]) >= minimum, action + ' must use a Node-24-compatible release; found v' + match[2]);
  }
}
