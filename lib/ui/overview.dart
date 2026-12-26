part of 'shell.dart';

extension _Overview on _Shell {
  Widget stack(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );
  Widget hero(String status, String amount, String detail, VoidCallback tap) {
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: tap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: CustomPaint(
            painter: _Sky(Directionality.of(context) == TextDirection.rtl),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 52),
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.38,
                ),
                child: stack([
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 70),
                    child: Text(
                      status,
                      style: const TextStyle(
                        color: mint,
                        fontWeight: FontWeight.w500,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  small,
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 32),
                    child: Text(
                      amount,
                      style: TextStyle(
                        fontSize: amount.length > 15 ? 29 : 37,
                        height: 1.22,
                        letterSpacing: -1,
                        fontWeight: FontWeight.w600,
                        fontFeatures: figures,
                      ),
                    ),
                  ),
                  pad,
                  Row(
                    children: [
                      Expanded(child: Text(detail)),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget home() {
    final due = report.assessments
        .where((a) => report.balance(a) > zero)
        .firstOrNull;
    final next = report.next,
        missing = report.gaps.isNotEmpty || pos.missing.isNotEmpty;
    final empty = p.accounts.isEmpty;
    final status = due != null
        ? report.paid(due) > zero
              ? t.remaining
              : t.due
        : empty
        ? t.welcome
        : missing
        ? t.needs
        : !pos.met
        ? t.below
        : t.forecast;
    final main = due != null
        ? money(report.outstanding(due.base), due.base)
        : empty
        ? t.account
        : pos.threshold == null
        ? rules.basis == 'Gold'
              ? t.gold
              : t.quote
        : pos.missing.isNotEmpty
        ? t.prices
        : next == null
        ? pos.met
              ? t.review
              : money(pos.margin)
        : money(report.reviews[next]);
    final detail = due != null
        ? both(due.date)
        : empty
        ? t.intro
        : missing
        ? (pos.missing.firstOrNull ?? (p.masked ? t.needs : report.gaps.first))
        : next == null
        ? t.review
        : '${t.today}\n${both(next)}';
    final d = next == null ? null : hijri(next, rules),
        now = hijri(date, rules);
    final months = d == null
        ? 0
        : (12 -
                  ((d.hYear - now.hYear) * 12 +
                      d.hMonth -
                      now.hMonth +
                      (d.hDay > now.hDay ? 1 : 0)))
              .clamp(0, 12);
    return stack([
      hero(
        status,
        main,
        detail,
        () => due != null
            ? receipt(due)
            : empty
            ? editAccount()
            : missing
            ? resolve()
            : receipt(),
      ),
      pad,
      Row(
        children: [
          Expanded(child: button(t.entry, add, Icons.add)),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () => due != null
                  ? payment(due)
                  : empty
                  ? editAccount()
                  : missing
                  ? resolve()
                  : receipt(),
              child: Text(
                due == null ? t.review : t.pay,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
      if (report.corrections.isNotEmpty)
        row(
          'Proposed correction',
          icon: Icons.warning_amber_rounded,
          tap: history,
        ),
      heading(t.year),
      group([
        InkWell(
          onTap: why,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: stack([
              Row(
                children: [
                  Expanded(
                    child: Text(
                      next == null ? status : '$months / 12 · Hijri',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, color: accent, size: 20),
                ],
              ),
              pad,
              Row(
                children: [
                  for (int i = 0; i < 12; i++)
                    Expanded(
                      child: Container(
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: i < months ? accent : colors.outlineVariant,
                        ),
                      ),
                    ),
                ],
              ),
              small,
              hint(
                next == null
                    ? t.why
                    : '${missing
                          ? t.needs
                          : report.reviews.length > 1
                          ? "Next of ${report.reviews.length} reviews"
                          : t.calendar}\n${both(next)}',
              ),
            ]),
          ),
        ),
      ]),
      ...summary(),
      heading(t.monthly),
      group([
        if (missing)
          row(
            t.needs,
            icon: Icons.error_outline,
            sub: p.masked ? null : report.gaps.firstOrNull,
            tap: resolve,
          ),
        row(
          t.monthly,
          icon: Icons.fact_check_outlined,
          sub: date.substring(0, 7),
          tap: checkIn,
        ),
        row(t.history, icon: Icons.receipt_long_outlined, tap: history),
        if (next != null && pos.missing.isEmpty)
          row(
            t.forecast,
            sub: t.today,
            value: money(report.reviews[next]),
            tap: why,
          ),
      ]),
      if (c.id == 'demo') link('Leave demo', () => guard(() => c.open())),
    ]);
  }

  List<Widget> summary() => [
    heading(t.summary),
    group([
      for (final (label, x, icon) in [
        (t.assets, pos.assets, Icons.account_balance_outlined),
        (t.debts, pos.debt, Icons.credit_card_rounded),
        (t.net, pos.net, Icons.wallet_outlined),
        (t.nisab, pos.threshold, Icons.flag_outlined),
        (t.margin, pos.margin, Icons.swap_vert_rounded),
      ])
        row(
          label,
          value: money(pos.missing.isNotEmpty && label != t.nisab ? null : x),
          icon: icon,
          tap: () => dayPage(date),
        ),
    ]),
    hint('$date  ·  $school'),
  ];
  Future<void> resolve() async {
    if (pos.missing.isNotEmpty) {
      await quote(pos.missing.first.split(' ').first);
      return;
    }
    await page(
      t.needs,
      (_) => [
        for (final g in report.gaps) ...[
          hint(
            p.masked
                ? g.replaceAll(RegExp(r'[-+]?\d+(?:\.\d+)? [A-Z]{3}\b'), '••••')
                : g,
            warn: true,
          ),
          if (g.contains(' / ') || g.contains('stale since'))
            link(
              t.quote,
              () =>
                  quote(g.split(' · ')[1].split(' ').first, g.substring(0, 10)),
            ),
          if (g.contains('interruption'))
            for (final decision in ['Restart', 'Keep'])
              link(
                '$decision · ${g.substring(0, 10)}',
                () => guard(() async {
                  final draft = p.copy();
                  draft.events.add(
                    Entry(
                      id: uid(),
                      date: g.substring(0, 10),
                      type: 'Decision',
                      note: decision,
                    ),
                  );
                  await commit(draft, 'Crossing');
                }),
              ),
          if (g.contains('day 29'))
            link(
              'Confirm local day',
              () => guard(() async {
                final d = g.substring(0, 10);
                final draft = p.copy();
                draft.events.add(
                  Entry(
                    id: uid(),
                    date: date,
                    type: 'Confirm',
                    period: d,
                    until: d,
                    note: 'Day 29',
                  ),
                );
                await commit(draft, 'Day 29');
              }),
            ),
        ],
        if (pos.margin != null && pos.met)
          hint(
            'More than ${money(pos.margin)} of additional deductible spending could change eligibility.',
          ),
        button(t.entry, add),
        link(t.prices, prices),
        link(t.monthly, checkIn),
        link(t.when, editRules),
      ],
    );
  }

  Future<void> why() => page(
    t.why,
    (_) => [
      heading(t.year),
      hint('${rules.calendar} · ${rules.adjustment} d · ${rules.zone}'),
      if (report.start.isNotEmpty)
        row(
          rules.anchor.isEmpty ? 'Qualifying start' : 'Locked anniversary',
          sub: both(report.start),
        ),
      for (final d in report.breaks)
        row('Restart', sub: both(d), tap: () => dayPage(d)),
      for (final e in p.active.where(
        (e) => ['Decision', 'Confirm', 'Local date'].contains(e.type),
      ))
        row(e.type, sub: '${e.date} · ${e.note}'),
      if (report.gaps.isNotEmpty) row(t.needs, tap: resolve),
      if (report.next != null) link('Confirm a local anniversary', localDate),
      heading(t.forecast),
      hint(t.today),
      if (pos.missing.isEmpty)
        for (final item in report.reviews.entries)
          row(
            both(item.key),
            value: money(item.value),
            tap: () => receipt(null, item.key),
          ),
      hint('Same Hijri day next year. A payment does not change this date.'),
      link(t.rules, editRules),
    ],
  );
  Future<void> localDate() async {
    final expected = report.next!;
    final lots = report.lots
        .where((l) => l.next == expected && l.left > zero)
        .toList();
    var selected = expected, note = '';
    await page(
      t.why,
      (u) => [
        day(
          'Local anniversary',
          selected,
          (s) => u(() => selected = s),
          future: true,
        ),
        field(t.note, note, (s) => note = s),
        button(
          t.save,
          () => guard(() async {
            if (note.isEmpty ||
                civil(selected).difference(civil(expected)).inDays.abs() > 3 ||
                before(selected, date)) {
              throw const FormatException(
                'Add a reason and choose a date within three days of this review',
              );
            }
            final draft = p.copy();
            for (final key
                in lots.map((l) => '${l.anchor}/${l.year}').toSet()) {
              draft.events.add(
                Entry(
                  id: uid(),
                  type: 'Local date',
                  link: key,
                  date: date,
                  until: selected,
                  note: note,
                ),
              );
            }
            await commit(draft, 'Local date');
          }),
        ),
      ],
      sheet: true,
    );
  }

  Future<void> receipt([
    Assessment? assessment,
    String? forDate,
  ]) => page(t.review, (_) {
    final a = assessment, d = forDate ?? report.next, unit = a?.base ?? base;
    final Json? saved = a == null ? null : jsonDecode(a.detail);
    final r = saved == null ? rules : Rules.read(saved['rules']);
    final portion = a == null
        ? report.lots
              .where((l) => l.next == d)
              .fold(zero, (s, l) => s + l.available)
        : q(a.portion);
    final amount = a == null
        ? pos.missing.isNotEmpty
              ? null
              : report.reviews[d]
        : q(a.amount);
    final quotes = saved == null
        ? pos.sources.values
        : (saved['quotes'] as List).cast<Json>().map(Quote.read);
    return [
      hero(
        a == null
            ? t.forecast
            : report.balance(a) == zero
            ? t.paid
            : t.due,
        money(amount, unit),
        a == null ? '${t.today} · ${d ?? t.needs}' : both(a.date),
        why,
      ),
      if (report.gaps.isNotEmpty)
        row(t.needs, tap: resolve, icon: Icons.info_outline),
      for (final s in report.corrections)
        hint(p.masked ? t.needs : s, warn: true),
      ExpansionTile(
        initiallyExpanded: true,
        title: Text(t.summary),
        children: [
          if (saved == null)
            for (final x in p.accounts)
              row(
                x.name,
                sub: x.excluded
                    ? 'Excluded'
                    : money(pos.balances[x.id], x.unit),
                value: money(pos.converted[x.id]),
              )
          else
            for (final x in (saved['balances'] as Json).entries)
              row(
                label(x.key),
                value: money(q(x.value), p.account(x.key).unit),
              ),
          row(
            t.assets,
            value: money(saved == null ? pos.assets : q(saved['assets']), unit),
          ),
          row(
            t.debts,
            value: money(saved == null ? pos.debt : q(saved['debt']), unit),
          ),
          row(
            t.net,
            value: money(
              saved == null ? pos.net : q(saved['assets']) - q(saved['debt']),
              unit,
            ),
          ),
          for (final x in quotes)
            row(
              x.asset,
              sub: '${x.source} · ${x.date} · ${x.kind}',
              value: '${x.value} / ${x.divisor} ${x.base}',
            ),
          row(
            t.nisab,
            sub:
                '${r.basis} · ${r.basis == "Authority"
                    ? ""
                    : r.basis == "Silver"
                    ? r.silver
                    : r.grams} g',
            value: money(
              saved == null ? pos.threshold : q(saved['threshold']),
              unit,
            ),
          ),
        ],
      ),
      heading(t.year),
      if (saved == null)
        for (final l in report.lots.where((l) => l.left > zero))
          row(
            l.acquired,
            sub:
                '${l.next == d ? "Included" : "Waiting"} · Reserved ${money(l.reserved)}',
            value: money(l.available),
          )
      else
        for (final l in saved['lots'])
          row(
            l['date'],
            sub: 'Reserved ${money(q(l["reserved"]), unit)}',
            value: money(q(l['value']), unit),
          ),
      row(
        '${money(portion, unit)} × ${compact(q(r.rate) * q("100"))}%',
        value: money(amount, unit),
      ),
      if (amount != null)
        hint(
          '${r.rounding} · ${p.masked ? "••••" : compact(amount - portion * q(r.rate))} $unit',
        ),
      if (amount != null && r.offerRoundUp && Q(amount.ceil()) > amount)
        hint('Voluntary round-up +${money(Q(amount.ceil()) - amount, unit)}'),
      if (a != null) ...[
        row(t.history, value: money(report.paid(a), unit), tap: history),
        row(t.remaining, value: money(report.balance(a), unit)),
      ],
      row(r.school, sub: describe(r), tap: sources),
      link('What would change this?', editRules),
      button(
        t.pay,
        () => payment(a != null && report.balance(a) > zero ? a : null),
      ),
      link(t.export, export),
    ];
  });
  Future<void> checkIn() async {
    var from = '${date.substring(0, 7)}-01', note = '';
    final values = <String, String>{};
    await page(
      t.monthly,
      (u) => [
        day('Review from', from, (s) => u(() => from = s)),
        for (final a in active) ...[
          field(
            '${a.name} · ${a.kind == "Card"
                ? "Unbilled"
                : a.debt
                ? "Principal"
                : a.unit}',
            values[a.id] ?? '',
            (s) => values[a.id] = s,
            number: true,
            help: money(pos.balances[a.id], a.unit),
          ),
          if (a.debt) link('Match debit', () => entry('Settlement', a)),
        ],
        link('Interest', () => entry('Interest')),
        link(t.prices, prices),
        link(t.importCsv, importFile),
        field('What changed?', note, (s) => note = s),
        hint(
          'Confirm only if balances, card spending and continuous eligibility are known for this range. Historical assessments still need prices.',
        ),
        for (final action in [t.save, 'Nothing changed'])
          button(
            action,
            () => guard(() async {
              final draft = p.copy();
              if (action == t.save) {
                for (final a in active.where(
                  (a) => (values[a.id] ?? '').isNotEmpty,
                )) {
                  final amount = cash(values[a.id]!, a.unit, allowZero: true);
                  final entry = Entry(
                    id: uid(),
                    date: date,
                    type: a.debt ? 'Unbilled total' : 'Balance check',
                    account: a.id,
                    unit: a.unit,
                    amount: amount,
                    note: note,
                  );
                  if (a.kind == 'Liability') {
                    final change = observed(a, report, amount, entry);
                    if (change != null) draft.events.add(change);
                  } else {
                    draft.events.add(entry);
                  }
                }
              }
              if (!await confirm(
                t.monthly,
                'I verified this period from $from to $date including any changes.',
              )) {
                return;
              }
              draft.events.add(
                Entry(
                  id: uid(),
                  date: date,
                  type: 'Confirm',
                  period: from,
                  note: note.isEmpty ? action : note,
                ),
              );
              await commit(draft, 'Check-in');
            }),
          ),
        link('Review later', close),
      ],
    );
  }

  Widget wealth() {
    final span = {'1M': 30, '6M': 182, '1Y': 365, 'All': 50000}[filter]!;
    final points = report.history
        .where(
          (x) =>
              x.balances.isNotEmpty &&
              civil(date).difference(civil(x.date)).inDays <= span,
        )
        .toList();
    return stack([
      heading(t.net),
      Text(
        money(pos.missing.isEmpty ? pos.net : null),
        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
      ),
      Wrap(
        spacing: 8,
        children: [
          for (final s in ['1M', '6M', '1Y', 'All'])
            ChoiceChip(
              label: Text(s),
              selected: filter == s,
              showCheckmark: false,
              onSelected: (_) => rebuild(() => filter = s),
            ),
        ],
      ),
      pad,
      if (!p.masked && points.isNotEmpty)
        Semantics(
          label: '${t.net} · ${t.nisab}',
          child: CustomPaint(
            size: const Size(double.infinity, 162),
            painter: _Graph(points, accent),
          ),
        ),
      Wrap(
        spacing: 16,
        children: [
          for (final (text, color) in [(t.net, accent), (t.nisab, gold)])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 16, height: 3, color: color),
                const SizedBox(width: 6),
                Flexible(child: hint(text)),
              ],
            ),
        ],
      ),
      hint('${points.firstOrNull?.date ?? date} – $date'),
      for (int i = 1; i < points.length; i++)
        if (points[i].missing.isEmpty &&
            points[i - 1].missing.isEmpty &&
            points[i].met != points[i - 1].met)
          row(
            points[i].met ? 'Reached nisab' : t.below,
            sub: points[i].date,
            tap: () => dayPage(points[i].date),
          ),
      ExpansionTile(
        title: Text(t.summary),
        children: [
          for (final x in points.reversed)
            row(
              x.date,
              sub: x.missing.isNotEmpty
                  ? t.needs
                  : '${x.met ? "≥" : "<"} ${money(x.threshold)}',
              value: money(x.missing.isEmpty ? x.net : null),
              tap: () => dayPage(x.date),
            ),
        ],
      ),
      heading(t.accounts),
      group([
        for (final a in p.accounts)
          row(
            a.name,
            sub:
                '${a.archived.isEmpty ? tr(a.kind) : "Archived"} · ${money(pos.balances[a.id], a.unit)}',
            value: money(pos.converted[a.id]),
            icon: a.debt ? Icons.credit_card : Icons.account_balance_outlined,
            tap: () => accountPage(a.id),
          ),
        row(t.account, icon: Icons.add, tap: editAccount),
      ]),
      pad,
      button(t.entry, add, Icons.add),
      link(t.importCsv, importFile),
    ]);
  }

  Future<void> accountPage(String id) => page(label(id), (_) {
    final a = p.account(id);
    return [
      heading(money(pos.balances[id], a.unit)),
      hint('${a.kind} · ${a.share}% · ${a.mode}'),
      if (a.archived.isEmpty)
        button(
          t.entry,
          () => entry(
            a.debt
                ? 'Card charge'
                : a.mode == 'Balance check'
                ? 'Balance check'
                : 'Income',
            a,
          ),
        ),
      if (!a.debt && a.archived.isEmpty)
        link('Reconcile', () => entry('Balance check', a)),
      for (final l in report.lots.where(
        (l) => l.account == id && l.left > zero,
      ))
        row(l.acquired, sub: l.next, value: money(l.left, a.unit)),
      heading('Ledger'),
      for (final e in p.active.reversed.where(
        (e) => e.account == id || e.to == id,
      ))
        row(
          e.type,
          sub: '${e.date} · ${money(native(e.amount, e.unit), e.unit)}',
          value: money(report.running[e.id], a.unit),
          tap: () => page(
            e.type,
            (_) => [
              hint('${e.note} · ${e.source} · ${e.tags}'),
              hint(both(e.date)),
              button(
                t.undo,
                () => guard(() async {
                  if (await undo(e.id) && mounted) close();
                }),
              ),
            ],
            sheet: true,
          ),
        ),
      link('Edit', () => editAccount(a)),
      link(t.export, export),
      link(
        a.archived.isEmpty ? 'Archive' : 'Reactivate',
        () => guard(() async {
          final draft = p.copy();
          draft.accounts[p.accounts.indexOf(a)] = a.edit({
            'archived': a.archived.isEmpty ? date : '',
          });
          await commit(draft, 'Archive');
        }),
      ),
    ];
  });
  Widget calendar() {
    final h = hijri(month, rules), g = civil(month);
    String first(int delta) {
      final n = h.hYear * 12 + h.hMonth - 1 + delta;
      return lunar
          ? gregorian(n ~/ 12, n % 12 + 1, 1, rules)
          : iso(DateTime.utc(g.year, g.month + delta));
    }

    final start = first(0), end = first(1);
    final days = civil(end).difference(civil(start)).inDays,
        offset = civil(start).weekday % 7;
    final marks = <String, List<String>>{};
    void mark(String d, String s) {
      (marks[d] ??= []).add(s);
    }

    for (final e in p.active) {
      mark(e.date, tr(e.type));
      if (e.type == 'Card bill' && (report.bills[billKey(e)] ?? zero) > zero) {
        mark(dueDate(e.date, p.account(e.account)), 'Bill reminder');
      }
    }
    for (final d in report.reviews.keys) {
      mark(d, t.forecast);
    }
    for (final a in report.assessments) {
      mark(a.date, t.review);
    }
    for (final d in report.breaks) {
      mark(d, 'Restart');
    }
    for (final g in report.gaps) {
      mark(g.substring(0, 10), t.needs);
    }
    return stack([
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: Text(tr('Hijri')),
            selected: lunar,
            onSelected: (v) => rebuild(() => lunar = v),
          ),
          ChoiceChip(
            label: Text(tr('Gregorian')),
            selected: !lunar,
            onSelected: (v) => rebuild(() => lunar = !v),
          ),
          IconButton(
            tooltip: 'List',
            onPressed: () => rebuild(() => listMode = !listMode),
            icon: Icon(listMode ? Icons.grid_view : Icons.list),
          ),
        ],
      ),
      if (!listMode) ...[
        Row(
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).previousMonthTooltip,
              onPressed: () => rebuild(() => month = first(-1)),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                lunar
                    ? h.toFormat('MMMM yyyy')
                    : DateFormat.yMMMM(p.lang).format(g),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).nextMonthTooltip,
              onPressed: () => rebuild(() => month = end),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final s in DateFormat.E(p.lang).dateSymbols.NARROWWEEKDAYS)
              Expanded(child: Center(child: hint(s))),
          ],
        ),
        for (int i = 0; i < days + offset; i += 7)
          Row(
            children: [
              for (int n = i - offset; n < i - offset + 7; n++)
                Expanded(
                  child: n < 0 || n >= days
                      ? const SizedBox()
                      : Builder(
                          builder: (_) {
                            final d = shift(start, n);
                            return Semantics(
                              label: marks[d]?.join(', '),
                              child: InkWell(
                                onTap: () => dayPage(d),
                                child: Container(
                                  alignment: Alignment.center,
                                  constraints: const BoxConstraints(
                                    minHeight: 48,
                                  ),
                                  decoration: BoxDecoration(
                                    color: d == date
                                        ? accent
                                        : marks.containsKey(d)
                                        ? accent.withValues(alpha: .12)
                                        : null,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${n + 1}',
                                    style: TextStyle(
                                      color: d == date ? colors.surface : null,
                                      fontWeight: marks.containsKey(d)
                                          ? FontWeight.bold
                                          : null,
                                      decoration: marks.containsKey(d)
                                          ? TextDecoration.underline
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
            ],
          ),
      ],
      heading(t.year),
      group([
        for (final d in marks.keys.toList()..sort())
          if (listMode || !before(d, start) && before(d, end))
            row(both(d), sub: marks[d]!.join(' · '), tap: () => dayPage(d)),
        row(t.why, icon: Icons.help_outline, tap: why),
      ]),
      link(t.history, history),
    ]);
  }

  Future<void> dayPage(String d) => page(t.calendar, (_) {
    final end = report.history.where((x) => !before(d, x.date)).lastOrNull;
    final begin = report.history.where((x) => before(x.date, d)).lastOrNull;
    return [
      heading(both(d)),
      if (!before(date, d) && end != null) ...[
        row(t.opening, value: money(begin?.net)),
        for (final e in p.active.where((e) => e.date == d))
          row(
            e.type,
            value: e.unit.isEmpty
                ? ''
                : money(native(e.amount, e.unit), e.unit),
          ),
        for (final a in p.accounts)
          row(
            a.name,
            sub: money(end.balances[a.id], a.unit),
            value: money(end.converted[a.id]),
          ),
        for (final x in end.sources.values)
          row(
            x.asset,
            sub: '${x.source} · ${x.date}',
            value: '${x.value} / ${x.divisor}',
          ),
        row(t.nisab, value: money(end.threshold)),
        row(t.margin, value: money(end.margin)),
        row(t.net, value: money(end.net)),
      ],
      for (final a in report.assessments.where((a) => a.date == d))
        button(t.review, () => receipt(a)),
      if (report.reviews.containsKey(d))
        button(t.forecast, () => receipt(null, d)),
      link(t.why, why),
    ];
  });
}

class _Graph extends CustomPainter {
  final List<Position> data;
  final Color color;
  _Graph(this.data, this.color);
  @override
  void paint(Canvas c, Size size) {
    if (data.isEmpty) return;
    final max = data.fold(
      one,
      (a, b) => [a, b.net, b.threshold ?? zero].reduce((x, y) => x > y ? x : y),
    );
    final span = math.max(
      1,
      civil(data.last.date).difference(civil(data.first.date)).inDays,
    );
    for (final threshold in [true, false]) {
      final pen = Paint()
        ..color = threshold ? gold : color
        ..strokeWidth = threshold ? 2 : 3
        ..strokeCap = StrokeCap.round;
      Offset? prev;
      for (final d in data) {
        final value = threshold ? d.threshold : d.net;
        if (value == null || d.missing.isNotEmpty) {
          prev = null;
          continue;
        }
        final xy = Offset(
          civil(d.date).difference(civil(data.first.date)).inDays /
              span *
              size.width,
          size.height - 8 - (value / max).toDouble() * (size.height - 18),
        );
        if (prev != null) {
          if (threshold) {
            for (var x = prev.dx; x < xy.dx; x += 10) {
              c.drawLine(
                Offset(x, prev.dy),
                Offset(math.min(x + 5, xy.dx), prev.dy),
                pen,
              );
            }
          } else {
            c.drawLine(prev, Offset(xy.dx, prev.dy), pen);
          }
          c.drawLine(Offset(xy.dx, prev.dy), xy, pen);
        }
        c.drawCircle(xy, 3, pen);
        prev = xy;
      }
    }
  }

  @override
  bool shouldRepaint(_Graph old) => true;
}
