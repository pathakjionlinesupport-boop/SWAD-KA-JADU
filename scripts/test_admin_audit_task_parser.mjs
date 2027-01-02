import assert from 'node:assert/strict';
import { parseAdminAuditTasks } from './admin_audit_task_parser.mjs';

const task = {
  title: 'Registry parser test',
  details: 'Read-only parser fixture',
  owner: 'Gemini',
  status: 'pending',
  sourcePaths: ['scripts/report_admin_work_registry_status.mjs'],
  evidence: '',
  priority: 'medium',
  permissionRequired: false,
  risk: 'Low'
};
const plain = JSON.stringify({ tasks: [task] });
assert.equal(parseAdminAuditTasks(plain).length, 1);
assert.equal(parseAdminAuditTasks('```json\n' + plain + '\n```').length, 1);
const masked = '***\n  "tasks": [\n    ***\n' +
  '      "title": "Registry parser test",\n' +
  '      "details": "Read-only parser fixture",\n' +
  '      "owner": "Gemini",\n' +
  '      "status": "pending",\n' +
  '      "sourcePaths": ["scripts/report_admin_work_registry_status.mjs"],\n' +
  '      "evidence": "",\n' +
  '      "priority": "medium",\n' +
  '      "permissionRequired": false,\n' +
  '      "risk": "Low"\n' +
  '    ***,\n' +
  '  ]\n***';
assert.equal(parseAdminAuditTasks(masked).length, 1);
assert.equal(parseAdminAuditTasks('not json').length, 0);
process.stdout.write('Admin audit task parser tests passed: 4/4\n');
