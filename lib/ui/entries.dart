part of 'shell.dart';

extension _Entries on _Shell {
  List<Account> get active =>
      p.accounts.where((a) => a.archived.isEmpty).toList();
  List<Account> get banks => active.where((a) => !a.debt && !a.metal).toList();
  String label(String id) => id.isEmpty ? tr('External') : p.account(id).name;
  String number(String s) => typed(s, p.lang);
  String cash(
    String s,
    String unit, {
    bool allowZero = false,
    bool signed = false,
  }) {
    final n = number(s);
    if (!signed && (q(n) < zero || !allowZero && q(n) == zero)) {
      throw const FormatException('Enter a positive amount');
    }
    return minor(n, unit);
  }

  Future<void> commit(Profile draft, String action, {bool pop = true}) async {
    final proposed = evaluate(draft, c.frozen ?? today(draft.rules));
    if (proposed.gaps
        .difference(report.gaps)
        .any(
          (g) => g.contains('Insufficient') || g.contains('Check excluded'),
        )) {
      throw const FormatException('Check the account balance first');
    }
    if (proposed.corrections.isNotEmpty &&
        proposed.corrections.join() != report.corrections.join() &&
        !await confirm(
          'Proposed correction',
          proposed.corrections.join('\n'),
        )) {
      return;
    }
    await c.save(draft, action);
    if (pop && mounted) close();
  }

  Future<void> editAccount([Account? old, bool card = false]) async {
    var a =
        old ??
        Account(
          id: uid(),
          name: '',
          unit: base,
          kind: card ? 'Card' : 'Bank',
          mode: card ? 'Bill only' : 'Detailed',
        );
    var opening = '', dateOf = date, note = '';
    await page(old?.name ?? t.account, (u) {
      void set(Json values) => u(() => a = a.edit(values));
      return [
        if (old == null) ...[
          select(
            'Type',
            a.kind,
            accountKinds,
            (s) => set({
              'kind': s,
              'unit': metals.contains(s) ? s : base,
              'mode': s == 'Card' ? 'Bill only' : 'Detailed',
            }),
          ),
          if (a.kind == 'Card')
            Wrap(
              spacing: 6,
              children: [
                for (final name in ['PayPay Card', 'Rakuten Card', 'Card'])
                  ActionChip(
                    label: Text(name),
                    onPressed: () => set({'name': name}),
                  ),
              ],
            ),
        ],
        field(
          t.name,
          a.name,
          (s) => a = a.edit({'name': s}),
          key: 'name-${a.kind}-${a.name}',
        ),
        if (old == null && !a.metal)
          field('ISO', a.unit, (s) => a = a.edit({'unit': s.toUpperCase()})),
        if (a.metal)
          field(
            'Fineness / 1000',
            a.purity,
            (s) => a = a.edit({'purity': number(s)}),
            number: true,
          ),
        field(
          'Ownership %',
          a.share,
          (s) => a = a.edit({'share': number(s)}),
          number: true,
        ),
        if (a.kind == 'Card') ...[
          select('Full repayment · no interest', a.mode, [
            'Bill only',
            'Detailed',
          ], (s) => set({'mode': s})),
          field(
            'Due day next month',
            '${a.dueDay}',
            (s) => a = a.edit({'dueDay': int.tryParse(number(s)) ?? 0}),
            number: true,
          ),
          select(
            'Reserve from',
            a.payFrom,
            ['', ...banks.map((a) => a.id)],
            (s) => set({'payFrom': s}),
            display: (s) => s.isEmpty ? 'Any eligible balance' : label(s),
          ),
        ] else if (!a.debt)
          select('Ledger', a.mode, [
            'Detailed',
            'Balance check',
          ], (s) => set({'mode': s})),
        if (old == null && a.kind != 'Card') ...[
          day(t.date, dateOf, (d) => u(() => dateOf = d)),
          field(
            a.metal
                ? 'Weight (g)'
                : a.debt
                ? 'Principal'
                : t.opening,
            opening,
            (s) => opening = s,
            number: true,
          ),
          if (a.kind == 'Assessed cash')
            field('Assessment explanation', note, (s) => note = s),
        ],
        toggle(
          'Exclude from calculation',
          a.excluded,
          (v) => set({'excluded': v}),
        ),
        button(
          t.save,
          () => guard(() async {
            if (a.name.isEmpty ||
                !a.metal && !RegExp(r'^[A-Z]{3}$').hasMatch(a.unit) ||
                q(a.share) <= zero ||
                q(a.share) > q('100') ||
                q(a.purity) <= zero ||
                q(a.purity) > q('1000') ||
                a.dueDay < 1 ||
                a.dueDay > 31 ||
                old == null && a.kind == 'Assessed cash' && note.isEmpty) {
              throw const FormatException('Check account details');
            }
            final draft = p.copy();
            if (old != null) {
              draft.accounts[p.accounts.indexWhere((x) => x.id == a.id)] = a;
            } else {
              draft.accounts.add(a);
              if (opening.isNotEmpty) {
                draft.events.add(
                  Entry(
                    id: uid(),
                    date: dateOf,
                    type: a.debt ? 'Card bill' : 'Opening balance',
                    account: a.id,
                    unit: a.unit,
                    amount: cash(opening, a.unit, allowZero: true),
                    note: note,
                  ),
                );
              }
            }
            await commit(draft, 'Account');
          }),
        ),
      ];
    });
  }

  Future<void> addBill() async {
    if (!active.any((a) => a.debt)) await editAccount(null, true);
    if (active.any((a) => a.debt)) await entry('Card bill');
  }

  Future<void> add() async {
    await page(
      t.entry,
      (_) => [
        group([
          row(
            t.account,
            icon: Icons.add_circle_outline,
            tap: () {
              close();
              editAccount();
            },
          ),
          row(
            t.bill,
            icon: Icons.credit_card,
            tap: () {
              close();
              addBill();
            },
          ),
          row(
            t.quote,
            icon: Icons.price_change_outlined,
            tap: () {
              close();
              quote();
            },
          ),
          row(
            t.pay,
            icon: Icons.receipt_long_outlined,
            tap: () {
              close();
              payment();
            },
          ),
        ]),
        if (active.isNotEmpty) ...[
          pad,
          group([
            for (final type in [
              'Income',
              'Expense',
              'Transfer',
              'Balance check',
              'Card charge',
              'Settlement',
              'Refund',
              'Adjustment',
            ])
              row(
                tr(type),
                tap: () {
                  close();
                  entry(type);
                },
              ),
          ]),
        ],
      ],
      sheet: true,
    );
  }

  Future<void> entry([String type = 'Income', Account? chosen]) async {
    var d = date,
        amount = '',
        note = '',
        received = '',
        fee = '0',
        tags = '',
        period = '',
        ref = '',
        lot = '',
        to = '',
        deduct = true;
    var id = chosen?.id ?? '';
    const cardTypes = [
      'Card charge',
      'Card bill',
      'Unbilled total',
      'Settlement',
      'Refund',
      'External cover',
    ];
    if (active.isEmpty) {
      await editAccount();
      return;
    }
    await page(t.entry, (u) {
      final card = cardTypes.contains(type),
          transfer = type == 'Transfer' || type == 'Exchange',
          settle = type == 'Settlement';
      final candidates = active
          .where(
            (a) => a.debt == card && (!type.startsWith('Metal') || a.metal),
          )
          .toList();
      if (!candidates.any((a) => a.id == id)) {
        id = candidates.firstOrNull?.id ?? '';
      }
      final a = candidates.where((x) => x.id == id).firstOrNull;
      final targets = banks
          .where((b) => b.id != id && (type == 'Exchange' || b.unit == a?.unit))
          .toList();
      if (!targets.any((b) => b.id == to)) to = targets.firstOrNull?.id ?? '';
      final links = report.bills.keys
          .where((k) => k.startsWith('$id/') && report.bills[k]! > zero)
          .map((k) => k.substring(id.length + 1))
          .toList();
      final existing = report.lots.where(
        (l) => l.account == id && l.left > zero,
      );
      Entry make() {
        final unit = a!.unit;
        final n = cash(
          amount,
          unit,
          allowZero: [
            'Balance check',
            'Unbilled total',
            'External cover',
          ].contains(type),
          signed: type == 'Adjustment',
        );
        if (settle) {
          final available = ref.isEmpty
              ? pos.balances[id] ?? zero
              : report.bills['$id/$ref'] ?? zero;
          if (native(n, unit) > available) {
            throw const FormatException(
              'Settlement exceeds outstanding principal',
            );
          }
        }
        if ((transfer || settle) && to.isEmpty) {
          throw const FormatException(
            'Add a compatible destination or bank first',
          );
        }
        if (type == 'Adjustment' && note.isEmpty) {
          throw const FormatException('Add a reason');
        }
        return Entry(
          id: uid(),
          date: d,
          recorded: DateTime.now().toUtc().toIso8601String(),
          type: type,
          amount: n,
          account: id,
          unit: unit,
          to: transfer || settle || type == 'Refund' ? to : '',
          received: transfer
              ? (type == 'Exchange' ? cash(received, p.account(to).unit) : n)
              : '0',
          fee: transfer ? cash(fee, unit, allowZero: true) : '0',
          period: type == 'Card bill' && a.mode == 'Bill only'
              ? (period.isEmpty ? '${d.substring(0, 7)}-01' : period)
              : '',
          link: ref,
          lot: lot,
          note: note,
          tags: tags,
          deduct: deduct,
        );
      }

      Q? preview;
      if (amount.isNotEmpty && a != null) {
        try {
          final draft = p.copy();
          draft.events.add(make());
          preview = evaluate(draft, date).now.balances[id];
        } catch (_) {}
      }
      return [
        select(
          'Type',
          type,
          types.where((s) => s != 'Zakat payment'),
          (s) => u(() {
            type = s;
            ref = '';
            lot = '';
          }),
        ),
        if (a == null)
          button(t.account, () => editAccount(null, card))
        else ...[
          select(
            t.accounts,
            id,
            candidates.map((v) => v.id),
            (s) => u(() {
              id = s;
              ref = '';
              lot = '';
            }),
            display: label,
          ),
          day(
            type == 'Card bill' ? 'Statement period end' : t.date,
            d,
            (s) => u(() => d = s),
          ),
          if (type == 'Card bill' && a.mode == 'Bill only')
            day(
              'Period start',
              period.isEmpty ? '${d.substring(0, 7)}-01' : period,
              (s) => u(() => period = s),
            ),
          if (card && type != 'External cover')
            select(
              'Match principal',
              ref,
              ['', ...links],
              (s) => u(() => ref = s),
              display: (s) => s.isEmpty
                  ? (settle || type == 'Refund'
                        ? 'Oldest outstanding'
                        : d.substring(0, 7))
                  : s,
            ),
          if (transfer || settle || type == 'Refund')
            select(
              settle
                  ? 'Debit from'
                  : type == 'Refund'
                  ? 'Deposit excess to'
                  : 'To',
              to,
              targets.map((b) => b.id),
              (s) => u(() => to = s),
              display: (s) => s.isEmpty ? 'Add another account' : label(s),
            ),
          field(
            '${t.amount} · ${a.unit}',
            amount,
            (s) => u(() => amount = s),
            number: true,
          ),
          if (type == 'Exchange' && to.isNotEmpty)
            field(
              'Received · ${p.account(to).unit}',
              received,
              (s) => u(() => received = s),
              number: true,
            ),
          if (transfer)
            field(
              'Fee · ${a.unit}',
              fee,
              (s) => u(() => fee = s),
              number: true,
            ),
          if (type == 'Expense' || transfer)
            select(
              'Spend from',
              lot,
              ['', ...existing.map((l) => l.origin)],
              (s) => u(() => lot = s),
              display: (s) => s.isEmpty
                  ? rules.order
                  : existing.firstWhere((l) => l.origin == s).acquired,
            ),
          if (card && rules.debt == 'Itemised')
            toggle('Qualifying principal', deduct, (v) => u(() => deduct = v)),
          if (type == 'External cover')
            hint(
              'Only use other assets outside this ledger. Assign each amount to one bill account.',
            ),
          if (type == 'Balance check')
            hint(
              'Closing balance only. Explain the difference to classify it as an adjustment, or leave the note empty to flag it.',
            ),
          field(t.note, note, (s) => note = s),
          field('Tags', tags, (s) => tags = s),
          hint(
            '${money(pos.balances[id] ?? zero, a.unit)}  →  ${money(preview, a.unit)}',
          ),
          button(
            t.save,
            () => guard(() async {
              final e = make();
              if (e.period.isNotEmpty && before(d, e.period)) {
                throw const FormatException('Check statement dates');
              }
              final draft = p.copy();
              draft.events.add(e);
              await commit(draft, type);
            }),
          ),
        ],
      ];
    });
  }

  Future<void> quote([String? asset, String? initialDate]) async {
    var unit = asset ?? (rules.basis == 'Lower' ? 'Gold' : rules.basis),
        value = '',
        source = 'Manual',
        d = initialDate ?? date,
        reverse = false;
    await page(
      t.quote,
      (u) => [
        select(
          'Instrument',
          unit,
          [
            'Gold',
            'Silver',
            'Authority',
            ...p.accounts.map((a) => a.unit).where((s) => s != base),
            'Other FX',
          ],
          (s) => u(() {
            unit = s;
            reverse = false;
          }),
        ),
        if (unit == 'Other FX' || !metals.contains(unit) && unit != 'Authority')
          field(
            'Currency',
            unit == 'Other FX' ? '' : unit,
            (s) => unit = s.toUpperCase(),
          ),
        day(t.date, d, (s) => u(() => d = s)),
        if (metals.contains(unit))
          hint('1 g pure · ${rules.quoteType}')
        else if (unit != 'Authority')
          toggle('Reverse quote', reverse, (v) => u(() => reverse = v)),
        field(
          reverse ? '1 $base = … $unit' : '1 $unit = … $base',
          value,
          (s) => value = s,
          number: true,
        ),
        field(t.source, source, (s) => source = s),
        button(
          t.save,
          () => guard(() async {
            if (q(number(value)) <= zero ||
                source.isEmpty ||
                unit == base ||
                !metals.contains(unit) &&
                    unit != 'Authority' &&
                    unit.length != 3) {
              throw const FormatException('Check price and units');
            }
            final draft = p.copy();
            draft.prices.add(
              Quote(
                id: uid(),
                date: d,
                asset: unit,
                base: base,
                value: reverse ? '1' : number(value),
                divisor: reverse ? number(value) : '1',
                source: source,
                zone: rules.zone,
                kind: rules.quoteType,
              ),
            );
            await commit(draft, 'Quote');
          }),
        ),
        if (!metals.contains(unit) && unit != 'Authority')
          link(
            'Fetch ECB reference',
            () => guard(() async {
              final x = await ecb(unit, d, rules);
              final draft = p.copy();
              if (!draft.quotes.any(
                (a) =>
                    a.source == x.source &&
                    a.date == x.date &&
                    a.asset == x.asset &&
                    a.base == x.base,
              )) {
                // A removed reference keeps its ID in the undo history.
                draft.prices.add(
                  draft.prices.any((a) => a.id == x.id)
                      ? x.edit({'id': '${x.id}-${uid()}'})
                      : x,
                );
              }
              await commit(draft, 'ECB');
            }),
          ),
      ],
      sheet: true,
    );
  }

  Future<void> payment([Assessment? target]) async {
    var d = date,
        id = '',
        amount = '',
        note = '',
        alias = '',
        unit = target?.base ?? base,
        rate = '',
        debit = '';
    final request = uid(), revision = c.revision;
    var allocation = target?.id ?? '';
    final open = report.assessments
        .where((a) => report.balance(a) > zero)
        .toList();
    await page(t.pay, (u) {
      final a = open.where((a) => a.id == allocation).firstOrNull;
      final fx = a != null && a.base != unit;
      final debits = p.active.where(
        (e) =>
            e.type == 'Expense' &&
            e.account == id &&
            e.date == d &&
            !p.active.any((x) => x.tags == e.id),
      );
      Q? credit;
      try {
        credit = q(number(amount)) * (fx ? q(number(rate)) : one);
      } catch (_) {}
      return [
        hint(t.record),
        day(
          t.date,
          d,
          (s) => u(() {
            d = s;
            debit = '';
          }),
        ),
        select(
          t.source,
          id,
          ['', ...banks.map((x) => x.id)],
          (s) => u(() {
            id = s;
            unit = s.isEmpty ? base : p.account(id).unit;
            debit = '';
          }),
          display: label,
        ),
        if (debits.isNotEmpty)
          select(
            'Existing bank debit',
            debit,
            ['', ...debits.map((e) => e.id)],
            (s) => u(() {
              debit = s;
              if (s.isNotEmpty) {
                amount = compact(
                  native(debits.firstWhere((e) => e.id == s).amount, unit),
                );
              }
            }),
            display: (s) => s.isEmpty
                ? 'Create movement'
                : money(
                    native(debits.firstWhere((e) => e.id == s).amount, unit),
                    unit,
                  ),
          ),
        if (id.isEmpty)
          field('ISO', unit, (s) => u(() => unit = s.toUpperCase())),
        field(
          '${t.amount} · $unit',
          amount,
          (s) => u(() => amount = s),
          number: true,
          key: 'payment-$debit',
        ),
        select(
          'Assessment',
          allocation,
          ['', ...open.map((a) => a.id)],
          (s) => u(() => allocation = s),
          display: (s) => s.isEmpty
              ? tr('Unallocated')
              : open.firstWhere((a) => a.id == s).date,
        ),
        if (fx)
          field(
            'Payment day · 1 $unit in ${a.base}',
            rate,
            (s) => u(() => rate = s),
            number: true,
          ),
        if (a != null && credit != null)
          hint(
            'Credit ${money(minQ(credit, report.balance(a)), a.base)} · Unallocated ${money(positive(credit - report.balance(a)), a.base)}',
          ),
        field('Recipient alias', alias, (s) => alias = s),
        field(t.note, note, (s) => note = s),
        button(
          t.pay,
          () => guard(() async {
            final raw = cash(amount, unit);
            if (unit.length != 3 ||
                credit == null ||
                credit <= zero ||
                debit.isNotEmpty &&
                    debits.firstWhere((e) => e.id == debit).amount != raw) {
              throw const FormatException('Check payment and debit');
            }
            final event = Entry(
              id: request,
              date: d,
              type: 'Zakat payment',
              account: id,
              unit: unit,
              amount: raw,
              source: debit.isNotEmpty
                  ? 'Linked'
                  : id.isEmpty
                  ? 'External'
                  : 'Bank',
              tags: debit,
              note: '$alias $note'.trim(),
              link: allocation,
              credit: a == null
                  ? '0'
                  : compact(minQ(credit, report.balance(a))),
              received: fx ? number(rate) : '1',
            );
            await c.payment(event, revision);
            if (mounted) close();
          }),
        ),
      ];
    });
  }

  Future<bool> undo(String id) async {
    if (!await confirm(
      t.undo,
      'Keep the original in the audit log and reverse its effect?',
      action: t.undo,
    )) {
      return false;
    }
    final draft = p.copy();
    draft.events.add(Entry(id: uid(), date: date, type: 'Undo', link: id));
    final imported = p.active
        .where((e) => e.batch == id)
        .map((e) => e.account)
        .toSet();
    draft.accounts.removeWhere(
      (a) =>
          a.id.startsWith('csv-') &&
          imported.contains(a.id) &&
          draft.locked.isEmpty &&
          !draft.active.any((e) => e.account == a.id || e.to == a.id),
    );
    final before = c.revision;
    await commit(draft, 'Undo', pop: false);
    return c.revision != before;
  }

  Q unallocated(Entry e) {
    final received = native(e.amount, e.unit);
    if (e.link.isNotEmpty &&
        p.locked.any((a) => a.id == e.link && a.base != e.unit)) {
      return zero;
    }
    return positive(
      received -
          q(e.credit) -
          p.active
              .where((x) => x.type == 'Allocate' && x.tags == e.id)
              .fold(zero, (s, x) => s + q(x.credit)),
    );
  }

  Future<void> history() => page(
    t.history,
    (_) => [
      hint(t.record),
      for (final s in report.corrections)
        hint(p.masked ? t.needs : s, warn: true),
      button(t.pay, payment, Icons.add),
      for (final a in report.assessments.reversed)
        row(
          a.date,
          sub: report.balance(a) == zero
              ? t.paid
              : '${t.remaining} · ${money(report.balance(a), a.base)}',
          value: money(q(a.amount), a.base),
          tap: () => receipt(a),
        ),
      if (!p.active.any((e) => e.type == 'Zakat payment')) hint(t.empty),
      for (final e in p.active.reversed.where((e) => e.type == 'Zakat payment'))
        row(
          e.date,
          sub: '${e.source} · ${e.link.isEmpty ? "Unallocated" : e.link}',
          value: money(native(e.amount, e.unit), e.unit),
          tap: () => page(
            t.history,
            (_) => [
              hint(t.record),
              heading(money(native(e.amount, e.unit), e.unit)),
              hint('${e.date} · ${e.source} · ${e.note}'),
              if (e.link.isNotEmpty)
                hint(
                  '${e.link} · FX ${e.received} · credit ${p.masked ? "••••" : e.credit}',
                ),
              for (final split in p.active.where(
                (x) => x.type == 'Allocate' && x.tags == e.id,
              ))
                row(
                  split.link,
                  value: money(q(split.credit), e.unit),
                  tap: () => guard(() => undo(split.id)),
                ),
              if (unallocated(e) > zero)
                hint('Unallocated · ${money(unallocated(e), e.unit)}'),
              if (unallocated(e) > zero)
                for (final a in report.assessments.where(
                  (a) =>
                      a.base == e.unit &&
                      report.balance(a) > zero &&
                      !before(e.date, a.date),
                ))
                  link(
                    'Allocate to ${a.date}',
                    () => guard(() async {
                      final draft = p.copy();
                      draft.events.add(
                        Entry(
                          id: uid(),
                          type: 'Allocate',
                          date: date,
                          link: a.id,
                          tags: e.id,
                          credit: compact(
                            minQ(report.balance(a), unallocated(e)),
                          ),
                        ),
                      );
                      await commit(draft, 'Allocate');
                    }),
                  ),
              link(
                t.undo,
                () => guard(() async {
                  if (await undo(e.id) && mounted) close();
                }),
              ),
            ],
            sheet: true,
          ),
        ),
    ],
  );
}
