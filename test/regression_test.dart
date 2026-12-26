import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/controller.dart';
import 'package:mizan/data/import.dart';
import 'package:mizan/data/store.dart';
import 'package:mizan/domain/engine.dart';
import 'package:mizan/domain/models.dart';
import 'package:mizan/domain/values.dart';
import 'package:mizan/main.dart';
import 'package:mizan/services/export.dart';
import 'package:mizan/services/mobile.dart';
import 'package:timezone/data/latest_all.dart' as zones;
import 'package:timezone/timezone.dart' as tz;
import 'journey_test.dart' show Memory;
import 'replay_test.dart' show fixture, mid, row, run, start, y1, y2;

void main() {
  zones.initializeTimeZones();

  test('IDs created in the same tick stay unique and ordered', () {
    final ids = List.generate(20000, (_) => uid());
    expect(ids.toSet().length, ids.length);
    expect(ids, [...ids]..sort());
  });

  test('A backup restores after an import is undone and repeated', () async {
    final bytes = File('assets/bank.csv').readAsBytesSync();
    var p = importCsv(Profile(), bytes, 'one');
    p.events.add(
      const Entry(id: 'undo', date: '2026-12-28', type: 'Undo', link: 'one'),
    );
    expect(p.active, isEmpty);
    p = importCsv(p, bytes, 'two');
    expect(p.active.length, 5);
    const password = 'fictional restore passphrase';
    final copy = await restore(
      await backup(p, password, rounds: 2000),
      password,
      '2026-12-28',
    );
    expect(jsonEncode(copy), jsonEncode(p));
    p.events.add(p.events.last);
    await expectLater(
      restore(await backup(p, password, rounds: 2000), password, '2026-12-28'),
      throwsFormatException,
    );
  });

  test('An old shortfall does not block an unrelated payment', () async {
    final p = fixture('12000')..ready = true;
    p.accounts.add(const Account(id: 'c', name: 'Old', unit: 'EUR'));
    p.events.add(row(mid, 'Expense', '5', id: 'c'));
    final c = Controller(Memory(), Profile(), frozen: '2027-05-01');
    await c.open();
    await c.save(p, 'Setup');
    Entry pay(String account) => Entry(
      id: 'pay-$account',
      date: c.date,
      type: 'Zakat payment',
      account: account,
      unit: 'EUR',
      amount: '1000',
    );
    await c.payment(pay('a'), c.revision);
    expect(c.p.events.last.id, 'pay-a');
    await expectLater(c.payment(pay('c'), c.revision), throwsFormatException);
  });

  test('A linked same-day bank debit follows the assessment', () {
    final p = fixture();
    final debit = row(y1, 'Expense', '250');
    p.events.addAll([
      debit,
      Entry(
        id: 'pay',
        date: y1,
        type: 'Zakat payment',
        account: 'a',
        unit: 'EUR',
        amount: '25000',
        source: 'Linked',
        tags: debit.id,
        link: 'period-$y1',
        credit: '250',
      ),
    ]);
    expect(run(p).assessments.single.amount, '250');
    expect(run(p).now.net, q('9750'));
    expect(run(p, y2).outstanding('EUR'), q('243.75'));
  });

  test('An observed liability balance replaces the principal', () {
    final p = fixture();
    p.accounts.add(
      const Account(id: 'loan', name: 'Loan', kind: 'Liability', unit: 'EUR'),
    );
    p.events.add(row(start, 'Card bill', '1000', id: 'loan'));
    for (final (i, amount) in ['900', '900', '1200', '0'].indexed) {
      final day = shift(mid, i);
      final change = observed(
        p.accounts.last,
        run(p, day),
        minor(amount, 'EUR'),
        Entry(id: 'check$i', date: day, type: '', account: 'loan', unit: 'EUR'),
      );
      expect(change == null, i == 1);
      if (change != null) p.events.add(change);
      expect(run(p, day).now.balances['loan'], q(amount));
      expect(run(p, day).now.balances['a'], q('10000'));
    }
  });

  test('Typed amounts never change magnitude', () {
    expect(typed('1,234.50', 'en'), '1234.50');
    expect(typed('1,00,000', 'en'), '100000');
    expect(typed('-2,500', 'ja'), '-2500');
    expect(() => q(typed('12,50', 'en')), throwsFormatException);
    expect(typed('12,50', 'fr'), '12.50');
    expect(typed('1 234,50', 'fr'), '1234.50');
    expect(typed('1\u202f234,50', 'fr'), '1234.50');
    expect(typed('١٬٢٣٤٫٥', 'ar'), '1234.5');
    expect(typed('۵۰۰', 'ar'), '500');
    expect(typed('５００', 'ja'), '500');
  });

  test('Every suggested region has a valid zone and currency', () {
    for (final code in places.keys) {
      expect(tz.timeZoneDatabase.locations, contains(zoneFor(code)));
      expect(currencyFor(code), matches(RegExp(r'^[A-Z]{3}$')));
    }
    expect(currencyFor('BE'), 'EUR');
    expect(currencyFor('KW'), 'KWD');
    expect(currencyFor('ZZ'), 'USD');
    expect(minor('12', 'ISK'), '12');
  });

  test('ECB reference uses the latest earlier publication', () {
    const xml = '''
<gesmes:Envelope xmlns:gesmes="g" xmlns="e"><Cube>
<Cube time="2026-12-24"><Cube currency="JPY" rate="165"/><Cube currency="USD" rate="1.1"/></Cube>
<Cube time="2026-12-23"><Cube currency="JPY" rate="160"/><Cube currency="USD" rate="1.2"/></Cube>
</Cube></gesmes:Envelope>''';
    final x = ecbQuote((xml, 'USD', 'JPY', '2026-12-26'));
    expect((x.date, x.value, x.divisor), ('2026-12-24', '165', '1.1'));
    expect(ecbQuote((xml, 'EUR', 'JPY', '2026-12-23')).value, '160');
    for (final (unit, day) in [('TND', '2026-12-26'), ('USD', '2026-12-01')]) {
      expect(() => ecbQuote((xml, unit, 'JPY', day)), throwsFormatException);
    }
  });

  test('Imports normalise asset names and reject unusable files', () {
    final p = importCsv(
      Profile(),
      utf8.encode('date,asset,base,value\n2026-10-31,gold,jpy,20000'),
      'x',
    );
    expect((p.prices.single.asset, p.prices.single.base), ('Gold', 'JPY'));
    for (final (text, mode) in [
      ('', 'Automatic'),
      ('a,b\nx,2026-10-31', 'Savings'),
      ('date,currency,amount\n2026-10-31,YENS,5', 'Automatic'),
    ]) {
      expect(
        () => importCsv(Profile(), utf8.encode(text), 'x', mode: mode),
        throwsFormatException,
      );
    }
  });

  test('Exports keep accents and spreadsheet encoding', () async {
    expect(latin('Shafi‘i · Épargne → 日'), "Shafi'i · Épargne -> ?");
    final csv = await exportBytes([
      ['الذهب', '=1+1', '-4'],
    ], false);
    expect(csv.take(3), [0xef, 0xbb, 0xbf]);
    expect(utf8.decode(csv), "الذهب,'=1+1,-4");
  });

  Future<Controller> pump(WidgetTester tester, Profile p) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final c = Controller(Memory(), p, frozen: '2026-12-26');
    await tester.pumpWidget(Mizan(c));
    await tester.pumpAndSettle();
    return c;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('Choosing a language applies immediately during setup', (
    tester,
  ) async {
    await pump(tester, Profile());
    await tapText(tester, 'English');
    await tapText(tester, 'Français');
    expect(find.text('Continuer'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Errors inside a sheet are visible', (tester) async {
    await pump(tester, demo('2026-12-26'));
    await tapText(tester, 'Add entry');
    await tapText(tester, 'Add a price');
    await tapText(tester, 'Save');
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Enter a number, such as 1250.50'), findsOneWidget);
    await tapText(tester, 'OK');
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Restoring a preset resets the visible rate', (tester) async {
    final p = demo('2026-12-26');
    p.versions = [
      p.rules.edit({'rate': '0.05', 'custom': true}),
    ];
    final c = await pump(tester, p);
    c.select(3);
    await tester.pumpAndSettle();
    await tapText(tester, 'Calculation rules');
    expect(find.widgetWithText(TextFormField, '5'), findsOneWidget);
    await tapText(tester, 'Reset to this school’s rules');
    expect(find.widgetWithText(TextFormField, '2.5'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
