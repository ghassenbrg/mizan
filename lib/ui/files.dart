part of 'shell.dart';

extension _Files on _Shell {
  Future<void> saveFile(String filename, Uint8List bytes) async {
    final saved = await FilePicker.saveFile(fileName: filename, bytes: bytes);
    if (saved != null) toast('Saved');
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
    var password = '';
    await page(
      restoring ? t.restore : t.backup,
      (_) => [
        hint(
          'AES ZIP · at least 12 characters. Keep your password safe. It cannot be recovered. The device key is never exported.',
        ),
        field('Password', '', (s) => password = s, password: true),
        button(
          restoring ? t.restore : t.backup,
          () => guard(() async {
            if (restoring) {
              final data = await pick();
              if (data == null) return;
              final draft = restore(data, password, date);
              final result = evaluate(draft, date);
              if (!await confirm(
                'Replace local journal?',
                '${draft.rules.school} · ${draft.rules.base}\n${draft.accounts.length} accounts · ${draft.events.length} events\n${result.next ?? t.needs}',
                action: t.restore,
              )) {
                return;
              }
              draft.lock = p.lock;
              draft.notifications = false;
              await c.save(draft, 'Restore', replace: true);
              if (mounted) close();
            } else {
              await saveFile('mizan-$date.zip', backup(p, password));
            }
          }),
        ),
      ],
    );
  }

  Future<void> export() async {
    bool redact = true;
    await page(t.export, (u) {
      final rows = summaryRows(p, report, redact);
      return [
        hint(
          'Private, unencrypted file. Only save to a trusted location. Use CSV for non-Latin text.',
          warn: true,
        ),
        toggle('Redact names and notes', redact, (v) => u(() => redact = v)),
        for (final pdf in [true, false])
          button(
            pdf ? 'Save PDF' : 'Save CSV',
            () => guard(
              () async => saveFile(
                'mizan-$date.${pdf ? "pdf" : "csv"}',
                await exportBytes(rows, pdf),
              ),
            ),
          ),
        if (!p.masked)
          for (final row in rows.take(24)) hint(row.join(' · '))
        else
          hint(t.privacy),
      ];
    });
  }

  Future<void> importFile() async {
    var mode = 'Automatic', name = 'Main';
    await page(
      t.importCsv,
      (u) => [
        select('Format', mode, [
          'Automatic',
          'Savings',
          'Cards',
          'Payments',
        ], (v) => u(() => mode = v)),
        field(t.name, name, (s) => name = s),
        hint(
          'UTF-8 / Shift-JIS · YYYY-MM-DD or DD/MM/YYYY. Confirm day-first dates, currency, payment and card matches.',
        ),
        button(
          t.importCsv,
          () => guard(() async {
            final bytes = await pick();
            if (bytes == null) return;
            final id = uid(), original = p, rev = c.revision;
            final draft = await compute(_parse, (
              original,
              bytes,
              id,
              mode,
              name,
            ));
            final rows = draft.active.where((e) => e.batch == id).toList(),
                quotes = draft.quotes.where((x) => x.batch == id);
            if (rows.isEmpty && quotes.isEmpty) {
              toast('No new rows');
              return;
            }
            final after = evaluate(draft, date);
            await page(
              t.preview,
              (_) => [
                hint('${rows.length} rows · ${quotes.length} prices'),
                hint(
                  '${money(pos.net)} → ${money(after.now.net)}\n${report.next ?? "—"} → ${after.next ?? "—"}\n${money(report.outstanding(base))} → ${money(after.outstanding(base))}',
                ),
                for (final g in after.gaps)
                  hint(p.masked ? t.needs : g, warn: true),
                for (final e in rows.take(150))
                  row(
                    '${e.date} · ${e.type}',
                    sub:
                        '${e.account.isEmpty ? "External" : draft.account(e.account).name} · ${e.note}',
                    value: money(native(e.amount, e.unit), e.unit),
                  ),
                for (final x in quotes)
                  hint('${x.date} · ${x.asset} ${x.value} ${x.base}'),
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
        heading('Examples'),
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
        for (final batch in {
          ...p.active.map((e) => e.batch),
          ...p.quotes.map((x) => x.batch),
        }.where((s) => s.isNotEmpty))
          link('Undo import $batch', () => guard(() => undo(batch))),
      ],
    );
  }
}

Profile _parse((Profile, Uint8List, String, String, String) args) =>
    importCsv(args.$1, args.$2, args.$3, mode: args.$4, name: args.$5);
