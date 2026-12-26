# Verification and known limitations

The acceptance IDs refer to the [brief](Mizan-App-Brief.md#11-acceptance-tests-claude-must-implement). All amounts, prices and names used in tests and captures are fictional. Tests freeze the evaluation day. They do not call price services.

Passing tests show that the code does what the examples expect. They do not show that the rules are religiously correct. The school presets have not been reviewed by a scholar. See [RULES.md](RULES.md).

## Checks to run

| Check | Command | Where it runs |
| --- | --- | --- |
| Dependency resolution | `flutter pub get --enforce-lockfile` | CI on every push and pull request |
| Formatting | `dart format --output=none --set-exit-if-changed lib test integration_test tool` | CI |
| Static analysis | `flutter analyze` | CI |
| Unit and widget tests | `flutter test` | CI |
| Device journey | `flutter test integration_test -d DEVICE_ID` | By hand, on a simulator or emulator |
| Screenshots and icons | `flutter test tool/screens_test.dart` | By hand, on macOS |
| Builds | `flutter build apk --debug`, `flutter build ios --simulator` | By hand |

CI uses Flutter 3.44.0 on the stable channel. Results are not copied into this file, because they change with every run. Read the CI run for the commit you are checking.

The device journey creates a fresh database, completes recommended setup, types an opening amount and a price, and saves. It then advances a synthetic clock, confirms a check-in and pays part of the first receipt. It closes and reopens SQLite, verifies that the OS-backed key can decrypt the records, and evaluates the next year. Later valuation and payment steps use the controller directly. The journey uses local inputs and needs no network.

### Recorded for 1.0.0 on 26 December 2026

Checked once on the working tree that became 1.0.0, on one Mac:

- `flutter analyze` reported no issues and `flutter test` passed.
- The device journey passed on an iPhone 17 simulator (iOS 27.0).
- The demo was opened by hand on that simulator in Arabic and Japanese: home, the add-entry sheet, an entry form and Settings. Right-to-left layout and the translated text were checked by eye.
- An unsigned iOS release build compiled (`flutter build ios --release --no-codesign`).
- An Android release APK was built with R8, debug-signed, from a clean copy. That copy was taken before the last text and layout changes, which touched Dart only. The APK was not installed on an emulator or a phone.

Not repeated for 1.0.0: the Android device journey, the live ECB request, notification delivery, and anything on a physical phone.

### Recorded for the development build, before the 1.0.0 changes

These were checked once on the earlier build and must be repeated for a release:

- The device journey passed on an iPhone 17 simulator (iOS 27.0) and on an Android 15 emulator, from a clean export of the repository.
- An Android debug APK and an arm64 iOS simulator bundle were built.
- A live ECB request for a recent and a historical date succeeded with USD/JPY on 26 December 2026.
- The Android notification icon was displayed on the emulator with a directly shown notification. Scheduled delivery was not tested.
- The screenshot harness produced the fictional app renders and platform icons. An [iPhone 17 simulator launch](screenshots/iphone-17.png) was also checked.

No physical airplane-mode test was performed, and no test on a physical phone is recorded.

## Coverage

- [Replay tests](../test/replay_test.dart) cover T01–08, T10–16, T18–22 and missed years. They include 1,800 calendar round trips and 100 seeded reservation, transfer and undo cases. T18 checks that an unpaid receipt follows the journal and a paid one stays fixed.
- [Journey tests](../test/journey_test.dart) cover T09, T17, T23 and T24, duplicate occurrences, gold purity, formula escaping, export generation, late known dates and a fixed receipt moved by a calendar correction. T24 covers the current backup format, a wrong password, a damaged file, a password in Arabic script and a ZIP backup from an earlier version. Small screens are exercised in all four languages. The Arabic case uses dark mode, larger text, masked balances, Arabic-digit payment entry and payment history.
- [Fix tests](../test/fixes_test.dart) pin the behaviour changed before 1.0.0, each with the smallest journal that shows it:
  - a receipt is fixed only once a payment counts towards it;
  - keeping the date below the nisab does not block later years, and a short year in start-and-end mode simply restarts;
  - an old price mid-year does not block the zakat date, but the zakat date itself still needs a current price;
  - the newest price wins, and a typed one wins on the same day;
  - a payment on the day of a price dip does not restart the year;
  - accepting day 29 does not accept an old price;
  - statements and unbilled card spending, a bill matched to a recorded debit, and loans;
  - a known zakat date that is still ahead, and a local date for it;
  - accounts left out of zakat, and running balances on both sides of a transfer;
  - CSV amounts with decimal commas, an ambiguous three-decimal amount, files that list the newest row first or start part-way through, and re-import after renaming an account;
  - the four school presets;
  - Hijri dates outside the supported range are refused.
- [Regression tests](../test/regression_test.dart) cover unique entry IDs, restoring a backup after a repeated import, old shortfalls, linked same-day debits, loan balances, amount parsing, region defaults, ECB parsing, import validation, export encoding, immediate language changes, errors inside sheets and preset resets.
- [Wording tests](../test/words_test.dart) check that every text shown on screen has a French, Arabic and Japanese translation with the same placeholders, and that engine messages become sentences.
- [Device integration](../integration_test/app_test.dart) exercises the platform storage and the UI journey.

The tests are regression coverage for the named examples. They do not certify every subcase of the brief.

## Calendar comparison

The Hijri table of the `hijri` package 3.0.1 was compared once, month start by month start, with ICU 77.1 (`islamic-umalqura`, through Node.js 24) for 1359 to 1498 AH. This check is not part of the automated tests.

- 1420 to 1450 AH: the two agree except for one month in 1427 and one in 1446, each a day apart.
- From 1451 AH (May 2029): two to six months a year start a day apart.
- Before 1420 AH (April 1999): most years differ in several months.

Neither table is an official announcement. Use the calendar adjustment or a local date where they matter.

## Known limitations and outstanding work

1. **Scholarly review.** The four school presets, the debt choices, the handling of price-only and debt interruptions, the translations and the examples have not been reviewed by a scholar. A review is recommended before relying on them. The source register maps intended evidence. It does not establish certification.
2. **Physical devices.** Not verified on real phones: native screen readers, keyboard variants, very large fonts, cancelling the biometric prompt, the app lock after the phone's passcode is removed, app switching, the recovery screen after a real phone move, an encrypted backup saved to a file provider and restored on another phone, and notification delivery.
3. **Exports.** The PDF renderer covers Latin-1 only, so PDF is offered in English and French. Arabic and Japanese get CSV. Account names in another script print as "?" in a PDF. Exports are not encrypted.
4. **Prices.** ECB rates exist only for the currencies in the ECB feed, and holiday behaviour has not been exercised live. Review the provider's terms before distribution. Gold and silver need manual or CSV input. An adapter interface for a metal price service exists, with none configured. A new profile takes the phone's time zone and suggests a currency for the regions listed in `main.dart`. Check both on the first screen.
5. **Calendar.** Dates after 1450 AH are projections. See the comparison above.
6. **Import.** There is a fixed set of English and Japanese column mappings and one confirmation for the whole file. The preview shows up to 150 entries. A fully editable column mapper, per-row overlap resolution, all Windows CP932 extensions, Savings column L and automatic transfer matching remain incomplete. Reconcile uncertain movements by hand. Linked debits require exact matches.
7. **Scale and recovery.** The journal replays the full history and stores one encrypted record per profile. It lacks incremental daily cache invalidation, large-ledger benchmarks, crash injection and a migration test from a deployed older version. Same-day input order is preserved. Automatic detection of ambiguous intraday dips, full month shading and bounded estimates for gaps remain incomplete.
8. **Corrections.** A receipt with no payment is worked out again from the journal, so corrections and back-filled history take effect without any approval step. A receipt that a payment counts towards is fixed. If the journal later disagrees with it, Mizan shows the old and new figures and asks before saving, but there is no workflow for splitting or merging paid obligations. Compare the fixed receipt and the proposed change yourself. Same-currency credits can be reconciled to additional receipts. Multi-currency excess, card credit carried over after a bill is paid, partial credit reversals and automatic allocation across several accounts need more work. The spending and coverage choices depend on facts the user enters.
9. **Reminders.** Times are whole hours and up to 60 upcoming dates are scheduled. They are planned again whenever the journal opens or the day changes while the app is open, and after a save. Card payment reminders apply to cards only, not loans. Android delivery is inexact. Verify OS limits, reboot behaviour and permission changes before relying on reminders.
10. **Distribution.** Nothing has been submitted to a store. See [RELEASE.md](RELEASE.md) for what the publisher still has to do.
