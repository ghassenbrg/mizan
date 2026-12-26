import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:xml/xml.dart';
import '../domain/engine.dart';
import '../domain/models.dart';
import '../domain/values.dart';
import '../l10n/labels.dart';

abstract interface class BullionProvider {
  Future<Quote> fetch(String metal, String date, Rules r);
}

/// Finds the latest reference published on or before [date].
Quote ecbQuote((String, String, String, String) args) {
  final (xml, unit, base, date) = args;
  for (final day in XmlDocument.parse(xml).findAllElements('Cube')) {
    final published = day.getAttribute('time');
    if (published == null || before(date, published)) continue;
    final rates = {
      'EUR': '1',
      for (final x in day.childElements)
        x.getAttribute('currency')!: x.getAttribute('rate')!,
    };
    if (!rates.containsKey(unit) || !rates.containsKey(base)) break;
    return Quote(
      id: 'ECB-$unit-$base-$published',
      date: published,
      asset: unit,
      base: base,
      value: rates[base]!,
      divisor: rates[unit]!,
      manual: false,
      source: 'ECB · EUR reference',
      zone: 'Europe/Berlin',
    );
  }
  throw const FormatException(
    'The ECB has no rate for this currency pair and date. Enter the rate yourself.',
  );
}

/// Currencies in the ECB euro reference feed. Others need a manual rate.
const ecbCurrencies = {
  'EUR', 'USD', 'JPY', 'CZK', 'DKK', 'GBP', 'HUF', 'PLN', 'RON', 'SEK', //
  'CHF', 'ISK', 'NOK', 'TRY', 'AUD', 'BRL', 'CAD', 'CNY', 'HKD', 'IDR',
  'ILS', 'INR', 'KRW', 'MXN', 'MYR', 'NZD', 'PHP', 'SGD', 'THB', 'ZAR',
};

Future<String> _feed(HttpClient client, bool recent) async {
  final request = await client.getUrl(
    Uri.https(
      'www.ecb.europa.eu',
      '/stats/eurofxref/eurofxref-hist${recent ? "-90d" : ""}.xml',
    ),
  );
  final response = await request.close().timeout(const Duration(seconds: 20));
  if (response.statusCode != 200) {
    throw const FormatException('The ECB service is unavailable. Try later.');
  }
  return utf8.decoder
      .bind(response)
      .join()
      .timeout(const Duration(seconds: 60));
}

Future<Quote> ecb(String unit, String date, Rules r) async {
  // The full history is several megabytes. Recent dates use the short feed.
  final recent = !before(date, shift(today(r), -80));
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final args = (await _feed(client, recent), unit, r.base, date);
    try {
      return await compute(ecbQuote, args);
    } on FormatException {
      if (!recent) rethrow;
      // The short feed can start after the requested day.
      return await compute(ecbQuote, (
        await _feed(client, false),
        unit,
        r.base,
        date,
      ));
    }
  } on IOException {
    throw const FormatException(
      'Could not reach the ECB. Check your connection.',
    );
  } on TimeoutException {
    throw const FormatException(
      'Could not reach the ECB. Check your connection.',
    );
  } finally {
    client.close(force: true);
  }
}

/// Asks for Face ID, fingerprint or the passcode. Returns false when the
/// person cancels, and throws [FormatException] when the phone has no
/// screen lock at all.
Future<bool> verify(String lang, String reason) async {
  try {
    return await LocalAuthentication().authenticate(
      localizedReason: localize(lang, reason),
      authMessages: [
        AndroidAuthMessages(
          signInTitle: 'Mizan',
          signInHint: '',
          cancelButton: localize(lang, 'Cancel'),
        ),
      ],
    );
  } on LocalAuthException catch (e) {
    if (e.code == LocalAuthExceptionCode.noCredentialsSet) {
      throw const FormatException('Set a passcode on this phone first');
    }
    if (e.code == LocalAuthExceptionCode.userCanceled ||
        e.code == LocalAuthExceptionCode.systemCanceled ||
        e.code == LocalAuthExceptionCode.timeout) {
      return false;
    }
    rethrow;
  }
}

class Alerts {
  final plugin = FlutterLocalNotificationsPlugin();
  Future<void> init() async {
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  Future<bool> permission() async {
    await init();
    return await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        await plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true) ??
        false;
  }

  Future<void> sync(Profile p, Report result) async {
    await init();
    await plugin.cancelAll();
    if (!p.notifications) return;
    final zone = tz.getLocation(p.rules.zone),
        now = tz.TZDateTime.now(tz.getLocation(p.rules.zone));
    final dates = <String>{};
    for (final d in result.reviews.keys) {
      for (final lead in p.leads) {
        dates.add(shift(d, -lead));
      }
    }
    for (final e in p.active.where((e) => e.type == 'Card bill')) {
      final card = p.accounts.where((a) => a.id == e.account).firstOrNull;
      if (card?.kind == 'Card' && (result.bills[billKey(e)] ?? zero) > zero) {
        dates.add(dueDate(e.date, card!));
      }
    }
    if (p.monthly) {
      for (int i = 1; i <= 12; i++) {
        dates.add(iso(DateTime.utc(now.year, now.month + i, 1)));
      }
    }
    var id = 0;
    for (final date in dates.toList()..sort()) {
      final d = civil(date),
          at = tz.TZDateTime(zone, d.year, d.month, d.day, p.hour);
      if (!at.isAfter(now) || id >= 60) continue;
      await plugin.zonedSchedule(
        id: ++id,
        title: 'Mizan',
        body: localize(p.lang, 'Time to review your zakat'),
        scheduledDate: at,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'review',
            localize(p.lang, 'Zakat reminders'),
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
