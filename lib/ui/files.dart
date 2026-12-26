part of 'shell.dart';

extension _Files on _Shell {
  Future<void> saveFile(String filename, Uint8List bytes) async {
    final saved = await FilePicker.saveFile(fileName: filename, bytes: bytes);
    if (saved != null) toast(tr('Saved'));
  }

  Future<Uint8List?> pick() async {
    final f = await FilePicker.pickFile();
    if (f == null) return null;
    try {
      return await f.readAsBytes();
    } finally {
      try {
        await FilePicker.clearTemporaryFiles();
      } catch (_) {}
    }
  }

  Future<void> archive(bool restoring) async {
    var password = '', again = '', show = false;
    await page(
      restoring ? t.restore : t.backup,
      (u) => [
        hint(
          restoring
              ? 'Choose a Mizan backup file and enter its password. It replaces the journal on this phone.'
              : 'Saves your whole journal in one file, encrypted with a password you choose. Use at least 12 characters. If you forget the password, nobody can open the backup.',
        ),
        field(
          'Password',
          '',
          (s) => password = s,
          password: true,
          obscure: !show,
          suffix: IconButton(
            tooltip: tr(show ? 'Hide password' : 'Show password'),
            icon: Icon(show ? Icons.visibility_off : Icons.visibility),
            onPressed: () => u(() => show = !show),
          ),
        ),
        if (!restoring)
          field(
            'Repeat password',
            '',
            (s) => again = s,
            password: true,
            obscure: !show,
          ),
        button(
          restoring ? t.restore : t.backup,
          () => guard(() async {
            if (restoring) {
              final data = await pick();
              if (data == null) return;
              final draft = await wait(
                compute(_restore, (data, password, date)),
              );
              final result = evaluate(draft, date);
              if (!await confirm(
                'Replace the journal on this phone?',
                [
                  '${tr(draft.rules.school)} · ${draft.rules.base}',
                  tr('{0} accounts · {1} entries', [
                    draft.accounts.length,
                    draft.active.length,
                  ]),
                  result.next == null
                      ? t.needs
                      : '${tr("Next zakat date")}: ${short(result.next!)}',
                ].join('\n'),
                action: t.restore,
                danger: true,
              )) {
                return;
              }
              draft.lock = p.lock;
              draft.notifications = false;
              draft.ready = true;
              // A backup always belongs in the personal journal, never the demo.
              // Leave this page first: adopting can replace the whole shell.
              if (mounted && Navigator.of(context).canPop()) close();
              await c.adopt(draft);
            } else {
              if (password.length < 12) {
                throw const FormatException('Use at least 12 characters');
              }
              if (password != again) {
                throw const FormatException('The two passwords do not match');
              }
              final bytes = await wait(compute(_backup, (p, password)));
              await saveFile('mizan-$date.mizan', bytes);
            }
          }),
        ),
      ],
    );
  }

  Future<void> export() async {
    bool redact = true;
    // The PDF font covers Latin text only.
    final latin = !['ar', 'ja'].contains(p.lang);
    await page(t.export, (u) {
      final rows = summaryRows(p, report, redact);
      return [
        hint(
          'These files are not encrypted. Save them only somewhere you trust.',
          warn: true,
        ),
        hint(
          latin
              ? 'The PDF shows Latin letters only. Use CSV if your account names use another script.'
              : 'The export is a CSV file, which keeps Arabic and Japanese text.',
        ),
        toggle(
          'Hide account names and notes',
          redact,
          (v) => u(() => redact = v),
        ),
        for (final pdf in [if (latin) true, false])
          button(
            pdf ? 'Save PDF' : 'Save CSV',
            () => guard(
              () async => saveFile(
                'mizan-$date.${pdf ? "pdf" : "csv"}',
                await exportBytes(
                  rows,
                  pdf,
                  title: tr('Personal zakat summary'),
                ),
              ),
            ),
          ),
        if (p.masked)
          hint('The preview is hidden while amounts are hidden.')
        else ...[
          for (final row in rows.take(24)) hint(row.join(' · ')),
          if (rows.length > 24)
            hint(tr('Showing the first {0} of {1} lines', [24, rows.length])),
        ],
      ];
    });
  }

  Future<void> importFile() async {
    var mode = 'Automatic', name = tr('Main');
    final batches = {
      ...p.active.map((e) => e.batch),
      ...p.quotes.map((x) => x.batch),
    }.where((s) => s.isNotEmpty).toList();
    await page(
      t.importCsv,
      (u) => [
        hint(
          'Bring in a CSV file from your bank or a spreadsheet. You will see a preview before anything is saved.',
        ),
        select(
          'What the file contains',
          mode,
          const ['Automatic', 'Savings', 'Cards', 'Payments'],
          (v) => u(() => mode = v),
          display: (s) => tr(switch (s) {
            'Automatic' => 'Detect automatically',
            'Savings' => 'Bank or savings entries',
            'Cards' => 'Card bills',
            _ => 'Zakat payments',
          }),
        ),
        field(
          t.name,
          name,
          (s) => name = s,
          help: 'Used when the file does not name an account.',
        ),
        hint('Text in UTF-8 or Shift-JIS. Dates as YYYY-MM-DD or DD/MM/YYYY.'),
        button(
          t.importCsv,
          () => guard(() async {
            final bytes = await pick();
            if (bytes == null) return;
            final id = uid(), original = p, rev = c.revision;
            final draft = await wait(
              compute(_parse, (original, bytes, id, mode, name)),
            );
            final rows = draft.active.where((e) => e.batch == id).toList(),
                quotes = draft.quotes.where((x) => x.batch == id);
            if (rows.isEmpty && quotes.isEmpty) {
              await problem(tr('Nothing new was found in this file.'));
              return;
            }
            final after = evaluate(draft, date);
            await page(
              t.preview,
              (_) => [
                hint(
                  tr('{0} entries · {1} prices', [rows.length, quotes.length]),
                ),
                for (final (label, before, now) in [
                  (t.net, money(pos.net), money(after.now.net)),
                  (
                    tr('Next zakat date'),
                    report.next == null ? '—' : short(report.next!),
                    after.next == null ? '—' : short(after.next!),
                  ),
                  (
                    t.remaining,
                    money(report.outstanding(base)),
                    money(after.outstanding(base)),
                  ),
                ])
                  row(label, value: tr('{0} → {1}', [before, now])),
                for (final g in after.gaps)
                  hint(p.masked ? t.needs : issue(g), warn: true),
                for (final e in rows.take(150))
                  row(
                    '${short(e.date)} · ${tr(e.type)}',
                    sub: [
                      e.account.isEmpty
                          ? tr('External')
                          : draft.account(e.account).name,
                      e.note,
                    ].where((s) => s.isNotEmpty).join(' · '),
                    value: money(native(e.amount, e.unit), e.unit),
                  ),
                if (rows.length > 150)
                  hint(
                    tr('Showing the first {0} of {1} lines', [
                      150,
                      rows.length,
                    ]),
                  ),
                for (final x in quotes)
                  hint('${short(x.date)} · ${priceLabel(x)} = ${rateText(x)}'),
                button(
                  'Confirm import',
                  () => guard(() async {
                    await c.save(draft, 'Import $id', expected: rev);
                    if (mounted) close();
                  }),
                ),
              ],
            );
          }),
        ),
        heading('Example files'),
        for (final s in ['bank', 'cards', 'snapshots', 'prices', 'payments'])
          link(
            '$s.csv',
            () => guard(
              () async => saveFile(
                '$s.csv',
                (await rootBundle.load('assets/$s.csv')).buffer.asUint8List(),
              ),
            ),
          ),
        if (batches.isNotEmpty) heading('Earlier imports'),
        for (final (i, batch) in batches.indexed)
          link(
            tr('Remove import {0}', [i + 1]),
            () => guard(() => undo(batch)),
            danger: true,
          ),
      ],
    );
  }
}

Profile _parse((Profile, Uint8List, String, String, String) args) =>
    importCsv(args.$1, args.$2, args.$3, mode: args.$4, name: args.$5);
Future<Uint8List> _backup((Profile, String) args) => backup(args.$1, args.$2);
Future<Profile> _restore((Uint8List, String, String) args) =>
    restore(args.$1, args.$2, args.$3);
