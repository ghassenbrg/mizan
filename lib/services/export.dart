import 'dart:convert';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/models.dart';
import '../domain/engine.dart';
import '../domain/values.dart';
import '../l10n/labels.dart';

String safe(String text) =>
    RegExp(r'^\s*[=@+\-]').hasMatch(text) &&
        !RegExp(r'^-\d+(\.\d+)?$').hasMatch(text)
    ? "'$text"
    : text;
List<List<String>> summaryRows(Profile p, Report r, bool redact) {
  String tr(String key) => localize(p.lang, key);
  Map detail(Assessment a) => jsonDecode(a.detail);
  final rows = <List<String>>[
    [
      'Mizan',
      r.now.date,
      tr(p.rules.school),
      p.rules.base,
      tr(p.rules.calendar),
      p.rules.zone,
    ],
    [
      tr('Savings counted'),
      r.now.missing.isEmpty ? compact(r.now.assets) : tr('Needs review'),
      tr('Debts deducted'),
      r.now.missing.isEmpty ? compact(r.now.debt) : tr('Needs review'),
      tr('Nisab'),
      r.now.threshold == null ? tr('Unknown') : compact(r.now.threshold!),
    ],
    for (final g in r.gaps)
      [
        tr('Needs review'),
        redact ? g.substring(0, 10) : explain(p.lang, g, (d) => d),
      ],
    for (final a in r.assessments) ...[
      [
        tr('Zakat due'),
        a.date,
        a.base,
        a.amount,
        tr('Remaining'),
        compact(r.balance(a)),
      ],
      [
        tr('Amount zakat is due on'),
        a.portion,
        tr('Rate'),
        a.rate,
        tr('Rounding'),
        tr(
          detail(a)['rules']['rounding'] == 'Up'
              ? 'Always up'
              : 'To the nearest unit',
        ),
      ],
      for (final (key, label) in [
        ('assets', 'Savings counted'),
        ('debt', 'Debts deducted'),
        ('threshold', 'Nisab'),
      ])
        [tr(label), '${detail(a)[key]}'],
      for (final x in detail(a)['quotes'])
        [
          tr('Price used'),
          tr(x['asset']),
          x['date'],
          x['value'],
          x['base'],
          tr(x['source']),
        ],
    ],
    for (final e in p.active.where((e) => e.type == 'Zakat payment'))
      [
        tr('Zakat paid'),
        e.date,
        compact(native(e.amount, e.unit)),
        e.unit,
        e.link.replaceFirst('period-', ''),
        e.credit,
        if (!redact) e.note,
      ],
    for (final e in p.active.where((e) => e.type == 'Allocate'))
      [
        tr('Counted towards'),
        e.date,
        e.link.replaceFirst('period-', ''),
        e.credit,
      ],
    for (final x in r.now.sources.values)
      [
        tr('Price today'),
        x.date,
        tr(x.asset),
        x.value,
        x.divisor,
        x.base,
        tr(x.source),
        tr(x.kind),
      ],
    if (r.now.missing.isEmpty)
      for (final x in r.reviews.entries)
        [
          tr('Estimate for your next zakat date'),
          x.key,
          compact(x.value),
          tr('At today’s prices'),
        ],
    if (!redact)
      for (final e in p.active.where((x) => x.account.isNotEmpty))
        [
          tr('Entry'),
          e.date,
          p.accounts.where((a) => a.id == e.account).firstOrNull?.name ?? '',
          tr(e.type),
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

Future<Uint8List> exportBytes(
  List<List<String>> rows,
  bool pdf, {
  String title = 'Personal zakat summary',
}) async {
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
        pw.Header(text: latin('Mizan   /   $title')),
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
