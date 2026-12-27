#!/usr/bin/env python3
"""Safely update only Firebase Auth's email-verification sender and subject."""
import json
import os
import sys

import google.auth
from google.auth.transport.requests import AuthorizedSession
from google.oauth2 import service_account

PROJECT_ID = "swad-ka-jadu"
BASE = f"https://identitytoolkit.googleapis.com/admin/v2/projects/{PROJECT_ID}/config"
SCOPES = ["https://www.googleapis.com/auth/cloud-platform"]
MASK = ",".join([
    "notification.sendEmail.verifyEmailTemplate.senderDisplayName",
    "notification.sendEmail.verifyEmailTemplate.subject",
])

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

get = session.get(BASE, timeout=30)
if get.status_code == 403:
    raise SystemExit(
        "Firebase Auth config read denied (HTTP 403). Required IAM permission: "
        "firebaseauth.configs.get. Grant Firebase Authentication Admin (or a custom "
        "role containing this permission) to the existing service account. "
        f"API response: {get.text[:1000]}"
    )
if get.status_code == 404:
    raise SystemExit(
        "Identity Toolkit config endpoint returned 404. Check that "
        "identitytoolkit.googleapis.com is enabled for project swad-ka-jadu."
    )
get.raise_for_status()
before = get.json()
template = ((before.get("notification") or {}).get("sendEmail") or {}).get("verifyEmailTemplate") or {}

payload = {
    "name": f"projects/{PROJECT_ID}/config",
    "notification": {
        "sendEmail": {
            "verifyEmailTemplate": {
                "senderDisplayName": "SEVA SANGAM",
                "subject": "Verify your SEVA SANGAM account",
            }
        }
    }
}
patch = session.patch(BASE, params={"updateMask": MASK}, json=payload, timeout=30)
if patch.status_code == 403:
    raise SystemExit(
        "Firebase Auth email-template update denied (HTTP 403). Required IAM permission: "
        "firebaseauth.configs.update. Grant Firebase Authentication Admin (or a custom "
        "role containing this permission) to the existing service account. "
        f"API response: {patch.text[:1000]}"
    )
if patch.status_code in (400, 404):
    raise SystemExit(
        f"Firebase Auth rejected the template update (HTTP {patch.status_code}): "
        f"{patch.text[:1200]}. Check API enablement and template field support."
    )
patch.raise_for_status()

verify = session.get(BASE, timeout=30)
verify.raise_for_status()
updated = (((verify.json().get("notification") or {}).get("sendEmail") or {}).get("verifyEmailTemplate") or {})
if updated.get("senderDisplayName") != "SEVA SANGAM" or updated.get("subject") != "Verify your SEVA SANGAM account":
    raise SystemExit("Firebase Auth template update response did not match the requested sender and subject.")

print("Firebase Auth email-verification template updated and re-read successfully.")
print(f"senderDisplayName={updated.get('senderDisplayName')}")
print(f"subject={updated.get('subject')}")
print(f"previousSenderDisplayName={template.get('senderDisplayName', '(default)')}")
print(f"previousSubject={template.get('subject', '(default)')}")
print("The built-in Firebase verification body remains provider-managed; see Firebase Auth email template limitations.")
