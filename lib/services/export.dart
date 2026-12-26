import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/models.dart';
import '../domain/engine.dart';
import '../domain/values.dart';

String safe(String text) =>
    RegExp(r'^\s*[=@+\-]').hasMatch(text) &&
        !RegExp(r'^-\d+(\.\d+)?$').hasMatch(text)
    ? "'$text"
    : text;
List<List<String>> summaryRows(Profile p, Report r, bool redact) {
  final rows = <List<String>>[
    [
      'Mizan',
      r.now.date,
      p.rules.school,
      p.rules.base,
      p.rules.calendar,
      p.rules.zone,
    ],
    [
      'Assets',
      r.now.missing.isEmpty ? compact(r.now.assets) : 'Review',
      'Debt',
      r.now.missing.isEmpty ? compact(r.now.debt) : 'Review',
      'Nisab',
      r.now.threshold == null ? 'Unknown' : compact(r.now.threshold!),
    ],
    for (final g in r.gaps) ['Review', redact ? g.substring(0, 10) : g],
    for (final a in r.assessments) ...[
      [
        'Assessment',
        a.date,
        a.base,
        a.amount,
        'Remaining',
        compact(r.balance(a)),
      ],
      [
        'Portion',
        a.portion,
        'Rate',
        a.rate,
        'Rounding',
        jsonDecode(a.detail)['rules']['rounding'],
      ],
      for (final key in ['assets', 'debt', 'threshold'])
        [key, jsonDecode(a.detail)[key]],
      for (final x in jsonDecode(a.detail)['quotes'])
        ['Price', x['asset'], x['date'], x['value'], x['base'], x['source']],
    ],
    for (final e in p.active.where((e) => e.type == 'Zakat payment'))
      [
        'Payment',
        e.date,
        compact(native(e.amount, e.unit)),
        e.unit,
        e.link,
        e.credit,
        if (!redact) e.note,
      ],
    for (final e in p.active.where((e) => e.type == 'Allocate'))
      ['Credit', e.date, e.link, e.credit],
    for (final x in r.now.sources.values)
      ['Quote', x.date, x.asset, x.value, x.divisor, x.base, x.source, x.kind],
    if (r.now.missing.isEmpty)
      for (final x in r.reviews.entries)
        ['Forecast', x.key, compact(x.value), 'Current prices'],
    if (!redact)
      for (final e in p.active.where((x) => x.account.isNotEmpty))
        [
          'Ledger',
          e.date,
          p.account(e.account).name,
          e.type,
          compact(native(e.amount, e.unit)),
          e.unit,
          e.note,
        ],
  ];
  return rows;
}

/// The built-in PDF font covers Latin-1 only.
String latin(String text) => text
    .replaceAll(RegExp('[‘’]'), "'")
    .replaceAll(RegExp('[“”]'), '"')
    .replaceAll(RegExp('[–—]'), '-')
    .replaceAll('→', '->')
    .replaceAll(RegExp(r'[^\x20-\x7E\xA0-\xFF]'), '?');

Future<Uint8List> exportBytes(List<List<String>> rows, bool pdf) async {
  if (!pdf) {
    // The byte order mark lets spreadsheet apps detect UTF-8.
    return utf8.encode(
      '\ufeff${const ListToCsvConverter().convert(rows.map((r) => r.map(safe).toList()).toList())}',
    );
  }
  final document = pw.Document();
  document.addPage(
    pw.MultiPage(
      build: (_) => [
        pw.Header(text: 'Mizan   /   Personal zakat summary'),
        for (final row in rows)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 6),
            child: pw.Text(latin(row.join('   '))),
          ),
      ],
    ),
  );
  return document.save();
}
