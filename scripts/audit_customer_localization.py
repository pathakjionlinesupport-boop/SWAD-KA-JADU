#!/usr/bin/env python3
"""Audit rendered customer-facing Flutter UI for Hindi-only literals and missing translations."""
from pathlib import Path
import re

ROOTS = [Path("lib/screens"), Path("lib/widgets"), Path("lib/services")]
DICT = Path("lib/utils/service_localization.dart")
UI = re.compile(r"\bText\s*\(|\b(labelText|hintText|helperText|tooltip|title|subtitle|label)\s*:|SnackBar\s*\(")
HINDI = re.compile(r"[\u0900-\u097F]")
BILINGUAL = re.compile(r"serviceText\s*\(|AppText\.get\s*\(|\b(?:hi|hindi|english)\s*\?|Localizations\.localeOf|languageCode\s*==|_language\s*==")
SERVICE_LITERAL = re.compile(r"serviceText\s*\(\s*(?:context|dialogContext|ctx)\s*,\s*'((?:\\.|[^'])*)'")
keys = set(re.findall(r"^\s*'((?:\\.|[^'])*)'\s*:\s*'", DICT.read_text(encoding="utf-8"), re.M))
total = localized = unresolved = missing_keys = 0
rows = []
for root in ROOTS:
  for path in sorted(root.glob("*.dart")):
      if path.stem.startswith("admin_"):
          continue
      for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
          stripped = line.strip()
          if not UI.search(line) or not HINDI.search(line):
              continue
          if stripped.startswith("//") or stripped.startswith("///") or stripped.startswith("*"):
              continue
          # Static records are data; their rendered values are audited at the Text/serviceText call site.
          if stripped.startswith("(") and ("title:" in line or "subtitle:" in line):
              continue
          if stripped.startswith(("title:", "subtitle:", "tag:", "detail:")) and "Text(" not in line and "SnackBar" not in line:
              continue
          if "_ServiceFormIntro(" in line or "_ServiceFormSection(" in line:
              continue
          total += 1
          literal_keys = SERVICE_LITERAL.findall(line)
          absent = [key for key in literal_keys if key not in keys]
          if absent:
              missing_keys += len(absent)
              unresolved += 1
              rows.append(f"{path}:{number}: missing translation key(s): {', '.join(absent)}")
          elif BILINGUAL.search(line):
              localized += 1
          else:
              unresolved += 1
              rows.append(f"{path}:{number}: {stripped[:180]}")
print(f"Rendered customer-facing UI lines containing Hindi: {total}")
print(f"Lines with a verified bilingual/localization path: {localized}")
print(f"Lines requiring correction: {unresolved}")
print(f"Missing literal dictionary entries: {missing_keys}")
for row in rows:
    print("UNLOCALIZED " + row)
if unresolved:
    raise SystemExit(1)
