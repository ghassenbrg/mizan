import 'dart:async';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:timezone/data/latest_all.dart' as zones;
import 'controller.dart';
import 'data/store.dart';
import 'services/mobile.dart';
import 'domain/models.dart';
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

Future<void> launch() async {
  try {
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    final region = device.countryCode ?? '';
    final country = RegExp(r'^[A-Z]{2}$').hasMatch(region) ? region : 'US';
    final p = Profile()
      ..lang = ['ja', 'ar', 'fr'].contains(device.languageCode)
          ? device.languageCode
          : 'en'
      ..versions = [
        Rules(
          country: country,
          base: currencyFor(country),
          zone: zoneFor(country) ?? 'UTC',
        ),
      ];
    final c = Controller(await Journal.open(), p, alerts: Alerts());
    await c.open();
    runApp(Mizan(c));
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Could not open the local journal. Unlock your device and try again.',
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  FilledButton(onPressed: launch, child: Text('Try again')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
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
      ok = await LocalAuthentication().authenticate(
        localizedReason: 'Unlock Mizan',
      );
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

  ThemeData theme(bool dark) {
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
      scaffoldBackgroundColor: dark
          ? const Color(0xff081d17)
          : const Color(0xfff8f8f4),
      textTheme: t.textTheme.apply(
        bodyColor: color.onSurface,
        displayColor: color.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: dark
            ? const Color(0xff081d17)
            : const Color(0xfff8f8f4),
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: t.textTheme.titleLarge!.copyWith(
          color: color.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: t.textTheme.labelLarge!.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      dividerColor: color.outlineVariant.withValues(alpha: .5),
    );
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
      theme: theme(false),
      darkTheme: theme(true),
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
                            child: const Text('Unlock Mizan'),
                          ),
                          if (failed)
                            const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Could not verify you. Check the screen lock in your device settings and try again.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white),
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
