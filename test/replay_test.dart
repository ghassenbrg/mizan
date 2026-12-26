import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/domain/models.dart';
import 'package:mizan/domain/values.dart';
import 'package:mizan/domain/engine.dart';

const start = '2026-04-22',
    y1 = '2027-04-12',
    y2 = '2028-03-31',
    mid = '2026-10-01';
const calendar = LunarCalendar({'$start/1': y1, '$start/2': y2});
Entry row(
  String date,
  String type,
  String n, {
  String id = 'a',
  String to = '',
  String unit = 'EUR',
  String link = '',
  String received = '0',
}) => Entry(
  id: '$date$type$n',
  date: date,
  account: id,
  type: type,
  amount: minor(n, unit),
  unit: unit,
  to: to,
  received: received,
  link: link,
);
Profile fixture([String amount = '10000', String unit = 'EUR']) => Profile()
  ..versions = [Rules(base: unit, fresh: 5000)]
  ..accounts = [
    Account(id: 'a', name: 'Savings', unit: unit),
    Account(id: 'b', name: 'Card', kind: 'Card', unit: unit),
  ]
  ..events = [row(start, 'Opening balance', amount, unit: unit)]
  ..prices = [
    Quote(id: 'q', asset: 'Gold', base: unit, value: '100', date: start),
  ];
Report run(Profile p, [String d = y1]) => evaluate(p, d, calendar: calendar);
void main() {
  test('T01 equality and T02 whole base', () {
    for (final n in ['8499.99', '8500', '8500.01']) {
      final p = fixture(n);
      final r = run(p, start);
      expect(r.now.met, n != '8499.99');
      expect(r.assessments, isEmpty);
    }
    expect(run(fixture('8500')).outstanding('EUR'), q('212.5'));
  });
  test('T03 separate and combined', () {
    final p = fixture();
    p.events.add(row(mid, 'Income', '2000'));
    expect(run(p).outstanding('EUR'), q('250'));
    expect(run(p, '2027-12-01').assessments.last.amount, '50');
    p.versions = [
      p.rules.edit({'combined': true}),
    ];
    expect(run(p).outstanding('EUR'), q('300'));
  });
  for (final tracked in [true, false]) {
    test('T04 T05 T06 renewal and late payment $tracked', () {
      final p = fixture();
      p.events.add(
        row(
          tracked ? y1 : shift(y1, 10),
          'Zakat payment',
          '250',
          id: tracked ? 'a' : '',
          link: 'period-$y1',
        ).edit({'credit': '250'}),
      );
      expect(run(p, shift(y1, 10)).next, y2);
      final r = run(p, y2);
      expect(r.assessments.length, 2);
      expect(r.outstanding('EUR'), q(tracked ? '243.75' : '250'));
    });
  }
  test('T07 dips and complete depletion', () {
    final p = fixture('9000');
    p.events.addAll([
      row(mid, 'Expense', '700'),
      row(shift(mid, 1), 'Gift', '800'),
    ]);
    expect(run(p).start, shift(mid, 1));
    p.versions = [
      p.rules.edit({'continuous': false}),
    ];
    expect(run(p).start, start);
    p.events[1] = row(mid, 'Expense', '9000');
    p.events[2] = row(shift(mid, 1), 'Gift', '9100');
    expect(run(p).start, shift(mid, 1));
  });
  test('T08 price only', () {
    final p = fixture();
    p.prices.add(p.prices.first.edit({'date': mid, 'value': '150'}));
    expect(run(p, mid).gaps.first, contains('price change'));
    p.prices.clear();
    expect(run(p).now.threshold, isNull);
  });
  test('T10 charge refund statement settlement', () {
    final p = fixture('100000', 'JPY');
    void card(String kind, String n, String net) {
      p.events.add(
        row(
          mid,
          kind,
          n,
          id: 'b',
          unit: 'JPY',
          to: kind == 'Settlement' ? 'a' : '',
        ),
      );
      expect(run(p, mid).now.net, q(net));
    }

    card('Card charge', '8000', '92000');
    card('Refund', '2000', '94000');
    card('Card bill', '6000', '94000');
    card('Settlement', '6000', '94000');
  });
  test('T11 coverage', () {
    final p = fixture('12000');
    p.events.addAll([
      row(start, 'Card bill', '2000', id: 'b'),
      row(start, 'External cover', '1200', id: 'b'),
    ]);
    expect(run(p).outstanding('EUR'), q('280'));
    p.versions = [
      p.rules.edit({'debt': 'None'}),
    ];
    expect(run(p).outstanding('EUR'), q('300'));
  });
  test('T12 new money reserved first', () {
    final p = fixture('9000');
    p.events.addAll([
      row(mid, 'Income', '2000'),
      row(mid, 'Card charge', '1000', id: 'b'),
    ]);
    expect(run(p).assessments.single.portion, '9000');
  });
  test('T13 FX lineage and reverse', () {
    final p = fixture();
    p.accounts.add(const Account(id: 'yen', name: 'Yen', unit: 'JPY'));
    p.prices.add(
      const Quote(
        id: 'fx',
        date: start,
        asset: 'JPY',
        base: 'EUR',
        value: '1',
        divisor: '160',
      ),
    );
    p.events.add(row(mid, 'Exchange', '1000', to: 'yen', received: '160000'));
    final r = run(p);
    expect(r.now.net, q('10000'));
    expect(r.lots.last.acquired, start);
    expect(r.outstanding('EUR'), q('250'));
  });
  test('T14 T15 margin and possible interruption', () {
    final p = fixture('1000000', 'JPY');
    p.prices = [
      p.prices.first.edit({'value': '20000'}),
      const Quote(
        id: 'fx',
        date: start,
        asset: 'EUR',
        base: 'JPY',
        value: '160',
      ),
    ];
    p.accounts.add(const Account(id: 'e', name: 'Euro', unit: 'EUR'));
    p.events.addAll([
      row(start, 'Gift', '5000', id: 'e'),
      row(start, 'Card bill', '90000', id: 'b', unit: 'JPY'),
    ]);
    expect(run(p, start).now.margin, q('10000'));
    p.events.add(row(mid, 'Card charge', '10000', id: 'b', unit: 'JPY'));
    expect(run(p, mid).now.margin, zero);
    p.events.add(row(shift(mid, 1), 'Card charge', '1', id: 'b', unit: 'JPY'));
    final r = run(p, shift(mid, 1));
    expect(r.now.margin, -one);
    expect(r.gaps.first, contains('interruption'));
  });
  test('T16 interest', () {
    final p = fixture('100000', 'JPY');
    p.events.add(row(start, 'Interest', '500', unit: 'JPY'));
    p.events.add(row(mid, 'Dispose interest', '500', unit: 'JPY'));
    for (final d in [start, mid]) {
      expect(run(p, d).now.net, q('100000'));
    }
  });
  test('T18 locked receipt', () {
    final p = fixture();
    p.locked.addAll(run(p).assessments);
    p.versions = [
      p.rules.edit({'rate': '0.05'}),
    ];
    // Nothing is paid yet, so the receipt follows the journal.
    expect(run(p).corrections, isEmpty);
    expect(run(p).assessments.single.amount, '500');
    // Once a payment counts towards it, the receipt stays as it was.
    p.events.add(
      row(
        y1,
        'Zakat payment',
        '100',
        id: '',
        link: 'period-$y1',
      ).edit({'credit': '100'}),
    );
    final r = run(p);
    expect(r.corrections, isNotEmpty);
    expect(r.assessments.single.amount, '250');
    expect(r.outstanding('EUR'), q('150'));
  });
  test('T19 round trips, day 30 and restart', () {
    const r = Rules();
    bool found = false;
    for (var i = 0; i < 1800; i++) {
      final date = shift(start, i), h = hijri(date, r);
      expect(gregorian(h.hYear, h.hMonth, h.hDay, r), date);
      if (h.hDay == 30 && calendar.anniversary(date, 1, r).review) found = true;
    }
    expect(found, isTrue);
    expect(run(fixture().copy()).next, y2);
  });
  test('T20 unknown facts', () {
    final p = fixture()
      ..prices.clear()
      ..events.clear();
    p.accounts.last = p.accounts.last.edit({'mode': 'Bill only'});
    expect(run(p).gaps.length, greaterThanOrEqualTo(2));
    expect(run(p).assessments, isEmpty);
  });
  test('T21 rounding', () {
    expect(rounded(q('12345'), 'JPY'), q('12345'));
    expect(rounded(q('123.456'), 'EUR'), q('123.46'));
    expect(rounded(q('1.2345'), 'TND'), q('1.235'));
  });
  test('T22 reservation conservation, undo and deterministic replay', () {
    final random = Random(17);
    for (int i = 0; i < 100; i++) {
      final p = fixture();
      p.accounts.add(const Account(id: 'c', unit: 'EUR', name: 'Cash'));
      final n = random.nextInt(1000) + 1;
      p.events.addAll([
        row(start, 'Gift', '800'),
        row(mid, 'Expense', '400'),
        row(mid, 'Transfer', '$n', to: 'c', received: '${n * 100}'),
        row(mid, 'Card bill', '900', id: 'b'),
        row(mid, 'Refund', '100', id: 'b'),
      ]);
      final r = run(p);
      expect(r.now.net, q('9600'));
      expect(
        r.lots.every((l) => l.left >= zero && l.reserved <= l.value),
        isTrue,
      );
      expect(r.lots.fold(zero, (s, l) => s + l.reserved), q('800'));
      expect(run(p.copy()).outstanding('EUR'), r.outstanding('EUR'));
      p.events.add(
        Entry(id: 'undo', date: mid, type: 'Undo', link: p.events.last.id),
      );
      expect(run(p).now.debt, q('900'));
    }
  });
  test('missed years replay', () {
    expect(run(fixture(), '2030-12-31').assessments.length, 4);
  });
}
