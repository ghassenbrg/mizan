import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:xml/xml.dart';
import '../domain/engine.dart';
import '../domain/models.dart';
import '../domain/values.dart';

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
      zone: 'Europe/Frankfurt',
    );
  }
  throw const FormatException('No ECB reference for this pair and date');
}

Future<Quote> ecb(String unit, String date, Rules r) async {
  // The full history is several megabytes. Recent dates use the short feed.
  final recent = !before(date, shift(today(r), -80));
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.getUrl(
      Uri.https(
        'www.ecb.europa.eu',
        '/stats/eurofxref/eurofxref-hist${recent ? "-90d" : ""}.xml',
      ),
    );
    final response = await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw const FormatException('ECB unavailable');
    }
    final xml = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 60));
    return await compute(ecbQuote, (xml, unit, r.base, date));
  } on IOException {
    throw const FormatException('ECB unavailable. Check your connection');
  } on TimeoutException {
    throw const FormatException('ECB unavailable. Check your connection');
  } finally {
    client.close(force: true);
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
      final card = p.account(e.account);
      if ((result.bills[billKey(e)] ?? zero) > zero) {
        dates.add(dueDate(e.date, card));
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
        body: 'Review your zakat',
        scheduledDate: at,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('review', 'Reviews'),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}
