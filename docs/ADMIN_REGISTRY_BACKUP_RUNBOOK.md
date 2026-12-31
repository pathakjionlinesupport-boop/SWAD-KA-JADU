# Admin-only Work Registry backup and review

This workflow is manual only. It has no schedule and never changes or deletes Firestore records.

## One-time secret required
Before the Admin runs the workflow, add a repository Actions secret named `ADMIN_REGISTRY_BACKUP_KEY`. Generate 32 random bytes and encode them as base64, for example:

```sh
openssl rand -base64 32
```

Paste the generated value into GitHub repository Settings → Secrets and variables → Actions → New repository secret. Do not commit the key or share it in chat. The existing `FIREBASE_SERVICE_ACCOUNT_SWAD_KA_JADU` secret is reused for read-only Firestore access.

## Run and verify
1. Open Actions → “Admin-only Registry Backup and Review Report” → Run workflow.
2. Keep expected count at 468 unless the Admin has independently confirmed a different count.
3. The job stops before producing a report if the Firestore count does not exactly match the expected count.
4. On success, download the private repository artifact `admin-work-registry-backup-and-review`. It contains an AES-256-GCM encrypted full-record backup and a JSON review report with SHA-256 checksums, record count, candidate groups, suggested originals, completed-work candidates, and owner/reason review.
5. Keep the encryption key separately. Without it, the encrypted backup cannot be decrypted.

The artifact is available only to people with access to the private GitHub repository/actions. It is not exposed to the customer app. Retention is 30 days; Admin must download and securely retain it before expiry.

## Safety boundary
No duplicate deletion, status change, owner change, or Registry write is included. Grouping and original selection are review suggestions only. Do not approve deletion based solely on automated similarity; inspect each full record and its history first.