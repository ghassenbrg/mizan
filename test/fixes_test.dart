// Each test pins a fault found in review, with the smallest journal that
// shows it.
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/controller.dart';
import 'package:mizan/data/import.dart';
import 'package:mizan/data/store.dart';
import 'package:mizan/domain/engine.dart';
import 'package:mizan/domain/models.dart';
import 'package:mizan/domain/values.dart';
import 'package:timezone/data/latest.dart' as zones;
import 'replay_test.dart' show fixture, row, run, start, mid, y1, y2;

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

Quote gold(String date, String value, {bool manual = true}) => Quote(
  id: 'g$date$value',
  date: date,
  asset: 'Gold',
  base: 'EUR',
  value: value,
  manual: manual,
);
Profile csv(String text, [Profile? into, String batch = 'x']) =>
    importCsv(into ?? Profile(), utf8.encode(text), batch);

void main() {
  zones.initializeTimeZones();

  test('A receipt is fixed only once a payment counts towards it', () async {
    final c = Controller(Memory(), Profile(), frozen: '2027-05-01');
    await c.save(fixture()..ready = true, 'Setup');
    expect(c.result.outstanding('EUR'), q('250'));
    expect(c.p.locked, isEmpty);
    // A correction to history simply takes effect.
    final corrected = c.p.copy()..events.add(row(mid, 'Expense', '10000'));
    await c.save(corrected, 'Entry');
    expect(c.result.assessments, isEmpty);
    expect(c.result.corrections, isEmpty);
    final restored = c.p.copy()
      ..events.add(
        Entry(id: 'u', date: mid, type: 'Undo', link: corrected.events.last.id),
      );
    await c.save(restored, 'Undo');
    await c.payment(
      Entry(
        id: 'pay',
        date: y1,
        type: 'Zakat payment',
        unit: 'EUR',
        amount: minor('100', 'EUR'),
        link: 'period-$y1',
        credit: '100',
        source: 'External',
      ),
      c.revision,
    );
    expect(c.p.locked.single.id, 'period-$y1');
    expect(c.result.outstanding('EUR'), q('150'));
  });

  test('Keeping the date below the nisab does not block later years', () {
    final p = fixture()
      ..prices.addAll([gold(y1, '200'), gold(y2, '100')])
      ..events.add(Entry(id: 'k', date: y1, type: 'Decision', note: 'Keep'));
    final r = run(p, shift(y2, 1));
    expect(r.gaps, isEmpty);
    expect(r.assessments.single.date, y2);
    expect(r.assessments.single.amount, '250');
    // Without a decision the question stays open, and nothing is assumed.
    p.events.removeLast();
    expect(run(p, shift(y2, 1)).gaps.single, contains('interruption'));
  });

  test('An old price mid-year does not block the zakat date', () {
    final p = fixture()
      ..versions = [const Rules(base: 'EUR', fresh: 4)]
      ..events.add(row(mid, 'Income', '2000'));
    // The price on the zakat date itself must still be current.
    expect(run(p).assessments, isEmpty);
    expect(run(p).gaps.single, contains('stale'));
    p.prices.add(gold(y1, '100'));
    final r = run(p);
    expect(r.gaps, isEmpty);
    expect(r.assessments.single.amount, '250');
  });

  test('In start-and-end mode a short year simply restarts', () {
    final p = fixture()
      ..versions = [
        const Rules(base: 'EUR').preset('Hanafi').edit({'fresh': 5000}),
      ]
      ..prices.add(
        const Quote(
          id: 's',
          date: start,
          asset: 'Silver',
          base: 'EUR',
          value: '10',
        ),
      )
      ..events.add(row(mid, 'Expense', '9000'));
    final r = run(p, shift(y1, 1));
    expect(r.gaps, isEmpty);
    expect(r.assessments, isEmpty);
    expect(r.breaks, isNotEmpty);
  });

  test(
    'A statement and unbilled spending neither hide nor repeat each other',
    () {
      final p = fixture()
        ..events.addAll([
          row('2026-12-15', 'Card bill', '800', id: 'b'),
          row('2026-12-28', 'Unbilled total', '200', id: 'b'),
        ]);
      expect(run(p, '2026-12-31').now.balances['b'], q('1000'));
      final later = fixture()
        ..events.addAll([
          row('2026-12-20', 'Unbilled total', '300', id: 'b'),
          row('2027-01-05', 'Card bill', '800', id: 'b'),
        ]);
      expect(run(later, '2027-01-06').now.balances['b'], q('800'));
    },
  );

  test('A bill can be matched to a debit that is already recorded', () {
    final day = shift(mid, 5);
    final p = fixture()
      ..events.addAll([
        row(mid, 'Card bill', '800', id: 'b'),
        row(day, 'Expense', '800'),
        row(day, 'Settlement', '800', id: 'b'),
      ]);
    final r = run(p, shift(day, 1));
    expect(r.now.balances['a'], q('9200'));
    expect(r.now.balances['b'], zero);
    expect(r.gaps.where((g) => g.contains('Unmatched')), isEmpty);
  });

  test('A loan keeps its opening amount when more is added', () {
    final p = fixture()
      ..accounts.add(
        const Account(id: 'l', name: 'Loan', kind: 'Liability', unit: 'EUR'),
      )
      ..events.addAll([
        row(start, 'Card bill', '5000', id: 'l'),
        row(shift(start, 3), 'Card charge', '200', id: 'l'),
      ]);
    final r = run(p, mid);
    expect(r.now.balances['l'], q('5200'));
    expect(r.gaps.where((g) => g.contains('mismatch')), isEmpty);
  });

  test(
    'With a known date ahead, held savings join it and new income does not',
    () {
      const known = '2027-02-20';
      final p = fixture()
        ..versions = [const Rules(base: 'EUR', fresh: 5000, anchor: known)]
        ..accounts.add(const Account(id: 'c', name: 'Second', unit: 'EUR'))
        ..events.addAll([
          row('2026-12-20', 'Opening balance', '5000', id: 'c'),
          row('2026-12-21', 'Income', '2000'),
        ]);
      final r = run(p, '2027-03-01');
      expect(r.assessments.single.date, known);
      expect(r.assessments.single.portion, '15000');
      expect(r.reviews.keys.any((d) => d.startsWith('2027-12')), isTrue);
    },
  );

  test('A local date applies to the first known zakat date too', () {
    const known = '2027-02-20';
    final p = fixture()
      ..versions = [const Rules(base: 'EUR', fresh: 5000, anchor: known)]
      ..events.add(
        const Entry(
          id: 'local',
          date: start,
          type: 'Local date',
          link: '$known/0',
          until: '2027-02-21',
        ),
      );
    expect(evaluate(p, '2026-12-01').next, '2027-02-21');
  });

  test('The newest price wins, and a typed one wins on the same day', () {
    final p = fixture()..prices.add(gold(mid, '50', manual: false));
    expect(run(p, mid).now.threshold, q('4250'));
    p.prices.add(gold(mid, '60'));
    expect(run(p, mid).now.threshold, q('5100'));
  });

  test('A payment on the day of a price dip does not restart the year', () {
    final p = fixture()
      ..prices.add(gold(mid, '200'))
      ..events.add(
        Entry(
          id: 'given',
          date: mid,
          type: 'Zakat payment',
          unit: 'EUR',
          amount: minor('10', 'EUR'),
          source: 'External',
        ),
      );
    final r = run(p, mid);
    expect(r.gaps.single, contains('Possible interruption · price change'));
    expect(r.breaks, isEmpty);
  });

  test('Accepting day 29 does not accept an old price', () {
    final day = shift(start, 30);
    final p = fixture()..versions = [const Rules(base: 'EUR', fresh: 4)];
    expect(run(p, day).gaps.single, contains('stale'));
    p.events.add(
      Entry(
        id: 'd29',
        date: day,
        type: 'Confirm',
        period: day,
        until: day,
        note: 'Day 29',
      ),
    );
    expect(run(p, day).gaps.single, contains('stale'));
    p.events.add(Entry(id: 'ok', date: day, type: 'Confirm', period: start));
    expect(run(p, day).gaps, isEmpty);
  });

  test('Savings moved to an account left out of zakat leave the forecast', () {
    final p = fixture()
      ..accounts.add(
        const Account(id: 'x', name: 'Trust', unit: 'EUR', excluded: true),
      )
      ..events.add(row(mid, 'Transfer', '1000', to: 'x', received: '100000'));
    final r = run(p, shift(y1, 30));
    expect(r.next, y2);
    expect(r.reviews.keys.every((d) => before(y1, d)), isTrue);
  });

  test('Each side of a transfer shows its own running balance', () {
    final p = fixture()
      ..accounts.add(const Account(id: 'c', name: 'Second', unit: 'EUR'))
      ..events.add(row(mid, 'Transfer', '4000', to: 'c', received: '400000'));
    final r = run(p, mid), id = p.events.last.id;
    expect(r.running['$id/a'], q('6000'));
    expect(r.running['$id/c'], q('4000'));
  });

  test('CSV amounts with a decimal comma are read as written', () {
    const head = 'date,currency,amount,balance,description\n';
    final p = csv(
      '$head'
      '2026-11-01,EUR,"1 234,56","1 234,56",Opening\n'
      '2026-11-02,EUR,"-12,50","1 222,06",Shop',
    );
    final r = evaluate(p, '2026-11-30');
    expect(r.now.balances.values.single, q('1222.06'));
    expect(r.gaps.where((g) => g.contains('mismatch')), isEmpty);
    // Thousands separators still work.
    expect(
      evaluate(
        csv(
          '$head'
          '2026-11-01,JPY,"1,234","1,234",Opening',
        ),
        '2026-11-30',
      ).now.balances.values.single,
      q('1234'),
    );
    // Twelve and a half dinars, or twelve thousand five hundred?
    expect(
      () => csv(
        '$head'
        '2026-11-01,TND,"12,500","12,500",Opening',
      ),
      throwsFormatException,
    );
  });

  test('A bank file may start part-way through and list newest first', () {
    const head = 'date,currency,amount,balance,description\n';
    const rows = [
      '2026-11-02,EUR,-300,299700,Shop',
      '2026-11-03,EUR,1000,300700,Pay',
      '2026-11-03,EUR,-700,300000,Rent',
    ];
    for (final order in [rows, rows.reversed]) {
      final r = evaluate(csv('$head${order.join('\n')}'), '2026-11-30');
      expect(r.now.balances.values.single, q('300000'));
      expect(
        r.gaps.where(
          (g) => g.contains('mismatch') || g.contains('Insufficient'),
        ),
        isEmpty,
      );
    }
  });

  test('Importing again after renaming an account keeps one account', () async {
    const head = 'date,currency,amount,balance,description\n';
    var p = csv(
      '$head'
      '2026-11-01,EUR,1000,1000,Opening',
    );
    p.accounts = [
      p.accounts.single.edit({'name': 'Everyday', 'share': '50'}),
    ];
    p = csv(
      '$head'
          '2026-12-01,EUR,500,1500,Pay',
      p,
      'y',
    );
    expect(p.accounts.single.share, '50');
    expect(evaluate(p, '2026-12-02').now.balances.values.single, q('1500'));
    const password = 'fictional restore passphrase';
    final copy = await restore(
      await backup(p, password, rounds: 2000),
      password,
      '2026-12-02',
    );
    expect(copy.accounts.single.name, 'Everyday');
  });

  test('School presets carry their own nisab and debt rule', () {
    const r = Rules();
    final hanafi = r.preset('Hanafi');
    expect(
      (hanafi.basis, hanafi.grams, hanafi.silver, hanafi.debt),
      ('Silver', '87.48', '612.36', 'Immediate'),
    );
    expect((hanafi.combined, hanafi.continuous), (true, false));
    expect(r.preset('Hanbali').debt, 'Immediate');
    expect(r.preset('Shafi‘i').debt, 'None');
    final maliki = r.preset('Maliki');
    expect(
      (maliki.debt, maliki.grams, maliki.basis),
      ('Uncovered', '85', 'Gold'),
    );
    expect((maliki.combined, maliki.continuous), (false, true));
  });

  test('Hijri dates outside the calendar tables are refused', () {
    const r = Rules();
    expect(() => gregorian(1358, 1, 1, r), throwsFormatException);
    expect(() => gregorian(1499, 1, 1, r), throwsFormatException);
    expect(() => gregorian(1447, 13, 1, r), throwsFormatException);
    expect(
      () => const LunarCalendar().anniversary('2075-06-01', 2, r),
      throwsFormatException,
    );
  });

  test('The demo opens in the language already on screen', () async {
    final c = Controller(
      Memory(),
      Profile()..lang = 'ar',
      frozen: '2026-12-26',
    );
    await c.open();
    await c.open('demo');
    expect(c.p.lang, 'ar');
    await c.open();
    expect(c.p.lang, 'ar');
  });

  test('A comma that could be read two ways is refused', () {
    // Twelve and a half dinars, or twelve thousand five hundred?
    expect(() => typed('12,500', 'ar', 'TND'), throwsFormatException);
    expect(() => typed('12,500', 'en', 'KWD'), throwsFormatException);
    expect(typed('12.500', 'ar', 'TND'), '12.500');
    expect(typed('12500', 'ar', 'TND'), '12500');
    expect(typed('1,234,500', 'en', 'TND'), '1234500');
    expect(typed('12,500', 'fr', 'TND'), '12.500');
    expect(typed('12,500', 'en', 'JPY'), '12500');
    expect(typed('12,500', 'en'), '12500');
  });

  test('A card bill starts from the statement that is due next', () {
    const card = Account(id: 'c', name: 'Card', unit: 'JPY', kind: 'Card');
    // Payment on the 27th of the month after the statement closes.
    expect(statementEnd('2027-01-05', card), '2026-12-31');
    expect(statementEnd('2027-01-27', card), '2026-12-31');
    expect(statementEnd('2027-01-28', card), '2027-01-28');
    expect(statementEnd('2027-03-01', card), '2027-02-28');
    expect(dueDate(statementEnd('2027-01-05', card), card), '2027-01-27');
  });

  test(
    'A journal with a repeated account ID opens with the first one',
    () async {
      final p = Profile()
        ..accounts = [
          const Account(id: 'a', name: 'Mine', unit: 'JPY', share: '50'),
          const Account(id: 'a', name: 'Copy', unit: 'JPY'),
          const Account(id: 'b', name: 'Other', unit: 'JPY'),
        ];
      final read = Profile.read(p.toJson());
      expect(read.accounts.map((a) => a.name), ['Mine', 'Other']);
      final restored = await restore(
        await backup(p, 'a long password', rounds: 1000),
        'a long password',
        '2026-12-26',
      );
      expect(restored.accounts.map((a) => a.share), ['50', '100']);
    },
  );
}
