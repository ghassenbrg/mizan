# Mizan

[![CI](https://github.com/ghassenbrg/mizan/actions/workflows/ci.yml/badge.svg)](https://github.com/ghassenbrg/mizan/actions/workflows/ci.yml)

**A private, offline zakat journal for iPhone and Android.** Mizan (ميزان, "balance") tracks your savings over Hijri years and shows how much zakat al-mal may be due, when, why, and what you have already paid.

| Home | Wealth | Calendar | Dark mode |
| --- | --- | --- | --- |
| ![Home screen with the remaining amount and the zakat year](docs/screenshots/home.png) | ![Wealth chart compared with nisab](docs/screenshots/wealth.png) | ![Calendar of reviews and entries](docs/screenshots/calendar.png) | ![Home screen in dark mode](docs/screenshots/dark.png) |

All figures shown are from the built-in fictional demo.

> [!IMPORTANT]
> Mizan is a development build that produces personal estimates. It is not a religious ruling. The school presets, translations and examples are **pending qualified review**. Mizan records payments you made elsewhere and never moves money.

## Features

- **Explainable amounts.** Each assessment lists its assets, debts, nisab, prices, rate and rounding.
- **Real Hijri anniversaries**, using the Umm al-Qura calendar with local adjustments. Paying late does not move the date.
- **Configurable method.** Start from a Maliki, Hanafi, Shafi‘i or Hanbali preset, or customise nisab, debts, income timing and spending order. Changes are previewed first.
- **Several currencies and metals.** Enter dated prices by hand or CSV, or fetch European Central Bank exchange rates on request.
- **Cards and debts.** Bills reserve money until the bank debit, so spending is counted once.
- **CSV import** in UTF-8 or Shift-JIS, with a preview, duplicate detection and undo.
- **Private by design.** No account, ads or analytics. The journal is encrypted on the device, with optional device lock and password-protected backups.
- **English, Arabic, French and Japanese**, with right-to-left layout. Some advanced labels and messages are still in English.

## Getting started

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.44 or later on the stable channel, plus Xcode for iOS or the Android SDK and JDK 21 for Android.

```sh
git clone https://github.com/ghassenbrg/mizan.git
cd mizan
flutter pub get
flutter run
```

If several devices are connected, list them with `flutter devices` and add `-d DEVICE_ID`. The iOS debug configuration targets simulators on Apple Silicon. Release signing is not configured.

## Using Mizan

1. **Look around.** Choose **Explore the demo**. It has its own journal and never touches your data.
2. **Set up.** Check the language, region, currency and time zone. **Use recommended settings** skips to adding wealth with the Maliki defaults.
3. **Add wealth.** Enter each balance with the date you held it, then a gold price per pure gram.
4. **Add card bills.** Record the statement, then add a **Settlement** when the bank is actually debited.
5. **Check in monthly.** Confirm balances and resolve anything marked **Needs review**. Mizan asks about gaps instead of guessing.
6. **Record payments.** Open an assessment and enter what you paid. Partial payments are supported.
7. **Back up.** Use **Settings → Encrypted backup** before changing phones. A lost password cannot be recovered. See [privacy and recovery](docs/PRIVACY.md).

Sample import files are in [`assets/`](assets/).

## Development

```sh
dart format lib test integration_test tool
flutter analyze
flutter test
flutter test integration_test -d DEVICE_ID   # full journey on a simulator or emulator
flutter test tool/screens_test.dart          # macOS: regenerates screenshots and icons
```

| Path | Contents |
| --- | --- |
| [`lib/domain/`](lib/domain/) | Exact arithmetic, Hijri calendar and the deterministic calculation engine |
| [`lib/data/`](lib/data/) | Encrypted SQLite storage, backups and CSV import |
| [`lib/services/`](lib/services/) | Exchange rates, reminders and exports |
| [`lib/ui/`](lib/ui/) | Screens |
| [`lib/l10n/`](lib/l10n/) | Translations |

Keep `image` 4.5.4 and `flutter_local_notifications` 22.3.3 pinned unless you retest backups and the Android build.

### Documentation

- [Calculation rules and assumptions](docs/RULES.md)
- [Privacy, storage and recovery](docs/PRIVACY.md)
- [Verification and known limitations](docs/VERIFICATION.md)
- [Design note](docs/design.md) and [original product brief](docs/Mizan-App-Brief.md)

## Contributing

Issues and pull requests are welcome, especially corrections to the rules or translations with a source. Add a test for any calculation change, and use only fictional data in issues, tests and screenshots.

## License

[MIT](LICENSE)
