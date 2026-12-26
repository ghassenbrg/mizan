import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as zones;
import 'controller.dart';
import 'data/store.dart';
import 'services/mobile.dart';
import 'domain/models.dart';
import 'l10n/labels.dart';
import 'l10n/strings.dart';
import 'ui/shell.dart';

/// Suggested calculation zone and reporting currency for a new profile.
const places = {
  'JP': ('Asia/Tokyo', 'JPY'),
  'US': ('America/New_York', 'USD'),
  'CA': ('America/Toronto', 'CAD'),
  'GB': ('Europe/London', 'GBP'),
  'FR': ('Europe/Paris', 'EUR'),
  'DE': ('Europe/Berlin', 'EUR'),
  'BE': ('Europe/Brussels', 'EUR'),
  'NL': ('Europe/Amsterdam', 'EUR'),
  'LU': ('Europe/Luxembourg', 'EUR'),
  'ES': ('Europe/Madrid', 'EUR'),
  'PT': ('Europe/Lisbon', 'EUR'),
  'IT': ('Europe/Rome', 'EUR'),
  'AT': ('Europe/Vienna', 'EUR'),
  'IE': ('Europe/Dublin', 'EUR'),
  'FI': ('Europe/Helsinki', 'EUR'),
  'GR': ('Europe/Athens', 'EUR'),
  'BG': ('Europe/Sofia', 'EUR'),
  'HR': ('Europe/Zagreb', 'EUR'),
  'CY': ('Asia/Nicosia', 'EUR'),
  'EE': ('Europe/Tallinn', 'EUR'),
  'LV': ('Europe/Riga', 'EUR'),
  'LT': ('Europe/Vilnius', 'EUR'),
  'MT': ('Europe/Malta', 'EUR'),
  'SK': ('Europe/Bratislava', 'EUR'),
  'SI': ('Europe/Ljubljana', 'EUR'),
  'CH': ('Europe/Zurich', 'CHF'),
  'SE': ('Europe/Stockholm', 'SEK'),
  'NO': ('Europe/Oslo', 'NOK'),
  'DK': ('Europe/Copenhagen', 'DKK'),
  'IS': ('Atlantic/Reykjavik', 'ISK'),
  'PL': ('Europe/Warsaw', 'PLN'),
  'BA': ('Europe/Sarajevo', 'BAM'),
  'TR': ('Europe/Istanbul', 'TRY'),
  'TN': ('Africa/Tunis', 'TND'),
  'MA': ('Africa/Casablanca', 'MAD'),
  'DZ': ('Africa/Algiers', 'DZD'),
  'LY': ('Africa/Tripoli', 'LYD'),
  'EG': ('Africa/Cairo', 'EGP'),
  'SD': ('Africa/Khartoum', 'SDG'),
  'SN': ('Africa/Dakar', 'XOF'),
  'NG': ('Africa/Lagos', 'NGN'),
  'KE': ('Africa/Nairobi', 'KES'),
  'ZA': ('Africa/Johannesburg', 'ZAR'),
  'SA': ('Asia/Riyadh', 'SAR'),
  'AE': ('Asia/Dubai', 'AED'),
  'QA': ('Asia/Qatar', 'QAR'),
  'KW': ('Asia/Kuwait', 'KWD'),
  'BH': ('Asia/Bahrain', 'BHD'),
  'OM': ('Asia/Muscat', 'OMR'),
  'JO': ('Asia/Amman', 'JOD'),
  'LB': ('Asia/Beirut', 'LBP'),
  'IQ': ('Asia/Baghdad', 'IQD'),
  'PK': ('Asia/Karachi', 'PKR'),
  'IN': ('Asia/Kolkata', 'INR'),
  'BD': ('Asia/Dhaka', 'BDT'),
  'LK': ('Asia/Colombo', 'LKR'),
  'MY': ('Asia/Kuala_Lumpur', 'MYR'),
  'SG': ('Asia/Singapore', 'SGD'),
  'BN': ('Asia/Brunei', 'BND'),
  'ID': ('Asia/Jakarta', 'IDR'),
  'KR': ('Asia/Seoul', 'KRW'),
  'AU': ('Australia/Sydney', 'AUD'),
  'NZ': ('Pacific/Auckland', 'NZD'),
};
String? zoneFor(String code) => places[code]?.$1;
String currencyFor(String code) => places[code]?.$2 ?? 'USD';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The full database also accepts regional aliases such as Asia/Kuwait.
  zones.initializeTimeZones();
  await launch();
}

/// The phone's own zone, which can differ from its region setting.
Future<String?> deviceZone() async {
  try {
    final id = (await FlutterTimezone.getLocalTimezone()).identifier;
    return tz.timeZoneDatabase.locations.containsKey(id) ? id : null;
  } catch (_) {
    return null;
  }
}

Future<void> launch() async {
  final device = WidgetsBinding.instance.platformDispatcher.locale;
  final lang = ['ja', 'ar', 'fr'].contains(device.languageCode)
      ? device.languageCode
      : 'en';
  try {
    final region = device.countryCode ?? '';
    final zone = await deviceZone();
    // A language set without a region says nothing about the currency, so
    // fall back to the country whose time zone the phone is in.
    final country = places.containsKey(region)
        ? region
        : places.entries.where((e) => e.value.$1 == zone).firstOrNull?.key ??
              (RegExp(r'^[A-Z]{2}$').hasMatch(region) ? region : 'US');
    final p = Profile()
      ..lang = lang
      ..versions = [
        Rules(
          country: country,
          base: currencyFor(country),
          zone: zone ?? zoneFor(country) ?? 'UTC',
        ),
      ];
    final c = Controller(await Journal.open(), p, alerts: Alerts());
    await c.open();
    runApp(Mizan(c));
  } catch (e) {
    runApp(Recovery(lang, lost: e is Unreadable));
  }
}

/// Shown when the saved journal cannot be opened.
class Recovery extends StatelessWidget {
  final String lang;
  final bool lost;
  const Recovery(this.lang, {super.key, required this.lost});
  String tr(String key) => localize(lang, key);
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: palette(false),
    darkTheme: palette(true),
    home: Builder(
      builder: (context) => Directionality(
        textDirection: lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: Rosette(size: 56)),
                    const SizedBox(height: 24),
                    Text(
                      tr(
                        lost
                            ? 'The journal saved on this phone cannot be opened, because its key is not on this device. This happens after moving to a new phone.'
                            : 'Mizan could not open your journal. Unlock your phone and try again.',
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    if (lost)
                      Text(
                        tr(
                          'Start again here, then restore your encrypted backup from the first screen.',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    const SizedBox(height: 24),
                    // Always offered: a locked phone can look like a lost key.
                    FilledButton(
                      onPressed: launch,
                      child: Text(tr('Try again')),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                      ),
                      onPressed: () async {
                        final sure = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text(tr('Erase and start again?')),
                            content: Text(
                              tr(
                                'The unreadable journal on this phone is erased. This cannot be undone.',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text(tr('Cancel')),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text(tr('Erase')),
                              ),
                            ],
                          ),
                        );
                        if (sure != true) return;
                        try {
                          await Journal.reset();
                        } catch (_) {
                          // Launching again reports what is still wrong.
                        }
                        await launch();
                      },
                      child: Text(tr('Erase and start again')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

ThemeData palette(bool dark) {
  final canvas = dark ? const Color(0xff081d17) : const Color(0xfff8f8f4);
  final color =
      ColorScheme.fromSeed(
        seedColor: green,
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? const Color(0xff8be2bb) : green,
        surface: dark ? const Color(0xff132c24) : Colors.white,
        onSurface: dark ? const Color(0xffedf9f1) : ink,
      );
  final t = ThemeData(useMaterial3: true, colorScheme: color);
  return t.copyWith(
    scaffoldBackgroundColor: canvas,
    textTheme: t.textTheme.apply(
      bodyColor: color.onSurface,
      displayColor: color.onSurface,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: canvas,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: t.textTheme.titleLarge!.copyWith(
        color: color.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
    ),
    // Sheets, dialogs and menus use the same surfaces as the pages.
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: canvas,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: color.surface,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: color.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: t.textTheme.labelLarge!.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    dividerColor: color.outlineVariant.withValues(alpha: .5),
  );
}

class Mizan extends StatefulWidget {
  final Controller c;
  const Mizan(this.c, {super.key});
  @override
  State<Mizan> createState() => _MizanState();
}

class _MizanState extends State<Mizan> with WidgetsBindingObserver {
  Controller get c => widget.c;
  bool hidden = false, authenticating = false, failed = false;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => c.refresh());
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && c.p.lock && !authenticating) {
      c.locked = true;
    }
    setState(() => hidden = state != AppLifecycleState.resumed);
    if (!hidden) c.refresh();
  }

  Future<void> unlock() async {
    if (authenticating) return;
    authenticating = true;
    var ok = false;
    try {
      ok = await verify(c.p.lang, 'Unlock Mizan');
    } on FormatException {
      // The phone no longer has a passcode, so there is nothing to check
      // against. Removing a passcode already needs the passcode.
      ok = true;
      try {
        await c.save(c.p.copy()..lock = false, 'Device lock');
      } catch (_) {
        // The journal still opens. The lock can be turned off in Settings.
      }
    } catch (_) {
      // Reported below. The journal stays covered.
    } finally {
      authenticating = false;
    }
    if (mounted) {
      setState(() {
        failed = !ok;
        if (ok) c.locked = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (_, child) => MaterialApp(
      title: 'Mizan',
      debugShowCheckedModeBanner: false,
      locale: Locale(c.p.lang),
      supportedLocales: Strings.supportedLocales,
      localizationsDelegates: Strings.localizationsDelegates,
      theme: palette(false),
      darkTheme: palette(true),
      home: Shell(c, key: ValueKey(c.id)),
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          Offstage(offstage: hidden || c.locked, child: child),
          if (hidden || c.locked)
            Material(
              color: green,
              child: Center(
                child: !hidden
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FilledButton.tonal(
                            onPressed: unlock,
                            child: Text(localize(c.p.lang, 'Unlock Mizan')),
                          ),
                          if (failed)
                            Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                localize(
                                  c.p.lang,
                                  'That did not work. Try again.',
                                ),
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                        ],
                      )
                    : const Rosette(size: 64, color: Colors.white),
              ),
            ),
        ],
      ),
    ),
  );
}
