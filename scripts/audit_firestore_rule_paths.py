#!/usr/bin/env python3
"""Audit executable Firestore match declarations against the explicit baseline."""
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
expected_paths = {
    "/system/customerCounter",
    "/system/idCounters/sequences/{recordType}",
    "/serviceControls/current",
    "/foodCityControls/{cityId}",
    "/restaurantPartners/{ownerUid}",
    "/restaurantProducts/{productId}",
    "/products/{productId}",
    "/categorySettings/current",
    "/publishedPosters/current",
    "/paymentSettings/current",
    "/orders/{orderId}",
    "/paymentProof/{proofId}",
    "/customers/{uid}",
    "/cateringBookings/{bookingId}",
    "/haridwarTravelBookings/{bookingId}",
    "/specialServiceBookings/{bookingId}",
    "/serviceProviders/{providerId}",
    "/serviceWorkers/{workerId}",
    "/marriageProfiles/{profileId}",
    "/specialServiceSettings/current",
    "/systemSettings/customerScreenVisibility",
    "/customerIdentityLinks/{newUid}",
    "/membershipCards/{uid}",
    "/membershipCardSettings/{settingId}",
    "/matchingDrafts/{draftId}",
    "/confirmedMatches/{matchId}",
    "/contactSettings/current",
    "/serviceMatchProposals/{proposalId}",
    "/adminIntelligentDiary/{entryId}",
    "/governmentSchemeRequests/{requestId}",
    "/governmentSchemeDrafts/{draftId}",
    "/governmentSchemes/{schemeId}",
    "/productOrderLinks/{productId}",
    "/productCategories/{categoryId}",
    "/platformServices/{serviceId}",
    "/platformServiceAvailability/{locationId}",
    "/dailyTopicSettings/{topicId}",
    "/adminTrash/{trashId}",
    "/adminAiGovernance/{documentId}",
    "/adminWorkRegistry/{taskId}",
    "/localAdminDrafts/{draftId}",
    "/adminAiPermissions/{permissionId}",
    "/adminDraftActionHistory/{historyId}",
    "/adminWorkRegistryControl/{controlId}",
    "/adminWorkRegistry/{taskId}/checkpoints/{checkpointId}",
    "/adminWorkRegistryBackups/{backupId}",
    "/recordChunks/{chunkId}",
    "/reportChunks/{chunkId}",
}
root_count = counts.get(root, 0)
collection_count = len(entries) - root_count
actual_paths = set(counts) - {root}
missing_paths = expected_paths - actual_paths
unexpected_paths = actual_paths - expected_paths

print(f"Executable match blocks: {len(entries)}")
print(f"Root scope blocks: {root_count}")
print(f"Collection/document declarations: {collection_count}")
print(f"Unique path expressions: {len(counts)}")
print(f"Duplicate path expressions: {duplicates or 'none'}")
print(f"Missing baseline paths: {sorted(missing_paths) or 'none'}")
print(f"Unexpected paths: {sorted(unexpected_paths) or 'none'}")
for line, path in entries:
    print(f"{line}: {path}")

if root_count != 1 or collection_count != 48 or duplicates or missing_paths or unexpected_paths:
    raise SystemExit("Firestore match path audit failed; review firestore.rules and update the explicit baseline.")
