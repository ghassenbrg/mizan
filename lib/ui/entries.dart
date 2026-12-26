part of 'shell.dart';

extension _Entries on _Shell {
  List<Account> get active =>
      p.accounts.where((a) => a.archived.isEmpty).toList();
  List<Account> get banks => active.where((a) => !a.debt && !a.metal).toList();
  String label(String id) =>
      p.accounts.where((a) => a.id == id).firstOrNull?.name ?? tr('External');
  String number(String s, [String unit = '']) => typed(s, p.lang, unit);

  /// A bill key, a month or a day, written for the reader.
  String when(String s) {
    if (s.startsWith('period-')) s = s.substring(7);
    if (s == 'unbilled') return tr('Not billed yet');
    if (RegExp(r'^\d{4}-\d\d$').hasMatch(s)) {
      return DateFormat.yMMM(p.lang).format(civil('$s-01'));
    }
    return RegExp(r'^\d{4}-\d\d-\d\d$').hasMatch(s) ? short(s) : s;
  }

  String modeName(String mode) => tr(switch (mode) {
    'Bill only' => 'Monthly bill total',
    'Balance check' => 'Balance only',
    _ => 'Every transaction',
  });
  String kindHelp(String kind) => switch (kind) {
    'Bank' => 'A bank account that holds your money.',
    'Cash' => 'Notes and coins you keep.',
    'E-wallet' => 'A payment app or prepaid balance.',
    'Gold' || 'Silver' => 'Metal you own as savings, measured by weight.',
    'Card' => 'A credit card you pay off. Its unpaid bill counts as a debt.',
    'Liability' => 'Money you owe, such as a loan.',
    _ =>
      'Anything else of value that you price yourself, such as money owed to you.',
  };
  String typeHelp(String type) => switch (type) {
    'Opening balance' => 'What the account held when you started tracking it.',
    'Income' => 'Money you earned, such as a salary.',
    'Bonus' => 'A one-off payment from work.',
    'Gift' => 'Money someone gave you.',
    'Expense' => 'Money you spent or withdrew.',
    'Transfer' => 'Money moved between two of your accounts.',
    'Exchange' => 'Money changed from one currency to another.',
    'Balance check' => 'The balance the account shows today.',
    'Card charge' => 'A purchase made with the card.',
    'Card bill' => 'The total of one card statement.',
    'Unbilled total' => 'Card spending that is not on a statement yet.',
    'Settlement' => 'A card bill paid from your bank account.',
    'Refund' => 'Money returned to the card.',
    'Interest' => 'Bank interest received. It is kept out of your zakat.',
    'Dispose interest' => 'Interest you gave away. It does not count as zakat.',
    'Exclusion' => 'Money in this account that is not yours to give zakat on.',
    'Metal purchase' => 'Gold or silver you bought, by weight.',
    'Metal sale' => 'Gold or silver you sold, by weight.',
    'Adjustment' => 'A correction, with a note that explains it.',
    'External cover' => 'Other assets, outside Mizan, that cover a card debt.',
    _ => '',
  };
  String cash(
    String s,
    String unit, {
    bool allowZero = false,
    bool signed = false,
  }) {
    final n = number(s, unit);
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
      throw const FormatException(
        'This is more than the account holds. Check the amount and the date.',
      );
    }
    if (proposed.corrections.isNotEmpty &&
        proposed.corrections.join() != report.corrections.join() &&
        !await confirm(
          'This changes a past calculation',
          proposed.corrections.map(issue).join('\n'),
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
              // Keep a currency the user already chose.
              'unit': metals.contains(s)
                  ? s
                  : metals.contains(a.unit)
                  ? base
                  : a.unit,
              'mode': s == 'Card' ? 'Bill only' : 'Detailed',
            }),
          ),
          hint(kindHelp(a.kind)),
          if (a.kind == 'Card' && base == 'JPY')
            Wrap(
              spacing: 6,
              children: [
                for (final name in ['PayPay Card', 'Rakuten Card'])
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
        if (old == null && !a.metal) ...[
          small,
          group([
            row(
              'Currency',
              value: currencyName(a.unit),
              icon: Icons.payments_outlined,
              tap: () async {
                final v = await chooseCurrency(a.unit);
                if (v != null) set({'unit': v});
              },
            ),
          ]),
          small,
        ],
        if (a.metal)
          field(
            'Purity (parts per 1000)',
            a.purity,
            (s) => a = a.edit({'purity': number(s)}),
            number: true,
            help: '999.9 for fine bars, 916 for 22 carat, 750 for 18 carat.',
          ),
        if (a.kind == 'Card') ...[
          field(
            'Payment day of the month',
            '${a.dueDay}',
            (s) => a = a.edit({'dueDay': int.tryParse(number(s)) ?? 0}),
            number: true,
          ),
          select(
            'Paid from',
            a.payFrom,
            ['', ...banks.map((a) => a.id)],
            (s) => set({'payFrom': s}),
            display: (s) => s.isEmpty ? tr('Any account') : label(s),
          ),
        ],
        if (old == null && a.kind != 'Card') ...[
          day(t.date, dateOf, (d) => u(() => dateOf = d)),
          field(
            a.metal
                ? 'Weight in grams'
                : a.debt
                ? 'Amount you owe'
                : t.opening,
            opening,
            (s) => opening = s,
            number: true,
          ),
          if (a.kind == 'Liability')
            hint(
              'For a long-term loan, enter only the payments due within the next lunar year.',
            ),
          if (a.kind == 'Assessed cash')
            field('How this value was worked out', note, (s) => note = s),
        ],
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            title: Text(tr('More options')),
            tilePadding: const EdgeInsets.symmetric(horizontal: 8),
            childrenPadding: EdgeInsets.zero,
            children: [
              field(
                'Your share %',
                a.share,
                (s) => a = a.edit({'share': number(s)}),
                number: true,
                help: 'Use 100 unless you share this account with someone.',
              ),
              if (!a.debt || a.kind == 'Card')
                select(
                  'How you keep it up to date',
                  a.mode,
                  a.kind == 'Card'
                      ? const ['Bill only', 'Detailed']
                      : const ['Detailed', 'Balance check'],
                  (s) => set({'mode': s}),
                  display: modeName,
                ),
              toggle(
                'Leave out of zakat',
                a.excluded,
                (v) => set({'excluded': v}),
                sub: 'For money that is not yours to give zakat on.',
              ),
            ],
          ),
        ),
        button(
          t.save,
          () => guard(() async {
            if (a.name.isEmpty) {
              throw const FormatException('Enter an account name');
            }
            if (!a.metal && !RegExp(r'^[A-Z]{3}$').hasMatch(a.unit)) {
              throw const FormatException('Choose a currency');
            }
            if (q(a.share) <= zero || q(a.share) > q('100')) {
              throw const FormatException(
                'Your share must be between 0 and 100',
              );
            }
            if (q(a.purity) <= zero || q(a.purity) > q('1000')) {
              throw const FormatException('Purity must be between 0 and 1000');
            }
            if (a.dueDay < 1 || a.dueDay > 31) {
              throw const FormatException(
                'The payment day must be between 1 and 31',
              );
            }
            if (old == null && a.kind == 'Assessed cash' && note.isEmpty) {
              throw const FormatException(
                'Explain how this value was worked out',
              );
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
        deduct = true,
        dated = false;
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
      // A statement is usually typed in after it closed, so start from the
      // one due next rather than from today.
      if (!dated) {
        d = type == 'Card bill' && a != null ? statementEnd(date, a) : date;
      }
      final targets = banks
          .where((b) => b.id != id && (type == 'Exchange' || b.unit == a?.unit))
          .toList();
      // A bill can also be matched to a debit the bank account already shows.
      const recorded = '-';
      if (!(settle && to == recorded) && !targets.any((b) => b.id == to)) {
        to = targets.firstOrNull?.id ?? (settle ? recorded : '');
      }
      final links = report.bills.keys
          .where((k) => k.startsWith('$id/') && report.bills[k]! > zero)
          .map((k) => k.substring(id.length + 1))
          .where((k) => k != 'unbilled')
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
            throw const FormatException('This is more than the unpaid bill');
          }
        }
        if ((transfer || settle) && to.isEmpty) {
          throw const FormatException(
            'Add another account in the same currency first',
          );
        }
        if (type == 'Adjustment' && note.isEmpty) {
          throw const FormatException(
            'Add a note that explains this adjustment',
          );
        }
        return Entry(
          id: uid(),
          date: d,
          recorded: DateTime.now().toUtc().toIso8601String(),
          type: type,
          amount: n,
          account: id,
          unit: unit,
          to: (transfer || settle || type == 'Refund') && to != recorded
              ? to
              : '',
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
        if (typeHelp(type).isNotEmpty) hint(typeHelp(type)),
        if (a == null)
          button(t.account, () => editAccount(null, card))
        else ...[
          select(
            'Account',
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
            (s) => u(() {
              d = s;
              dated = true;
            }),
          ),
          if (type == 'Card bill' && a.mode == 'Bill only')
            day(
              'Period start',
              period.isEmpty ? '${d.substring(0, 7)}-01' : period,
              (s) => u(() => period = s),
            ),
          if (a.kind == 'Card' &&
              !['External cover', 'Unbilled total'].contains(type))
            select(
              'Which bill',
              ref,
              ['', ...links],
              (s) => u(() => ref = s),
              display: (s) => s.isEmpty
                  ? (settle || type == 'Refund'
                        ? tr('Oldest unpaid bill')
                        : when(d.substring(0, 7)))
                  : when(s),
            ),
          if (transfer || settle || type == 'Refund')
            select(
              settle
                  ? 'Debit from'
                  : type == 'Refund'
                  ? 'Put any extra into'
                  : 'To',
              to,
              [...targets.map((b) => b.id), if (settle) recorded],
              (s) => u(() => to = s),
              display: (s) => s == recorded
                  ? tr('Already recorded in my bank entries')
                  : s.isEmpty
                  ? tr('Add another account')
                  : label(s),
            ),
          field(
            '${t.amount} · ${a.unit}',
            amount,
            (s) => u(() => amount = s),
            number: true,
            signed: type == 'Adjustment',
          ),
          if (type == 'Exchange' && to.isNotEmpty)
            field(
              tr('Amount received · {0}', [p.account(to).unit]),
              received,
              (s) => u(() => received = s),
              number: true,
            ),
          if (transfer)
            field(
              tr('Fee · {0}', [a.unit]),
              fee,
              (s) => u(() => fee = s),
              number: true,
            ),
          if (type == 'Expense' || transfer)
            select(
              'Use savings from',
              lot,
              ['', ...existing.map((l) => l.origin)],
              (s) => u(() => lot = s),
              display: (s) => s.isEmpty
                  ? tr('Automatic · {0}', [tr(rules.order)])
                  : short(existing.firstWhere((l) => l.origin == s).acquired),
            ),
          if (card && rules.debt == 'Itemised')
            toggle(
              'Deduct this debt when working out zakat',
              deduct,
              (v) => u(() => deduct = v),
            ),
          if (type == 'External cover')
            hint(
              'Enter only assets that are not recorded in Mizan. Count each one against a single card.',
            ),
          if (type == 'Balance check')
            hint(
              'Enter the balance the account shows now. If it differs from Mizan, add a note to explain why, or leave the note empty to review it later.',
            ),
          field(t.note, note, (s) => note = s),
          if (preview != null)
            hint(
              tr('Balance {0} → {1}', [
                money(pos.balances[id] ?? zero, a.unit),
                money(preview, a.unit),
              ]),
            ),
          button(
            t.save,
            () => guard(() async {
              final e = make();
              if (e.period.isNotEmpty && before(d, e.period)) {
                throw const FormatException(
                  'The period must start before the statement date',
                );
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
        source = '',
        d = initialDate ?? date,
        reverse = false;
    final foreign = {
      for (final a in p.accounts)
        if (!a.metal && a.unit != base) a.unit,
    };
    await page(t.quote, (u) {
      final currency = !metals.contains(unit) && unit != 'Authority';
      return [
        select(
          'Price of',
          currency && !foreign.contains(unit) ? 'Other FX' : unit,
          ['Gold', 'Silver', 'Authority', ...foreign, 'Other FX'],
          (s) => u(() {
            unit = s;
            reverse = false;
          }),
          display: (s) => switch (s) {
            'Authority' => tr('A published nisab amount'),
            'Other FX' => tr('Another currency'),
            _ => tr(s),
          },
        ),
        if (currency && !foreign.contains(unit)) ...[
          small,
          group([
            row(
              'Currency',
              value: unit == 'Other FX' ? '—' : currencyName(unit),
              icon: Icons.payments_outlined,
              tap: () async {
                final v = await chooseCurrency(unit == 'Other FX' ? '' : unit);
                if (v != null && v.isNotEmpty) u(() => unit = v);
              },
            ),
          ]),
          small,
        ],
        day(t.date, d, (s) => u(() => d = s)),
        if (metals.contains(unit))
          hint(
            tr('Enter the price of 1 gram of pure metal ({0}).', [
              tr(rules.quoteType),
            ]),
          )
        else if (unit == 'Authority')
          hint('Enter the nisab amount announced by an authority you follow.')
        else
          toggle(
            'Enter it the other way round',
            reverse,
            (v) => u(() => reverse = v),
          ),
        field(
          metals.contains(unit)
              ? ltr('1 g = … $base')
              : unit == 'Authority'
              ? tr('Nisab amount · {0}', [base])
              : ltr(reverse ? '1 $base = … $unit' : '1 $unit = … $base'),
          value,
          (s) => value = s,
          number: true,
          key: 'price-$unit-$reverse',
        ),
        field(
          'Where this price comes from',
          source,
          (s) => source = s,
          help: 'Optional. For example your bank or a bullion dealer.',
        ),
        button(
          t.save,
          () => guard(() async {
            if (currency && (unit.length != 3 || unit == base)) {
              throw const FormatException('Choose the other currency');
            }
            if (q(number(value)) <= zero) {
              throw const FormatException('Enter a price above zero');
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
                source: source.isEmpty ? 'Manual' : source,
                zone: rules.zone,
                kind: rules.quoteType,
              ),
            );
            await commit(draft, 'Quote');
          }),
        ),
        if (currency && unit.length == 3)
          if (ecbCurrencies.contains(unit) && ecbCurrencies.contains(base))
            link(
              'Get the ECB reference rate',
              () => guard(() async {
                final x = await wait(ecb(unit, d, rules));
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
                toast(
                  tr('Saved: {0} · ECB, {1}', [
                    ltr(
                      '1 $unit = ${compact(rounded(q(x.value) / q(x.divisor), 'Gold'))} $base',
                    ),
                    short(x.date),
                  ]),
                );
              }),
            )
          else
            hint(
              tr(
                'The European Central Bank does not publish a rate for {0}. Enter the rate yourself.',
                [ecbCurrencies.contains(unit) ? base : unit],
              ),
            ),
      ];
    }, sheet: true);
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
    final open = report.assessments
        .where((a) => report.balance(a) > zero)
        .toList();
    // Start with the oldest zakat still unpaid.
    var allocation =
        target?.id ?? open.where((a) => a.base == base).firstOrNull?.id ?? '';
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
          'Paid from',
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
            'Already recorded as an expense?',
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
                ? tr('No, record it now')
                : money(
                    native(debits.firstWhere((e) => e.id == s).amount, unit),
                    unit,
                  ),
          ),
        if (id.isEmpty) ...[
          small,
          group([
            row(
              'Currency',
              value: currencyName(unit),
              icon: Icons.payments_outlined,
              tap: () async {
                final v = await chooseCurrency(unit);
                if (v != null) u(() => unit = v);
              },
            ),
          ]),
          small,
        ],
        field(
          '${t.amount} · $unit',
          amount,
          (s) => u(() => amount = s),
          number: true,
          key: 'payment-$debit',
        ),
        select(
          'Counts towards',
          allocation,
          ['', ...open.map((a) => a.id)],
          (s) => u(() => allocation = s),
          display: (s) => s.isEmpty
              ? tr('Unallocated')
              : tr('Zakat due {0}', [
                  short(open.firstWhere((a) => a.id == s).date),
                ]),
        ),
        if (fx)
          field(
            tr('Value of 1 {0} in {1} that day', [unit, a.base]),
            rate,
            (s) => u(() => rate = s),
            number: true,
          ),
        if (a != null && credit != null)
          hint(
            tr('{0} counts towards this zakat. {1} stays unassigned.', [
              money(minQ(credit, report.balance(a)), a.base),
              money(positive(credit - report.balance(a)), a.base),
            ]),
          ),
        field('Paid to (optional)', alias, (s) => alias = s),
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
              throw const FormatException(
                'Check the amount. It must match the expense you selected.',
              );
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
      'Remove this entry?',
      tr(
        'Its effect on your balances is reversed. The original stays in the audit log.',
      ),
      action: 'Remove',
      danger: true,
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
    // A card must not keep pointing at an account that is gone.
    draft.accounts = [
      for (final a in draft.accounts)
        a.payFrom.isEmpty || draft.accounts.any((b) => b.id == a.payFrom)
            ? a
            : a.edit({'payFrom': ''}),
    ];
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
        hint(p.masked ? t.needs : issue(s), warn: true),
      button(t.pay, payment, Icons.add),
      for (final a in report.assessments.reversed)
        row(
          short(a.date),
          sub: report.balance(a) == zero
              ? t.paid
              : '${t.remaining} · ${money(report.balance(a), a.base)}',
          value: money(q(a.amount), a.base),
          tap: () => receipt(a),
        ),
      if (!p.active.any((e) => e.type == 'Zakat payment')) hint(t.empty),
      for (final e in p.active.reversed.where((e) => e.type == 'Zakat payment'))
        row(
          short(e.date),
          sub:
              '${tr(e.source)} · ${e.link.isEmpty ? tr("Unallocated") : when(e.link)}',
          value: money(native(e.amount, e.unit), e.unit),
          tap: () => page(
            t.history,
            (_) => [
              hint(t.record),
              heading(money(native(e.amount, e.unit), e.unit)),
              hint(
                [
                  short(e.date),
                  tr(e.source),
                  e.note,
                ].where((s) => s.isNotEmpty).join(' · '),
              ),
              if (e.link.isNotEmpty)
                hint(
                  tr('Counts towards the zakat due {0}', [when(e.link)]) +
                      (e.received == '1'
                          ? ''
                          : ' · ${tr("rate {0}", [ltr(e.received)])}'),
                ),
              for (final split in p.active.where(
                (x) => x.type == 'Allocate' && x.tags == e.id,
              ))
                row(
                  when(split.link),
                  value: money(q(split.credit), e.unit),
                  trailing: Icons.delete_outline,
                  tap: () => guard(() => undo(split.id)),
                ),
              if (unallocated(e) > zero)
                hint(
                  tr('Not assigned yet · {0}', [money(unallocated(e), e.unit)]),
                ),
              if (unallocated(e) > zero)
                for (final a in report.assessments.where(
                  (a) =>
                      a.base == e.unit &&
                      report.balance(a) > zero &&
                      !before(e.date, a.date),
                ))
                  link(
                    tr('Count towards the zakat due {0}', [short(a.date)]),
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
                danger: true,
              ),
            ],
            sheet: true,
          ),
        ),
    ],
  );
}
