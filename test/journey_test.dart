import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/main.dart';
import 'package:mizan/controller.dart';
import 'package:mizan/data/store.dart';
import 'package:mizan/data/import.dart';
import 'package:mizan/domain/values.dart';
import 'package:mizan/domain/models.dart';
import 'package:mizan/domain/engine.dart';
import 'package:mizan/services/export.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'replay_test.dart' show fixture, start;

class Memory implements Repository {
  final records = <String, (Profile, int)>{};
  @override
  Future<void> save(String id, Profile p, int rev) async {
    records[id] = (p.copy(), rev + 1);
  }

  @override
  Future<(Profile, int)?> load(String id) async => records[id];
  @override
  Future<void> delete(String id) async {
    records.remove(id);
  }
}

void main() {
  tz.initializeTimeZones();
  test('T09 duplicate bank and cards, before and after', () {
    var p = Profile();
    for (int i = 0; i < 2; i++) {
      for (final name in ['bank', 'cards']) {
        p = importCsv(p, File('assets/$name.csv').readAsBytesSync(), '$i$name');
      }
    }
    expect(p.events.length, 9);
    for (final d in ['2026-12-27', '2026-12-28']) {
      expect(evaluate(p, d).now.net, q('1000000'));
    }
  });
  test('Japanese CSV and stable occurrences', () {
    final csv = utf8.encode(
      '取引日,入出金(円),残高(円),摘要\n2026年11月01日,"1,000",1000,給与\n01/11/2026,250,,賞与\n01/11/2026,250,,賞与',
    );
    final p = importCsv(importCsv(Profile(), csv, '1'), csv, '2');
    expect(p.active.length, 3);
    expect(p.active.last.type, 'Bonus');
    expect(evaluate(p, '2026-12-01').now.net, q('1500'));
  });
  test(
    'T17 offline install, two receipts, duplicate retry, restart and renewal',
    () async {
      final db = Memory();
      final c = Controller(db, Profile(), frozen: '2027-05-01');
      await c.open();
      expect(c.p.ready, isFalse);
      await c.save(fixture('12000')..ready = true, 'Setup');
      final a = c.result.assessments.single;
      Entry pay(String n) => Entry(
        id: n,
        date: c.date,
        type: 'Zakat payment',
        unit: 'EUR',
        amount: minor(n, 'EUR'),
        credit: n,
        link: a.id,
      );
      await c.payment(pay('120'), 1);
      expect(c.result.balance(a), q('180'));
      await c.payment(pay('180'), 2);
      await c.payment(pay('180'), 2);
      expect(c.result.balance(a), zero);
      expect(c.p.events.length, 3);
      final reopened = Controller(db, Profile(), frozen: '2028-04-30');
      await reopened.open();
      expect(reopened.result.assessments.length, 2);
      expect(reopened.result.outstanding('EUR'), q('300'));
    },
  );
  test('T24 encrypted backup, corruption and bad password', () async {
    final p = demo('2026-12-26');
    const password = 'fictional restore passphrase';
    // Fewer rounds keep the test quick. The count travels in the file.
    final data = await backup(p, password, rounds: 2000);
    expect(utf8.decode(data.sublist(0, 6)), 'MIZAN2');
    final valid = await restore(data, password, '2026-12-26');
    expect(jsonEncode(valid), jsonEncode(p));
    await expectLater(
      restore(data, 'wrong', '2026-12-26'),
      throwsFormatException,
    );
    data[data.length ~/ 2] ^= 1;
    await expectLater(
      restore(data, password, '2026-12-26'),
      throwsFormatException,
    );
    // A password in another script protects the file as it is typed.
    final arabic = await backup(p, 'كلمة سرية طويلة', rounds: 2000);
    await expectLater(
      restore(arabic, 'كلمة سرية طويله', '2026-12-26'),
      throwsFormatException,
    );
    expect(
      jsonEncode(await restore(arabic, 'كلمة سرية طويلة', '2026-12-26')),
      jsonEncode(p),
    );
    // Backups made by earlier versions still open.
    expect(
      jsonEncode(
        await restore(legacyBackup(p, password), password, '2026-12-26'),
      ),
      jsonEncode(p),
    );
    expect(p.events.length, 5);
  });
  test('exports and purity', () async {
    final p = fixture()
      ..accounts.add(
        const Account(
          id: 'g',
          name: 'Metal',
          kind: 'Gold',
          unit: 'Gold',
          purity: '750',
        ),
      );
    p.events.add(
      Entry(
        id: 'buy',
        date: start,
        type: 'Metal purchase',
        account: 'g',
        unit: 'Gold',
        amount: minor('20', 'Gold'),
      ),
    );
    final result = evaluate(p, start);
    expect(result.now.assets, q('11500'));
    expect(safe('=A1'), "'=A1");
    expect(safe('-4'), '-4');
    expect(
      (await exportBytes(summaryRows(p, result, true), true)).length,
      greaterThan(100),
    );
  });
  test('Locked assessment moved by a calendar correction stays unique', () {
    final p = fixture();
    final original = evaluate(p, '2027-05-01').assessments.single;
    // A payment is what fixes a receipt in place.
    p.locked.add(original);
    p.events.add(
      Entry(
        id: 'part',
        date: original.date,
        type: 'Zakat payment',
        unit: 'EUR',
        amount: minor('100', 'EUR'),
        link: original.id,
        credit: '100',
        source: 'External',
      ),
    );
    p.versions = [
      p.rules.edit({'anchor': shift(original.date, 1)}),
    ];
    final after = evaluate(p, '2027-05-01');
    expect(after.assessments.single.id, original.id);
    expect(after.corrections, isNotEmpty);
  });
  test('A known prior anniversary remains the annual anchor', () {
    final p = fixture();
    const anniversary = '2026-03-01';
    p.versions = [
      p.rules.edit({'anchor': anniversary}),
    ];
    final r = evaluate(p, '2026-12-26');
    expect(
      r.next,
      const LunarCalendar().anniversary(anniversary, 1, p.rules).date,
    );
    expect(r.gaps, isNotEmpty);
  });
  test('Japan defaults and dated prices', () {
    expect(currencyFor('JP'), 'JPY');
    final p = fixture();
    p.prices[0] = p.prices[0].edit({'date': '2027-02-01'});
    expect(evaluate(p, start).now.threshold, isNull);
  });
  for (final lang in ['en', 'fr', 'ja', 'ar']) {
    testWidgets('T23 $lang setup and demo navigation', (tester) async {
      tester.view.physicalSize = const Size(360, 790);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final platform = tester.binding.platformDispatcher;
      if (lang == 'ar') {
        platform.platformBrightnessTestValue = Brightness.dark;
        platform.textScaleFactorTestValue = 1.55;
      }
      addTearDown(platform.clearAllTestValues);
      final c = Controller(
        Memory(),
        Profile()..lang = lang,
        frozen: '2026-12-26',
      );
      await tester.pumpWidget(Mizan(c));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final demoProfile = demo(c.date)
        ..lang = lang
        ..masked = true;
      await c.save(demoProfile, 'test');
      await tester.pumpAndSettle();
      expect(find.text('••••'), findsWidgets);
      expect(tester.takeException(), isNull);
      for (final i in [1, 2, 3, 0]) {
        c.select(i);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      if (lang == 'ar') {
        Future<void> tapText(String text) async {
          final button = find.widgetWithText(FilledButton, text);
          final target = button.evaluate().isEmpty
              ? find.text(text).last
              : button.last;
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tapText('تسجيل دفعة');
        await tester.enterText(find.byKey(const ValueKey('payment-')), '٥٠٠');
        await tester.pumpAndSettle();
        await tapText('تسجيل دفعة');
        expect(c.result.outstanding('JPY'), q('20750'));
        await tapText('سجل المدفوعات');
        expect(find.text('سجل المدفوعات'), findsWidgets);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
