# Mizan

[![CI](https://github.com/ghassenbrg/mizan/actions/workflows/ci.yml/badge.svg)](https://github.com/ghassenbrg/mizan/actions/workflows/ci.yml)

**A private, offline zakat journal for iPhone and Android.** Mizan (ميزان, "balance") tracks your savings over Hijri years and shows how much zakat al-mal may be due, when, why, and what you have already paid.

| Home | Wealth | Calendar | Dark mode |
| --- | --- | --- | --- |
| ![Home screen with the remaining amount and the zakat year](docs/screenshots/home.png) | ![Wealth chart compared with nisab](docs/screenshots/wealth.png) | ![Calendar of reviews and entries](docs/screenshots/calendar.png) | ![Home screen in dark mode](docs/screenshots/dark.png) |

All figures shown are from the built-in fictional demo.

> [!IMPORTANT]
> Mizan gives a personal estimate. It is not a religious ruling, and it is not certified or endorsed by any authority. The school presets are simplified and have not been reviewed by a scholar. Ask a scholar you trust about your own case. Mizan records payments you made elsewhere and never moves money.

## Features

- **Explainable amounts.** Each zakat receipt lists the savings counted, the debts deducted, the nisab, the prices used, the rate and the rounding.
- **Hijri zakat dates**, using the Umm al-Qura calendar. You can shift the calendar by a day or two, or confirm the local date for a given year. Paying late does not move the date.
- **Four school presets.** Start from Maliki, Hanafi, Shafi‘i or Hanbali, or customise the nisab, debts, income timing and spending order. Each change is previewed before it is saved.
- **Several currencies and metals**, with searchable currency and time-zone pickers. Enter dated prices by hand or from a CSV file, or fetch a European Central Bank reference rate on request.
- **Cards and loans.** A card bill reserves money until the bank is debited, so spending is counted once. A loan is one amount that entries raise or lower.
- **CSV import** in UTF-8 or Shift-JIS, with decimal commas, a preview, duplicate detection and removal of a whole import. Example files are in [`assets/`](assets/) and can be saved from the import page.
- **A demo** with its own fictional journal. It never touches your data.
- **Reminders** before each zakat date, on card payment days and for a monthly check-in. They are scheduled on the phone.
- **Private by design.** No account, server, ads, analytics or cloud sync. The journal is encrypted on the device. An optional app lock asks for Face ID, fingerprint or the passcode.
- **Encrypted backup** to a single password-protected file, and plain PDF or CSV exports of the summary.
- **English, Arabic, French and Japanese**, with right-to-left layout for Arabic.

## Limits

- **An estimate, not a ruling.** The presets reduce each school to a few settings. Spending order, price selection and rounding are conventions of this app. See [the rules](docs/RULES.md).
- **Gold and silver prices are typed by hand** or imported from a CSV file. There is no metal price feed.
- **Exchange rates** can be fetched only for the currencies in the ECB reference feed: EUR, USD, JPY, CZK, DKK, GBP, HUF, PLN, RON, SEK, CHF, ISK, NOK, TRY, AUD, BRL, CAD, CNY, HKD, IDR, ILS, INR, KRW, MXN, MYR, NZD, PHP, SGD, THB and ZAR. Any other rate is typed in. The ECB publishes on working days only.
- **Calendar.** Dates cover 1359 to 1498 AH (1940 to 2075). Dates after 1450 AH, from about mid-2029, are projections. They can differ by a day from other Umm al-Qura tables and from official announcements. Adjust the calendar or confirm your local date when that happens.
- **PDF export shows Latin letters only.** It is offered in English and French. Arabic and Japanese get the CSV export. Neither export is encrypted.
- **No cloud sync.** The journal and its key stay on the phone. Save an encrypted backup before you change or reset the phone. A lost backup password cannot be recovered.
- **Not everything is tested on real phones.** See [verification and known limitations](docs/VERIFICATION.md).

## Getting started

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.44 or later on the stable channel, plus Xcode for iOS or the Android SDK and JDK 21 for Android.

```sh
git clone https://github.com/ghassenbrg/mizan.git
cd mizan
flutter pub get
flutter run
```

If several devices are connected, list them with `flutter devices` and add `-d DEVICE_ID`. The iOS debug configuration targets simulators on Apple Silicon. Android release builds are signed with debug keys unless `android/key.properties` exists. iOS needs your own Apple team. See [releasing](docs/RELEASE.md).

## Using Mizan

1. **Look around.** Choose **Explore the demo**. It has its own journal and never touches your data.
2. **Set up.** Check the language, main currency and time zone. **Use recommended settings** skips to adding wealth with the Maliki defaults.
3. **Add wealth.** Enter each balance with the date you held it, then a gold price per pure gram.
4. **Add card bills.** Record the statement, then add a **Bill payment** when the bank is actually debited.
5. **Check in monthly.** Confirm balances and resolve anything marked **Needs review**. Mizan asks about gaps instead of guessing.
6. **Record payments.** Open a zakat receipt and enter what you paid. Partial payments are supported. A receipt is fixed once a payment counts towards it.
7. **Back up.** Use **Settings → Encrypted backup** before changing phones. To move to a new phone, install Mizan there and choose **Restore backup** on the first setup screen. A lost password cannot be recovered. See [privacy and recovery](docs/PRIVACY.md).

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
| [`lib/domain/`](lib/domain/) | Exact arithmetic, Hijri calendar, rules and the deterministic calculation engine |
| [`lib/data/`](lib/data/) | Encrypted SQLite storage, backups and CSV import |
| [`lib/services/`](lib/services/) | Exchange rates, app lock, reminders and exports |
| [`lib/ui/`](lib/ui/) | Screens |
| [`lib/l10n/`](lib/l10n/) | Translations, Hijri month names and the wording of engine messages |
| [`lib/controller.dart`](lib/controller.dart) | Loads and saves the journal, fixes paid receipts, renews reminders. Also holds the demo |
| [`test/`](test/), [`integration_test/`](integration_test/) | Calculation, import, backup, translation and screen tests, and the device journey |
| [`assets/`](assets/) | Example CSV files for import |

Keep `image` 4.5.4 and `flutter_local_notifications` 22.3.3 pinned unless you retest backups, the screenshot tool and the Android build.

### Documentation

- [Calculation rules and assumptions](docs/RULES.md)
- [Privacy, storage and recovery](docs/PRIVACY.md)
- [Verification and known limitations](docs/VERIFICATION.md)
- [Releasing](docs/RELEASE.md)
- [Design note](docs/design.md) and [original product brief](docs/Mizan-App-Brief.md)

## Contributing

Issues and pull requests are welcome, especially corrections to the rules or translations with a source. Add a test for any calculation change, and use only fictional data in issues, tests and screenshots.

## License

[MIT](LICENSE)
