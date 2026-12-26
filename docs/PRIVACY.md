# Local data and recovery

Mizan requires no registration. There are no bank connections, ad SDKs, analytics or donation transfers. A payment is a record of an action made elsewhere. Use aliases, never account numbers, passwords or card credentials.

## Local storage

The device database uses SQLite. Version 1 creates the profile table and version 2 adds an optimistic revision counter. The migrations live in [store.dart](../lib/data/store.dart). Each row contains a profile ID, revision and an AES-GCM encrypted journal. The key is generated per profile with the cryptography library and stored with flutter_secure_storage. Personal and demo records use different keys. The journal contains the policy versions, accounts, entries, decisions, observations, quotes, locked assessment lines and audit log. Lot balances, daily positions and reminder dates are rebuilt. A stale write fails instead of overwriting a newer revision.

Masking hides displayed amounts. The optional system authentication gate is separate from encryption. Android uses FLAG_SECURE, which also prevents normal screenshots. iOS covers the active window before the scene becomes inactive. OS keyboards, accessibility tools and user-selected file providers have their own privacy behaviour. Verify platform protections on physical devices before release.

Android app backup is disabled. iOS may include encrypted app data in device backups depending on system settings. A device backup alone may be unusable if its corresponding key is unavailable. Reinstalling or losing the phone can lose access. Use a portable backup before switching phones.

## Network and files

Only the explicit ECB action fetches a public reference file. It requests either the 90-day or the full history XML, depending on the date, and never names your currencies or holdings. The server sees the device's network metadata. No event descriptions, balances or payment details are sent. Gold and silver prices are entered manually or via a local CSV. There is no bundled bullion key.

Use Settings → Encrypted backup. Choose a long unique password of at least 12 characters. The archive library writes an AES-encrypted ZIP containing mizan-v1.json, without the device key. Keep the password separately. There is no password recovery. Restore decodes and checks the file, rebuilds the candidate in memory, and shows a preview before an atomic replacement. The existing device lock setting is retained and notifications are disabled on restore. Restore only trusted files. An archive password does not identify its author.

PDF and CSV are plain text or readable documents, even with names redacted. Confirm a trusted destination in the system picker. A cloud-backed destination may upload the file. Exports are generated in memory. Imported picker files are cleared where supported. Deletion removes the selected journal and device key. It cannot revoke files saved elsewhere.
