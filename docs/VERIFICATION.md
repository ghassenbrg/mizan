# Development verification

The acceptance IDs refer to the supplied [brief](Mizan-App-Brief.md#11-acceptance-tests-claude-must-implement). All entered amounts, quotes and names used for tests and captures are fictional. Tests freeze the evaluation day. They do not call price services.

| Check | Result |
| --- | --- |
| Flutter doctor -v | Flutter stable 3.44.0, Dart 3.12.0, Xcode 27.2. Android SDK installed. Some Android SDK licences are unaccepted. No licence was accepted on the user's behalf. |
| Dependency resolution | Passed. Versions pinned in pubspec.lock |
| Dart format and Flutter analysis | Passed |
| flutter test | 43 passed |
| Integration journey on iPhone 17 simulator, iOS 27.0 | Passed |
| Integration journey on Android 15 emulator, from a clean export of the repository | Passed |
| Android debug APK and arm64 iOS simulator bundle | Built |
| Live ECB request, recent and historical dates | Passed with USD/JPY on 26 December 2026 |
| Android notification icon | Displayed on the emulator with a directly shown notification. Scheduled delivery was not tested |
| Flutter screenshot harness | Six fictional app renders and platform icons generated. Light, dark, wealth, calendar and setup screens inspected. [iPhone 17 simulator launch](screenshots/iphone-17.png) also verified |

The device test creates a fresh database, completes recommended setup, types an opening amount and a price, saves, advances a synthetic clock, confirms coverage and pays part of the first assessment. It closes and reopens SQLite, verifies the OS-backed key can decrypt the records and evaluates the next year. Future valuation and payment steps use the controller directly. The integration tests use local inputs without requiring a network connection. No physical airplane-mode test was performed.

## Coverage

- [Replay tests](../test/replay_test.dart) cover T01–08, T10–16, T18–22 and missed years. They include 1,800 calendar round trips and 100 seeded reservation, transfer and undo cases.
- [Journey tests](../test/journey_test.dart) cover T09, T17, T23 and T24, duplicate occurrences, gold purity, formula escaping, export generation, late known dates and movement of locked dates. Small screens are exercised in all four locales. The Arabic case uses dark mode, larger text, masked balances, Arabic-digit payment entry and payment history.
- [Regression tests](../test/regression_test.dart) cover unique entry IDs, restoring a backup after a repeated import, old shortfalls, linked same-day debits, liability balances, amount parsing, region defaults, ECB parsing, import validation, export encoding, immediate language changes, errors inside sheets and preset resets.
- [Device integration](../integration_test/app_test.dart) exercises the platform storage and UI journey. The tests are regression coverage for the named examples. They do not certify every subcase of the brief.

## Outstanding work before public release

1. Obtain qualified review of the four school presets, particular debt choices, price-only interruptions, translations and examples. The source register maps intended evidence. It does not establish certification.
2. Complete translation of advanced settings, warnings, sources and dynamic descriptions. The current PDF renderer covers Latin-1 only. Use CSV for non-Latin text. Verify native screen readers, keyboard variants, very large fonts, biometric cancellation, app switching, encrypted file round trips and notification delivery on physical devices.
3. Exercise ECB holiday behaviour and review provider terms before distribution. Metals require manual or CSV input. An adapter interface is provided, with no authorised bullion service configured. Region and currency suggestions are strongest for the listed regions. Check the IANA zone when setting up a new profile.
4. Import has a fixed set of English and Japanese mappings and a batch confirmation. The preview shows up to 150 entries. A fully editable column mapper, per-row overlap resolution, all Windows CP932 extensions, Savings column L and automatic transfer matching remain incomplete. Reconcile uncertain movements manually. Linked debits require exact matches.
5. The journal replays full change history and stores an encrypted aggregate per profile. It lacks incremental daily cache invalidation, large-ledger benchmarks, crash injection and a migration test from a deployed older version. Same-day input order is preserved. Automatic detection of ambiguous intraday dips, full month shading and bounded estimates for gaps remain incomplete.
6. Historical corrections are flagged for review. There is no complete approval workflow for complex split or merged obligations. Use the original receipt and proposed change together. Same-currency credits can be reconciled to additional assessments. Multi-currency excess, post-settlement card credit carryover, partial credit reversals and automatic allocation across multiple accounts need more work. The spending and coverage choices depend on user-entered facts.
7. Reminder times are whole hours and up to 60 upcoming dates are scheduled. Verify OS limits, reboot behaviour and permission changes before relying on reminders. Device release signing, distribution builds and publication were outside this development run.
