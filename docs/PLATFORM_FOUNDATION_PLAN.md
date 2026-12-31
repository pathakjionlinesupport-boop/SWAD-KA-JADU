# SEVA SANGAM — Platform foundation and Admin control boundaries

यह दस्तावेज़ PR #97 में आगे के implementation के लिए स्थायी architecture contract है। यह international payments, additional countries, currencies, languages या launch नहीं करता।

## Product direction

- SEVA SANGAM को multi-service platform के रूप में विकसित करना है; आगे प्रत्येक बड़ी service अलग app बन सके।
- अभी launch market भारत है। Hindi और INR वर्तमान defaults हैं, architecture constants नहीं।
- International features अभी implement नहीं होंगे। उनका विस्तार configuration और module boundaries के जरिए बाद में होगा।
- ग्राहक प्राप्ति और मौजूदा सात सेवाओं की reliability प्राथमिकता है।

## Module isolation

हर service के अपने:
- stable service key और service-scoped subservice keys;
- catalog / provider / booking / operational data boundaries;
- availability controls और configuration;
- permission checks और audit trail।

एक service की business rules दूसरी service में import या mix नहीं होंगी। Shared identity, authentication, payment rails, notification transport और platform settings अलग shared infrastructure होंगे। Shared infrastructure service-specific business data का owner नहीं बनेगा।

नई service को central registry और module metadata से discover होना चाहिए; केवल नई service के लिए Manual Setting का नया hard-coded navigation box जोड़ना आवश्यक नहीं होना चाहिए। मौजूदा सात services को migrate किए बिना नई registry को source-of-truth घोषित नहीं किया जाएगा।

## Geographic and money configuration

Country, region/city, locale, timezone and currency must be runtime configuration:
- country: ISO 3166-1 alpha-2;
- locale: BCP 47 language tag;
- currency: ISO 4217;
- timezone: IANA timezone;
- region/city identifiers: stable opaque IDs, display names separately.

India / hi-IN / INR / Asia-Kolkata may be the current defaults. UI labels and numeric values must not be used as database identifiers. Currency formatting must use configured currency code and locale. Do not add international payment providers until separately approved.

## Stable identity and future partitioning

- Existing Firebase Auth UID remains the customer identity; never replace or regenerate it.
- Existing Firestore document IDs remain valid and immutable.
- New provider, order and booking records should receive a globally unique immutable record ID and retain their service key and tenant/region partition metadata.
- Do not bulk-rewrite existing IDs without a migration plan, duplicate detection, reference mapping, rollback and backup.
- Partitioning later should use stable IDs and metadata, not city or service display names.

## Admin control contract

The ten Manual Setting boxes are a navigation grouping, not ten separate implementations. Every operation should reuse the existing service/API and expose consistent search, current state, edit and safe availability controls. Permanent delete is not a default action.

Chat may directly execute only validated low-risk allow-listed actions after Admin PIN + biometric authorization. Payment, UPI/bank details, PIN, security, identity, consent, irreversible actions and sensitive customer data remain outside Chat. Draft approval is retained for actions whose business impact or external publication requires human approval.

## Trash / restore lifecycle — not yet implemented

The reviewed PR branch contains:
- local encrypted Admin Draft storage; rejected local drafts are removed immediately;
- Firestore Admin approval status updates;
- explicit permanent-delete behavior for selected matching/government Draft collections;
- append-only Intelligent Diary with Firestore rules denying update/delete.

No universal shared 30-day Trash / Restore / Undo service was found in the reviewed Manual Setting, Draft Store, Provider approval, Diary or Firestore rules.

A safe implementation requires all of:
1. explicit per-collection soft-delete allowlist and protected-record denylist;
2. move-to-trash metadata plus snapshot/reference preservation;
3. relationship count and impact preview before one-at-a-time deletion;
4. owner re-authentication with PIN and device biometric for protected actions;
5. append-only diary event for each move, restore and purge;
6. server-side scheduled expiry at 30 days, not an app-open timer;
7. idempotent purge, retention checks, backup/restore and tests.

Orders, payment proofs, customer records and Intelligent Diary must be excluded from permanent deletion. Until these controls exist, no universal Delete button is exposed.

## Existing capabilities reused in the ten-box Manual Setting

- Service ON/OFF and Food city controls reuse their existing Firestore screens.
- Food product approval reuses the existing Products tab.
- Provider approval reuses the existing multi-tab approval screen.
- Customer directory and membership reuse existing screens.
- Government request queue and 500-topic source information reuse existing screens.
- Poster box changes only the active/hidden state of the existing published poster; it does not create or replace posters.
- Contact and payment reuse existing screens.
- Security reuses the existing local security screen.
- Diary, owner manual, Work Registry, AI Provider and updater reuse existing screens/actions.

## Explicit gaps after this increment

- Full CRUD for service names/icons/subservices and city-wise availability across all seven services.
- Full Food product editor for every product field, image upload and category management.
- Editable/enable-disable content for every one of the 500 topics.
- A universal 30-day Trash with restore, relationship preview and server-side expiry.
- Direct Chat actions for service/subservice/city/catalog/topic/scheme/poster controls, each with strict allowlists, read-back verification and diary.
- Shared platform runtime configuration and module registry integration across customer/provider/order flows.
- Global stable ID migration strategy and per-service data partitioning implementation.
- Rollback for all supported configuration/content changes.

These are not represented as completed by the ten-box navigation change. No international launch or payment support is included.
