#!/usr/bin/env python3
"""Source audit for Hindi literals in customer-facing Flutter screen UI."""
from pathlib import Path
import re

ROOT = Path("lib/screens")
UI = re.compile(r"\bText\s*\(|\b(labelText|hintText|helperText|tooltip|title|subtitle|label)\s*:|SnackBar\s*\(")
HINDI = re.compile(r"[\u0900-\u097F]")
BILINGUAL = re.compile(r"serviceText\s*\(|AppText\.get\s*\(|\b(?:hi|hindi|english)\s*\?|Localizations\.localeOf|languageCode\s*==")
excluded = {"admin"}
total = bilingual = unresolved = 0
rows = []
for path in sorted(ROOT.glob("*.dart")):
    if path.stem.startswith("admin_"):
        continue
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if not UI.search(line) or not HINDI.search(line):
            continue
        # Ignore comments and canonical data declarations that are not rendered on this line.
        stripped = line.strip()
        if stripped.startswith("//") or stripped.startswith("///") or stripped.startswith("*"):
            continue
        total += 1
        if BILINGUAL.search(line):
            bilingual += 1
        else:
            unresolved += 1
            rows.append(f"{path}:{number}: {stripped[:180]}")
print(f"Customer-facing UI lines containing Hindi: {total}")
print(f"Lines with an explicit bilingual/localization path on the same line: {bilingual}")
print(f"Lines requiring review for possible Hindi leakage in English mode: {unresolved}")
for row in rows:
    print("UNLOCALIZED " + row)
