import 'dart:convert';
import 'package:charset/charset.dart';
import 'package:csv/csv.dart';
import '../domain/models.dart';
import '../domain/values.dart';

String normalized(String s) => String.fromCharCodes(
  s.runes.map((n) => n >= 0xff01 && n <= 0xff5e ? n - 0xfee0 : n),
).replaceAll('ﾗｸﾃﾝｶｰﾄﾞ', 'ラクテンカード').trim();
String csvDate(String value) {
  final parts = value
      .split(RegExp('[年月日./-]'))
      .where((s) => s.isNotEmpty)
      .toList();
  if (parts.length != 3) throw const FormatException('Check date columns');
  if (parts.first.length != 4) {
    final temp = parts.first;
    parts.first = parts.last;
    parts.last = temp;
  }
  return iso(civil(parts.map((s) => s.padLeft(2, '0')).join('-')));
}

Profile importCsv(
  Profile original,
  List<int> bytes,
  String batch, {
  String mode = 'Automatic',
  String name = 'Main',
  String second = 'Rakuten',
  String first = 'PayPay',
}) {
  final p = original.copy();
  String text;
  try {
    text = utf8.decode(bytes);
  } on FormatException {
    text = const ShiftJISDecoder().convert(bytes);
  }
  final rows = const CsvToListConverter(
    eol: '\n',
    shouldParseNumbers: false,
    allowInvalid: false,
  ).convert(text.replaceAll('\r\n', '\n').trim());
  if (rows.isEmpty) throw const FormatException('The file is empty');
  const jp = {
    '取引日': 'date',
    '入出金(円)': 'amount',
    '残高(円)': 'balance',
    '摘要': 'description',
  };
  final headers = rows.first
      .map((x) => jp[normalized(x)] ?? normalized(x).toLowerCase())
      .toList();
  // Bank exports often list the newest row first. Entries of the same day
  // must be read in the order they happened.
  var data = rows.skip(1).toList();
  String? edge(List<dynamic> row) {
    for (final cell in row) {
      try {
        return csvDate(normalized('$cell'));
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  if (data.length > 1) {
    final top = edge(data.first), bottom = edge(data.last);
    if (top != null && bottom != null && before(bottom, top)) {
      data = data.reversed.toList();
    }
  }
  // "1 234,56" and "1.234,56" use a decimal comma. Seeing one settles how
  // to read "1,234" elsewhere in the same file.
  final continental = data.any(
    (row) => row.any((cell) {
      final s = normalized('$cell').replaceAll(RegExp(r'[¥￥]'), '');
      return RegExp(
            r'^[-+]?(\d{1,3}([. \u00a0\u202f]\d{3})+|\d+),\d{1,2}$',
          ).hasMatch(s) ||
          RegExp(r'^[-+]?\d{1,3}([. \u00a0\u202f]\d{3})+,\d+$').hasMatch(s);
    }),
  );
  final occurrences = <String, int>{};
  final created = <String>{}, begun = <String>{};
  final seen = {...p.active.map((e) => e.id), ...p.quotes.map((x) => x.id)};
  Account get(String label, String unit, [bool card = false]) {
    // An account renamed after an earlier import keeps its identifier.
    final id = 'csv-$label-$unit-$card';
    final old =
        p.accounts
            .where((a) => a.name == label && a.unit == unit && a.debt == card)
            .firstOrNull ??
        p.accounts.where((a) => a.id == id).firstOrNull;
    if (old != null) return old;
    created.add(id);
    final a = Account(
      id: id,
      name: label,
      unit: unit,
      kind: card ? 'Card' : 'Bank',
      mode: card ? 'Bill only' : 'Detailed',
    );
    p.accounts.add(a);
    return a;
  }

  for (final raw in data) {
    final row = raw.map((v) => normalized(v.toString())).toList();
    if (row.every((s) => s.isEmpty)) continue;
    String field(String key, [String fallback = '']) {
      final i = headers.indexOf(key);
      return i < 0 || i >= row.length || row[i].isEmpty ? fallback : row[i];
    }

    final legacy = mode == 'Savings' || mode == 'Cards';
    if (legacy && row.length < (mode == 'Cards' ? 4 : 3)) {
      throw const FormatException('Check the columns and format');
    }
    final date = csvDate(legacy ? row[1] : field('date', field('period_end')));
    final unit = legacy
        ? 'JPY'
        : field(
            'currency',
            headers.contains('入出金(円)') ||
                    text.contains('(円)') ||
                    text.contains('（円）')
                ? 'JPY'
                : p.rules.base,
          ).toUpperCase();
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(unit)) {
      throw const FormatException('Check the currency column');
    }
    final note = field('description');
    String number(String raw) {
      final s = raw.replaceAll(RegExp(r'[\s\u00a0\u202f¥￥]'), '');
      if (!s.contains(',')) return s;
      final grouped = RegExp(r'^[-+]?\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(s);
      final comma = RegExp(r'^[-+]?(\d+|\d{1,3}(\.\d{3})+),\d+$').hasMatch(s);
      if (comma && (!grouped || continental)) {
        return s.replaceAll('.', '').replaceAll(',', '.');
      }
      // "12,500" dinars could be twelve and a half or twelve thousand.
      if (grouped && !(digits(unit) == 3 && !s.contains('.'))) {
        return s.replaceAll(',', '');
      }
      throw const FormatException(
        'Write amounts with a dot for decimals, such as 1234.50',
      );
    }

    String fingerprint(String key) {
      final count = occurrences.update(key, (n) => n + 1, ifAbsent: () => 1);
      return 'csv:$key:$count';
    }

    void put(Entry e) {
      if (seen.add(e.id)) {
        p.events.add(e.edit({'batch': batch, 'source': 'CSV'}));
      }
    }

    if (field('asset').isNotEmpty) {
      final label = field('asset'),
          asset =
              [...metals, 'Authority']
                  .where((m) => m.toLowerCase() == label.toLowerCase())
                  .firstOrNull ??
              label.toUpperCase(),
          base = field('base', p.rules.base).toUpperCase(),
          value = number(field('value'));
      if (q(value) <= zero) {
        throw const FormatException('Price must be positive');
      }
      final id = 'quote:$asset:$base:$date:$value';
      if (seen.add(id)) {
        p.prices.add(
          Quote(
            id: id,
            date: date,
            asset: asset,
            base: base,
            value: value,
            source: field('source', 'CSV'),
            zone: p.rules.zone,
            kind: field('kind', 'Spot'),
            batch: batch,
          ),
        );
      }
      continue;
    }
    if (mode == 'Cards' || field('card').isNotEmpty) {
      for (final pair
          in mode == 'Cards'
              ? [(first, row[2]), (second, row[3])]
              : [(field('card'), field('principal'))]) {
        if (pair.$2.isEmpty || q(number(pair.$2)) == zero) continue;
        final card = get(pair.$1, unit, true);
        final d = civil(date);
        final end = mode == 'Cards'
            ? iso(DateTime.utc(d.year, d.month, 0))
            : date;
        final link = field('bill_id', end.substring(0, 7));
        put(
          Entry(
            id: 'bill:${card.id}:$link',
            account: card.id,
            date: end,
            type: 'Card bill',
            amount: minor(number(pair.$2), unit),
            unit: unit,
            period: csvDate(field('period_start', '${end.substring(0, 7)}-01')),
            until: mode == 'Cards' ? date : field('actual_debit_date'),
            link: link,
          ),
        );
      }
      continue;
    }
    final payment = mode == 'Payments' || field('type') == 'Zakat payment';
    final bank = payment
        ? Account(id: 'external', name: 'External', unit: unit)
        : get(field('account', name), unit);
    final closing = number(mode == 'Savings' ? row[2] : field('balance'));
    final amount = mode == 'Savings' ? '' : number(field('amount'));
    final n = q(amount.isEmpty ? closing : amount);
    if (amount.isEmpty && n < zero) {
      throw const FormatException(
        'Review negative closing balance before import',
      );
    }
    final id = field('event_id').isEmpty
        ? fingerprint('${bank.id}:$date:$n:$closing:$note')
        : 'bank:${bank.id}:${field("event_id")}';
    if (seen.contains(id)) continue;
    if (mode == 'Savings' &&
        row.length > 3 &&
        row[3].isNotEmpty &&
        q(number(row[3])) > zero) {
      put(
        Entry(
          id: '$id-i',
          date: date,
          account: bank.id,
          type: 'Interest',
          amount: minor(number(row[3]), unit),
          unit: unit,
        ),
      );
    }
    var type = mode == 'Payments'
        ? 'Zakat payment'
        : field(
            'type',
            amount.isEmpty
                ? 'Balance check'
                : n < zero
                ? 'Expense'
                : note.contains('利息')
                ? 'Interest'
                : note.contains('賞与')
                ? 'Bonus'
                : note == 'Opening'
                ? 'Opening balance'
                : 'Income',
          );
    if ([
      'Exchange',
      'Transfer',
      'Settlement',
      'Card bill',
      'Card charge',
      'Unbilled total',
      'External cover',
      'Refund',
    ].contains(type)) {
      throw const FormatException(
        'Use a card file or record linked entries in Wealth',
      );
    }
    if (!types.contains(type)) {
      throw const FormatException('Unknown event type');
    }
    const outflows = ['Expense', 'Metal sale', 'Dispose interest'];
    // A negative amount under an income heading is money going out.
    if (n < zero &&
        amount.isNotEmpty &&
        !outflows.contains(type) &&
        !['Adjustment', 'Balance check', 'Zakat payment'].contains(type)) {
      type = 'Expense';
    }
    // A file that starts part-way through still has a balance before its
    // first row. Without it every later balance would be short.
    if (type != 'Zakat payment' &&
        created.contains(bank.id) &&
        begun.add(bank.id) &&
        amount.isNotEmpty &&
        closing.isNotEmpty &&
        type != 'Opening balance') {
      final change = type == 'Adjustment'
          ? n
          : outflows.contains(type)
          ? -n.abs()
          : n.abs();
      final start = q(closing) - change;
      if (start > zero) {
        put(
          Entry(
            id: '$id-o',
            date: date,
            account: bank.id,
            type: 'Opening balance',
            amount: minor(compact(start), unit),
            unit: unit,
          ),
        );
      }
    }
    final link = field('link_id');
    put(
      Entry(
        id: id,
        date: date,
        account: type == 'Zakat payment' ? '' : bank.id,
        type: type,
        amount: minor(compact(type == 'Adjustment' ? n : n.abs()), unit),
        unit: unit,
        note: note,
        expected: closing.isEmpty ? '' : minor(closing, unit),
        link: type == 'Zakat payment' ? '' : link,
      ),
    );
  }
  // Match only one exact bank debit. A merchant name alone is insufficient.
  for (final bill in p.active.where(
    (e) => e.type == 'Card bill' && e.until.isNotEmpty,
  )) {
    final matches = p.active
        .where(
          (e) =>
              e.type == 'Expense' &&
              e.date == csvDate(bill.until) &&
              e.amount == bill.amount &&
              e.unit == bill.unit &&
              (e.link == bill.link || e.link.isEmpty && e.note.contains('カード')),
        )
        .toList();
    if (matches.length != 1 ||
        matches.first.batch != batch && bill.batch != batch) {
      continue;
    }
    if (p.active.any(
      (e) =>
          e.type == 'Settlement' &&
          e.source == 'CSV' &&
          e.note == matches.first.id,
    )) {
      continue;
    }
    final id = 'match:${bill.id}:${matches.first.id}';
    if (seen.add(id)) {
      p.events.add(
        Entry(
          id: id,
          batch: batch,
          source: "CSV",
          date: matches.first.date,
          type: 'Settlement',
          account: bill.account,
          unit: bill.unit,
          amount: bill.amount,
          link: bill.link,
          note: matches.first.id,
          tags: bill.id,
        ),
      );
    }
  }
  return p;
}
