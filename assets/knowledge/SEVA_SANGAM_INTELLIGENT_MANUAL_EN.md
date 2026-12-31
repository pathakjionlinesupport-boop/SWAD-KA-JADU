# SEVA SANGAM — Smart Manual Guide

## Purpose and Current Platform Rules
SEVA SANGAM is intended for customers worldwide. Customers can choose a country, see the currency associated with that country, enter or select a city, and choose Hindi or English. A service is considered available only when an Admin has enabled it for that country and city. UPI payments are currently available only in India. Requests from other countries must reach the Order Box as enquiries without requiring payment. This guide describes only controls that are actually connected in the current app. It must not claim that an unavailable option exists.

## Seven Separate Service Modules
1. Swad Ka Jadu — food.
2. Ghar Seva — home and shop work.
3. Sanskar Seva — religious and ceremony services.
4. Vivah Sangam — marriage introductions.
5. Daawat — catering, tiffin, bhandara and event food.
6. Haridwar Yatra — vehicles and accommodation.
7. Rozgar Sangam — workers and employment.

Each service must retain its own identity, sub-services and availability. Customer UID and shared platform infrastructure may be common, but business data belonging to one service must not be mixed into another service module.

## Choose Country, City, Language and Currency
**Customer steps**
1. On the first Welcome screen, choose Hindi or English.
2. Select “Choose your country and city”.
3. Search for and select a country. Its ISO code and available currency code are shown.
4. Enter your city.
5. Continue. Your selection is saved.

**Important:** A city entered by a customer does not automatically enable a service. If a service is unavailable in the selected country or city, the customer must be clearly offered a way to send a request or ask about availability. UPI payments are only for India. Do not ask customers outside India for UPI, UTR or payment screenshots.

## Smart Chat Box — Currently Supported Commands
Chat works only after a verified Admin session and security checks. Write clear commands that describe one task and identify the exact record. An unclear command must not cause a live change.

**Currently supported action types**
- Update a product: “Set the price of Product ID SKJ-PRD-000001 to 150 and keep it available.” Use only a product ID that exists in the catalogue.
- Show or hide a category: “Hide the breakfast category from the customer screen.” At least one category must remain visible.
- Contact settings: “Stop showing WhatsApp in customer contact details.” Only permitted contact fields may be changed.
- Publish a poster: “Create and publish a poster for the service theme.” Only the approved title, headline, message and theme fields may be used.

Job searches, government-scheme searches, marriage matching and vehicle matching that use the existing Draft flow must go to Draft Box. No proposal is approved or published until Admin selects Accept. Do not use Chat to change payments, UPI or bank details, PIN, biometrics, customer private information, final booking confirmation or account deletion.

**Do not assume these are directly available in Chat:** all service/sub-service/country/city controls, editing all 500 topics, a complete category/product photo editor, and Trash restore. Until a validated action exists, use the Manual or an Admin decision.

## Manual Settings — 10 Main Sections
1. **Service controls:** Open the existing service ON/OFF and Food city controls. Use new sub-service, name, icon and all-country city rules only when those controls are visibly available.
2. **Food:** The existing Products tab opens product approval/listing. If Add, Edit, Photo or Discount controls are not visible, use Chat only for supported text, price, availability, category or discount changes. Do not claim that an unavailable photo upload works.
3. **Providers and approvals:** Review applications in Provider tabs. Approve or pause only after verification. Rejection is a status; do not hard-delete a Provider record.
4. **Customers and membership:** View customer records and Membership cards. Do not delete customer records; use an available reversible status or hide option when needed.
5. **Government schemes, jobs and 500 topics:** Review scheme requests/status and topic-source information. Check the source and eligibility before showing a scheme to customers. If an editable topic ON/OFF or content editor is unavailable, do not mistake the source screen for an editor.
6. **Posters:** Show or hide the currently published poster. This is not a control for creating a poster or deleting an old poster.
7. **Contact and payments:** Phone/WhatsApp contact settings and payment/QR settings are separate. Do not change UPI or bank details through Chat; the Admin must verify and make such changes directly.
8. **Trash:** Before deletion, check the record type, number of linked records and restore period. Never permanently delete Orders, payment proof, customer records or the Intelligent Diary. If Trash/Restore is unavailable, do not delete.
9. **Security:** PIN, fingerprint/biometric and recovery options. Never turn security OFF to make a Chat action work.
10. **Diary, Manual, AI, Update/Rollback:** Record every administrative change in the Diary. AI Provider shows the current model/provider and connection status. Update checks use the existing in-app updater; do not install an APK from a ZIP file.

## Draft Box — Accept, Reject and Another Option
- Creating a Draft does not make a live change.
- Accept applies only an allow-listed and verified action. An unsupported action must make no change.
- Another Option creates a new Draft on the same topic.
- Reject permanently removes the selected proposal; it is not sent to Trash and no Restore record is created. Only a verified Admin may do this.
- Source records, linked data and audit entries must remain safe when matching and government Drafts are Accepted or Rejected.
- Do not share customer contact details or confirm a booking before Admin approval.

## Delete, Trash, Restore and Security
**Protected records:** Never permanently delete Orders, payment screenshots/proofs, customer profiles/records or the Intelligent Diary. Keep them only in a hidden, disabled or closed state.

**Ordinary records:** Before deletion, ask for confirmation, show the number and impact of linked records, move one record to Trash at a time, and write a Diary entry for deletion/restore. Keep a snapshot and the original identity of every trashed record. Permanent purge after 30 days must run server-side; a timer that runs only when the phone app is open is not sufficient.

**Important/sensitive records:** Reconfirm the owner PIN and device fingerprint/biometric before moving them to Trash. If biometrics are unavailable or fail, stop the action; never bypass security.

**Restore:** Select the record in Trash, show its source collection and ID, ask for confirmation, restore it to the same source identity and record the Restore in the Diary. If the ID conflicts with an existing record, do not overwrite it; stop and notify the Admin.

## Order Box — Country and Payments
Orders and booking requests from outside India must also reach the Order Box with the customer's selected country/city and service ID. Indian orders may use a separate UPI payment-verification step. Do not show the UPI payment step outside India; keep the request as an enquiry or pending quote. Show the amount to the Admin with its currency code. Do not migrate or delete old orders or payment proof.

## IDs and Data Separation
- Firebase Auth UID is the customer's permanent identity. Do not change or recreate it.
- Give new Provider, product, order and booking records immutable unique IDs.
- Keep partition metadata such as service key, country code and city identifier on every record.
- Before bulk-changing old IDs, require a backup, duplicate scan, reference mapping, migration test and rollback plan.
- Never use a display name, city label or phone number as a database ID.

## What Must Be Recorded in the Diary
For every create/update/enable/disable/Trash/Restore/Purge/approval/failed action, record the actor, action, record type, record ID, timestamp, reason, outcome and safe linked-record count. Never write a PIN, fingerprint template, API key, authentication token, payment screenshot or unnecessary customer private information into the Diary.

## Guide Update Rule for New Features
Any code change that adds a screen, Chat action, data collection, approval path or deletion behaviour must also update the relevant heading and steps in this bundled guide. An automated test must check that the guide asset is bundled and opens from Manual Settings. A capability may be described as available only when its UI, service, Firestore rule and verification path exist.

## 95% Intelligent / 5% Admin Operating Model
The goal is 95% intelligent automation for routine search, sorting, matching, translation, reporting and suggestions. The Admin's 5% is final verification, sensitive decisions and approval. This is a target, not a claim that unavailable automation is active. AI must never apply live changes by itself.

## Draft Box Contract
- Every new AI proposal must first go to Draft Box; Chat Box must not present a Draft as a live change.
- Accept applies only an allow-listed, verified and Admin-authorized action.
- Another Option creates a new Draft on the same topic.
- Reject permanently removes the proposal; rejected proposals are not kept in Trash/Restore.
- Provider assignment, booking confirmation, payment verification or publication must not happen without Admin approval.

## Intelligent Readiness Protocol
Before saying a task is ready, compare the relevant UI, service, data path, Firestore permission and validation code. If any required part is missing, data is incomplete or a security check fails, stop the action and explain why.

### I AM READY
Use this status only after all required checks are complete, the data/record identity is verified and the proposed action follows the existing allow-list and Admin approval rules.

### BLOCKED
If a check, source, permission, linked record or security confirmation is missing or fails, keep the status BLOCKED. Do not guess or bypass security.

## Where Data Is Stored
- Login identity and permanent customer identity are linked to the Firebase Authentication UID.
- App business records and Admin-managed collections are stored in Firebase Cloud Firestore. Do not change a collection or record ID without a migration plan.
- Existing UPI payment proof/screenshots are stored in Firestore. Do not remove them through ordinary Trash/Purge or proposal rejection.
- Never write the owner PIN, biometric template, API key or authentication token into the Diary or Manual.
- Confirm the actual data location from the relevant service and Firebase configuration; do not claim a storage location based only on a UI label.
