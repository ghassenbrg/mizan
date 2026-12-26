# Privacy, local data and recovery

Mizan requires no registration. There is no server, no bank connection, no ad SDK, no analytics and no donation transfer. A payment is a record of an action made elsewhere. Use aliases, never account numbers, passwords or card credentials.

The same policy is shown in the app under Settings → Privacy policy. Settings → About Mizan shows the version and the open-source licences.

## Local storage

The device database uses SQLite. Version 1 creates the profile table and version 2 adds an optimistic revision counter. The migrations live in [store.dart](../lib/data/store.dart). Each row contains a profile ID, a revision and the journal encrypted with AES-256-GCM. The profile ID is authenticated with it. The key is random, generated per profile with the cryptography library, and stored with flutter_secure_storage, which uses the Android Keystore and the iOS Keychain. Personal and demo records use different keys.

The journal contains the settings, rule versions, accounts, entries, decisions, check-ins, prices, the receipts fixed by a payment and the audit log. Lot balances, daily positions and reminder dates are rebuilt. A stale write fails instead of overwriting a newer revision.

On Android the secure storage is opened with `resetOnError: false`, so a failed read never erases the key. On iOS no keychain option is set. The plugin defaults apply: the key can be read only while the phone is unlocked, and it is not synchronised through iCloud Keychain.

## Screen protection and app lock

Hiding amounts masks the figures on screen. Android uses FLAG_SECURE, which also prevents normal screenshots. iOS covers the window before the scene becomes inactive. OS keyboards, accessibility tools and user-selected file providers have their own privacy behaviour.

Settings → App lock asks for Face ID, fingerprint or the device passcode when Mizan opens and when it returns from the background. Turning it on or off asks for the same check. It is a gate on the screen. It is separate from encryption and does not change the key. If the phone no longer has any passcode, there is nothing to check against: Mizan opens and turns the lock off rather than locking you out.

Reminders are local notifications scheduled on the phone. Their text is generic and shows no amount.

## Device backups and a new phone

On Android, Mizan's data is excluded from cloud backup and from device-to-device transfer. The manifest sets `allowBackup` and `fullBackupContent` to false, and the [data extraction rules](../android/app/src/main/res/xml/data_extraction_rules.xml) exclude every app data domain from both. Nothing moves to a new Android phone by itself.

On iOS, device backups are controlled by iOS. A backup can include the encrypted database. Mizan does not mark the key as device-only, so whether the key travels with a backup or transfer depends on how iOS made it. Do not rely on it.

Reinstalling the app or losing the phone can lose access. The only supported way to move a journal is the encrypted backup described below. Save one before you change or reset your phone.

## If the journal cannot be opened

If the database is present but its key is missing, or the data cannot be decrypted, Mizan shows a recovery screen instead of the journal. This happens after a move to a new phone that brought the database without the key. The same screen appears for any other failure to open the journal.

The screen offers two actions. **Try again** opens the journal once more. Use it first: a phone that was still locked can look like a lost key. **Erase and start again** asks for confirmation, then deletes the unreadable database and its keys. You can then restore an encrypted backup from the first setup screen. Without a backup the old journal cannot be recovered.

## Network

Mizan makes one kind of network request, and only when you tap **Get the ECB reference rate** while adding a price. It downloads a public XML file of euro reference rates from `www.ecb.europa.eu`: the 90-day file for a recent date, and the full history file for an older date or when the 90-day file has no rate for that day. The request does not name your currencies, dates, balances or anything else about you. As with any website, the server sees the device's network address.

The ECB publishes reference rates for the euro against a fixed list of currencies: USD, JPY, CZK, DKK, GBP, HUF, PLN, RON, SEK, CHF, ISK, NOK, TRY, AUD, BRL, CAD, CNY, HKD, IDR, ILS, INR, KRW, MXN, MYR, NZD, PHP, SGD, THB and ZAR. The action is offered only when both currencies are the euro or on that list. A rate between two other currencies is worked out from their two euro rates. The rates are reference rates, normally published on working days around 16:00 CET. Each one is saved under the ECB's publication date, a Europe/Berlin date. For a day without a publication, the latest earlier rate is used.

Every other exchange rate, and all gold and silver prices, are typed in or imported from a local CSV file. There is no bundled metal price service or key.

On Android the app declares internet access for this request, biometrics for the app lock, and start at boot so that reminders are scheduled again after a restart. The notification plugin adds the permissions to show notifications and to vibrate. Mizan asks for the notification permission only when you turn reminders on.

## Encrypted backup

Use Settings → Encrypted backup. Choose a long unique password of at least 12 characters and type it twice. Mizan saves one file named `mizan-<date>.mizan` where you choose. It holds the whole journal and not the device key. Keep the password separately. There is no password recovery.

The file (format version 2) is laid out as follows:

| Part | Size | Contents |
| --- | --- | --- |
| Magic | 7 bytes | `MIZAN2` and a line feed |
| Rounds | 4 bytes | PBKDF2 round count, big-endian. Mizan writes 600,000 |
| Salt | 16 bytes | Random |
| Box | the rest | AES-256-GCM: 12-byte nonce, ciphertext, 16-byte tag |

The key is PBKDF2-HMAC-SHA256 of the password with that salt and round count. The plaintext is the journal as gzipped JSON. The first 27 bytes, the header, are authenticated as associated data, so a changed round count or salt fails the check.

Backups written by versions before 1.0 are password-protected ZIP files holding `mizan-v1.json`. They can still be restored.

Restore is under Settings → Restore backup and on the first setup screen. Mizan decrypts and checks the file in memory, then shows what it holds: the school, the main currency, the number of accounts and entries, and the next zakat date. After you confirm, it replaces the personal journal in one write. This is also what happens when the restore is started from the demo. A wrong password or a damaged file changes nothing. The app lock setting of this phone is kept and reminders are turned off. Restore only files you trust. A password does not identify who made the file.

## Exports and other files

PDF and CSV exports are not encrypted, and the export page says so. They are readable by anyone who gets the file, even with account names and notes hidden. PDF is offered only in English and French, because the built-in PDF font covers Latin letters only. Arabic and Japanese get the CSV export. Confirm a trusted destination in the system picker. A cloud-backed destination may upload the file.

Exports and backups are generated in memory. On iOS, a file being exported or imported passes through a temporary copy in the app's own storage. The export copy is removed when the save sheet closes, and Mizan clears import copies after reading them. If the app is stopped in between, a copy can remain until the next clean-up.

## Deletion

Settings → Delete profile removes the journal and its device key and cancels its reminders. It cannot revoke backups or exports saved elsewhere.

## Questions

Open an issue at [github.com/ghassenbrg/mizan](https://github.com/ghassenbrg/mizan). Use fictional data only.
