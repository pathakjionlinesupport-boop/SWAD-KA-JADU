#!/usr/bin/env python3
"""Read-only verification of Firebase Auth's provider-managed verification sender.

Firebase Identity Toolkit rejects changing this built-in email template for this
project with EMAIL_TEMPLATE_UPDATE_NOT_ALLOWED. The sender mailbox itself is
provider-managed; changing it requires a supported Firebase Console/custom
SMTP configuration, not a Gmail mailbox edit through this API.
"""
import json
import os
import sys

from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

PROJECT_ID = "swad-ka-jadu"
BASE = f"https://identitytoolkit.googleapis.com/admin/v2/projects/{PROJECT_ID}/config"
SCOPES = ["https://www.googleapis.com/auth/cloud-platform"]

raw = os.environ.get("FIREBASE_SERVICE_ACCOUNT", "").strip()
if not raw:
    raise SystemExit("Missing FIREBASE_SERVICE_ACCOUNT_SWAD_KA_JADU secret.")
try:
    info = json.loads(raw)
except json.JSONDecodeError:
    import base64
    info = json.loads(base64.b64decode(raw).decode("utf-8"))
if info.get("project_id") != PROJECT_ID:
    raise SystemExit("Firebase service-account project_id does not match swad-ka-jadu.")

credentials = service_account.Credentials.from_service_account_info(info, scopes=SCOPES)
session = AuthorizedSession(credentials)
response = session.get(BASE, timeout=30)
if response.status_code == 403:
    raise SystemExit("Firebase Auth config read denied (HTTP 403); required IAM permission: firebaseauth.configs.get.")
response.raise_for_status()
config = response.json()
template = (((config.get("notification") or {}).get("sendEmail") or {}).get("verifyEmailTemplate") or {})
print("Firebase Auth sender configuration read successfully (read-only).")
print(f"senderDisplayName={template.get('senderDisplayName', '(Firebase default)')}")
print(f"senderEmail={template.get('senderEmail', '(provider-managed / not exposed)')}")
print("No Gmail address or Firebase template was changed.")
print("The built-in Firebase sender address cannot be changed through this Identity Toolkit API.")
