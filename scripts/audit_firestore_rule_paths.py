#!/usr/bin/env python3
"""Audit executable Firestore match declarations, excluding comments."""
from collections import Counter
from pathlib import Path
import re

source = Path("firestore.rules").read_text(encoding="utf-8")
# Firestore rules do not support nested block comments; remove // comments.
active_lines = [line.split("//", 1)[0] for line in source.splitlines()]
pattern = re.compile(r"^\s*match\s+(.+?)\s*\{\s*$")
entries = []
for line_number, line in enumerate(active_lines, 1):
    match = pattern.match(line)
    if match:
        entries.append((line_number, match.group(1)))

counts = Counter(path for _, path in entries)
duplicates = {path: count for path, count in counts.items() if count > 1}
root = "/databases/{database}/documents"
root_count = counts.get(root, 0)
collection_count = len(entries) - root_count

print(f"Executable match blocks: {len(entries)}")
print(f"Root scope blocks: {root_count}")
print(f"Collection/document declarations: {collection_count}")
print(f"Unique path expressions: {len(counts)}")
print(f"Duplicate path expressions: {duplicates or 'none'}")
for line, path in entries:
    print(f"{line}: {path}")

if len(entries) != 31 or root_count != 1 or collection_count != 30 or duplicates:
    raise SystemExit("Firestore match path audit failed; review firestore.rules and update the audit baseline.")
