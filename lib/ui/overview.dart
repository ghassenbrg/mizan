part of 'shell.dart';

extension _Overview on _Shell {
  Widget stack(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );
  Widget hero(String status, String amount, String detail, VoidCallback tap) {
    return Semantics(
      button: true,
      label: '$status, $amount. $detail',
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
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
                    // One line that shrinks, so a long amount never splits.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        amount,
                        maxLines: 1,
                        // A figure and its currency code always read left
                        // to right; this also keeps the last letter whole.
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: amount.length > 15 ? 29 : 37,
                          height: 1.22,
                          letterSpacing: -1,
                          fontWeight: FontWeight.w600,
                          fontFeatures: figures,
                        ),
                      ),
                    ),
                  ),
                  pad,
                  Row(
                    children: [
                      Expanded(child: Text(detail)),
                      Icon(forward, color: Colors.white, size: 20),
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

  /// Mirrors itself in right-to-left layouts.
  IconData get forward => Icons.arrow_forward_rounded;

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
        ? (p.masked
              ? t.needs
              : issue(pos.missing.firstOrNull ?? report.gaps.first))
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
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: button(t.entry, add, Icons.add)),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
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
                    due != null
                        ? t.pay
                        : empty
                        ? t.account
                        : missing
                        ? t.needs
                        : t.review,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      if (report.corrections.isNotEmpty)
        row(
          'A past calculation needs checking',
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
                      next == null
                          ? status
                          : tr('{0} of 12 lunar months', [months]),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 17,
                      ),
                    ),
                  ),
                  Icon(forward, color: accent, size: 20),
                ],
              ),
              pad,
              ExcludeSemantics(
                child: Row(
                  children: [
                    for (int i = 0; i < 12; i++)
                      Expanded(
                        child: Container(
                          height: 7,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color: i < months ? accent : colors.outline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              small,
              hint(
                next == null
                    ? t.why
                    : '${missing
                          ? t.needs
                          : report.reviews.length > 1
                          ? tr("Next of {0} zakat dates", [report.reviews.length])
                          : tr("Next zakat date")}\n${both(next)}',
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
            sub: p.masked || report.gaps.isEmpty
                ? null
                : issue(report.gaps.first),
            tap: resolve,
          ),
        row(
          t.monthly,
          icon: Icons.fact_check_outlined,
          sub: DateFormat.yMMMM(p.lang).format(civil(date)),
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
    hint('${short(date)}  ·  $school'),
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
            issue(
              p.masked
                  ? g.replaceAll(
                      RegExp(r'[-+]?\d+(?:\.\d+)? [A-Z]{3}\b'),
                      '••••',
                    )
                  : g,
            ),
            warn: true,
          ),
          if (g.contains(' / ') || g.contains('stale since'))
            link(
              t.quote,
              () =>
                  quote(g.split(' · ')[1].split(' ').first, g.substring(0, 10)),
            ),
          if (g.contains('interruption')) ...[
            hint(
              'If your wealth really fell below the nisab that day, restart the year. If it stayed above, keep your date.',
            ),
            for (final (decision, text, body) in [
              (
                'Restart',
                'Restart my year from this day',
                'Your zakat year starts again on {0}. The next zakat date moves a full lunar year later.',
              ),
              (
                'Keep',
                'Keep my zakat date',
                'Your zakat date stays as it is. Use this when you stayed above the nisab on {0}.',
              ),
            ])
              link(
                text,
                () => guard(() async {
                  if (!await confirm(
                    text,
                    tr(body, [short(g.substring(0, 10))]),
                    action: text,
                  )) {
                    return;
                  }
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
          ],
          if (g.contains('day 29'))
            link(
              'Confirm the 29th as my date',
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
            tr(
              'You are {0} above the nisab. Spending more than that would put you below it.',
              [money(pos.margin)],
            ),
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
      hint(
        '${tr(rules.calendar)}${rules.adjustment == 0 ? "" : " · ${tr(rules.adjustment.abs() == 1 ? "{0} day" : "{0} days", [ltr(rules.adjustment > 0 ? "+${rules.adjustment}" : "${rules.adjustment}")])}"} · ${zoneName(rules.zone)}',
      ),
      if (report.start.isNotEmpty)
        row(
          rules.anchor.isEmpty
              ? 'Your year started when you reached the nisab'
              : 'The zakat date you entered',
          sub: both(report.start),
        ),
      for (final d in report.breaks)
        row('Year restarted', sub: both(d), tap: () => dayPage(d)),
      for (final e in p.active.where(
        (e) => ['Decision', 'Confirm', 'Local date'].contains(e.type),
      ))
        row(
          switch (e.type) {
            'Decision' =>
              e.note == 'Keep'
                  ? 'You kept your zakat date'
                  : 'You restarted your year',
            'Local date' => 'Zakat date where you live',
            _ => e.note == 'Day 29' ? 'You confirmed the 29th' : 'Check-in',
          },
          sub: e.type == 'Local date'
              ? both(e.until)
              : e.type == 'Confirm' && e.note != 'Day 29'
              ? '${short(e.period)} – ${short(e.until.isEmpty ? e.date : e.until)}'
              : short(e.type == 'Confirm' ? e.period : e.date),
          trailing: Icons.delete_outline,
          tap: () => guard(() => undo(e.id)),
        ),
      if (report.gaps.isNotEmpty)
        row(t.needs, icon: Icons.error_outline, tap: resolve),
      if (report.next != null) link('My local date is different', localDate),
      heading(t.forecast),
      hint(t.today),
      if (pos.missing.isEmpty)
        for (final item in report.reviews.entries)
          row(
            short(item.key),
            sub: lunarText(item.key),
            value: money(item.value),
            tap: () => receipt(null, item.key),
          ),
      hint(
        'Zakat falls on the same Hijri day each year. A payment never moves this date.',
      ),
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
          'Zakat date where you live',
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
                'Add a note, and choose a date within three days of the calculated one',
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
        a == null
            ? '${t.today} · ${d == null ? t.needs : short(d)}'
            : both(a.date),
        why,
      ),
      if (report.gaps.isNotEmpty)
        row(t.needs, tap: resolve, icon: Icons.info_outline),
      for (final s in report.corrections)
        hint(p.masked ? t.needs : issue(s), warn: true),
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
              priceLabel(x),
              sub: '${tr(x.source)} · ${short(x.date)}',
              value: rateText(x),
            ),
          row(
            t.nisab,
            sub: nisabName(r.basis, r),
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
            tr('Savings from {0}', [short(l.acquired)]),
            sub:
                '${tr(l.next == d ? "Counted on this date" : "Not yet held for a year")}${l.reserved > zero ? " · ${tr("{0} set aside for debts", [money(l.reserved)])}" : ""}',
            value: money(l.available),
          )
      else
        for (final l in saved['lots'])
          row(
            tr('Savings from {0}', [short(l['date'])]),
            sub: q(l['reserved']) > zero
                ? tr('{0} set aside for debts', [money(q(l['reserved']), unit)])
                : null,
            value: money(q(l['value']), unit),
          ),
      row(
        '${money(portion, unit)} × ${compact(q(r.rate) * q("100"))}%',
        value: money(amount, unit),
      ),
      if (amount != null && amount != portion * q(r.rate))
        hint(tr('Rounded by {0}', [money(amount - portion * q(r.rate), unit)])),
      if (amount != null && r.offerRoundUp && Q(amount.ceil()) > amount)
        hint(
          tr('You can round up by {0} if you wish.', [
            money(Q(amount.ceil()) - amount, unit),
          ]),
        ),
      if (a != null) ...[
        row(t.history, value: money(report.paid(a), unit), tap: history),
        row(t.remaining, value: money(report.balance(a), unit)),
      ],
      row(r.school, sub: describe(r), tap: sources),
      link('Change the calculation rules', editRules),
      button(
        t.pay,
        () => payment(a != null && report.balance(a) > zero ? a : null),
      ),
      link(t.export, export),
    ];
  });
  Future<void> checkIn() async {
    // Carry on from the last check-in, so no stretch is left unchecked.
    final last = p.active
        .where((e) => e.type == 'Confirm' && e.note != 'Day 29')
        .map((e) => e.until.isEmpty ? e.date : e.until)
        .fold('', (a, b) => before(a, b) ? b : a);
    final earliest = p.active
        .map((e) => e.date)
        .fold(date, (a, b) => before(b, a) ? b : a);
    var from = last.isEmpty
            ? earliest
            : before(last, date)
            ? shift(last, 1)
            : date,
        note = '';
    final values = <String, String>{};
    await page(
      t.monthly,
      (u) => [
        hint(
          'Enter what each account shows today. Leave a field empty if nothing changed.',
        ),
        day('Checking the period since', from, (s) => u(() => from = s)),
        for (final a in active) ...[
          field(
            '${a.name} · ${a.kind == "Card"
                ? tr("Not billed yet")
                : a.debt
                ? tr("Still owed")
                : a.unit}',
            values[a.id] ?? '',
            (s) => values[a.id] = s,
            number: true,
            help: money(pos.balances[a.id], a.unit),
          ),
          if (a.debt)
            link('Record a bill payment', () => entry('Settlement', a)),
        ],
        link('Record bank interest', () => entry('Interest')),
        link(t.prices, prices),
        link(t.importCsv, importFile),
        field('Note (optional)', note, (s) => note = s),
        for (final action in [t.save, 'Nothing changed'])
          (action == t.save ? button : link)(
            action,
            () => guard(() async {
              final draft = p.copy();
              if (action != t.save && values.values.any((s) => s.isNotEmpty)) {
                throw const FormatException(
                  'You typed new balances. Tap Save to record them, or clear them first.',
                );
              }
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
                tr(
                  'I checked my accounts from {0} to {1}, and everything that changed is recorded.',
                  [short(from), short(date)],
                ),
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
    if (p.accounts.isEmpty) {
      return stack([
        heading(t.wealth),
        hint(
          'Nothing here yet. Add the accounts that hold your savings, and Mizan will track them against the nisab.',
        ),
        pad,
        button(t.account, editAccount, Icons.add),
        link(t.importCsv, importFile),
      ]);
    }
    final threshold = colors.brightness == Brightness.dark
        ? gold
        : const Color(0xff8a5a00);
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
              label: Text(tr(s)),
              selected: filter == s,
              showCheckmark: false,
              onSelected: (_) => rebuild(() => filter = s),
            ),
        ],
      ),
      pad,
      if (!p.masked && points.isNotEmpty)
        Semantics(
          label:
              '${t.net} ${money(pos.net)} · ${t.nisab} ${money(pos.threshold)}',
          child: CustomPaint(
            size: const Size(double.infinity, 162),
            painter: _Graph(points, accent, threshold),
          ),
        )
      else if (p.masked)
        hint('The chart is hidden while amounts are hidden.'),
      Wrap(
        spacing: 16,
        children: [
          for (final (text, color, dashed) in [
            (t.net, accent, false),
            (t.nisab, threshold, true),
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < (dashed ? 2 : 1); i++)
                  Container(
                    width: dashed ? 6 : 16,
                    height: 3,
                    margin: const EdgeInsetsDirectional.only(end: 4),
                    color: color,
                  ),
                const SizedBox(width: 2),
                Flexible(child: hint(text)),
              ],
            ),
        ],
      ),
      hint('${short(points.firstOrNull?.date ?? date)} – ${short(date)}'),
      for (int i = 1; i < points.length; i++)
        if (points[i].missing.isEmpty &&
            points[i - 1].missing.isEmpty &&
            points[i].met != points[i - 1].met)
          row(
            points[i].met ? 'Reached the nisab' : t.below,
            sub: short(points[i].date),
            tap: () => dayPage(points[i].date),
          ),
      ExpansionTile(
        title: Text(t.summary),
        children: [
          for (final x in points.reversed)
            row(
              short(x.date),
              sub: x.missing.isNotEmpty
                  ? t.needs
                  : ltr('${x.met ? "≥" : "<"} ${money(x.threshold)}'),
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
            // The amount in the account's own unit, when it differs.
            sub: [
              tr(a.archived.isEmpty ? a.kind : 'Archived'),
              if (a.unit != base) money(pos.balances[a.id], a.unit),
            ].join(' · '),
            value: money(pos.converted[a.id]),
            icon: switch (a.kind) {
              'Card' || 'Liability' => Icons.credit_card,
              'Cash' || 'E-wallet' => Icons.account_balance_wallet_outlined,
              'Gold' || 'Silver' => Icons.diamond_outlined,
              'Bank' => Icons.account_balance_outlined,
              _ => Icons.category_outlined,
            },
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
      hint(
        [
          tr(a.kind),
          if (a.share != '100') tr('Your share {0}%', [a.share]),
          if (!a.debt || a.kind == 'Card') modeName(a.mode),
          if (a.excluded) tr('Left out of zakat'),
        ].join(' · '),
      ),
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
        link('Check the balance', () => entry('Balance check', a)),
      for (final l in report.lots.where(
        (l) => l.account == id && l.left > zero,
      ))
        row(
          tr('Savings from {0}', [short(l.acquired)]),
          sub: l.next.isEmpty ? null : tr('Zakat date {0}', [short(l.next)]),
          value: money(l.left, a.unit),
        ),
      heading('Entries'),
      if (!p.active.any((e) => e.account == id || e.to == id)) hint(t.empty),
      for (final e in p.active.reversed.where(
        (e) => e.account == id || e.to == id,
      ))
        row(
          e.type,
          sub: '${short(e.date)} · ${money(native(e.amount, e.unit), e.unit)}',
          value: money(report.running['${e.id}/$id'], a.unit),
          tap: () => page(
            e.type,
            (_) => [
              heading(money(native(e.amount, e.unit), e.unit)),
              hint(both(e.date)),
              if (e.note.isNotEmpty) hint(e.note),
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

    // The calendar tables stop at 1940 and 2075.
    void move(int delta) {
      try {
        final target = first(delta);
        civil(shift(target, 62));
        civil(shift(target, -31));
        rebuild(() => month = target);
      } on FormatException {
        toast(tr('The calendar ends here.'));
      }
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
      if (e.type == 'Card bill' &&
          p.account(e.account).kind == 'Card' &&
          (report.bills[billKey(e)] ?? zero) > zero) {
        mark(dueDate(e.date, p.account(e.account)), tr('Card payment due'));
      }
    }
    for (final d in report.reviews.keys) {
      mark(d, t.forecast);
    }
    for (final a in report.assessments) {
      mark(a.date, t.review);
    }
    for (final d in report.breaks) {
      mark(d, tr('Year restarted'));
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
            tooltip: tr(listMode ? 'Show the month' : 'Show all dates'),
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
              onPressed: () => move(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                lunar
                    ? '${hijriMonth(p.lang, h.hMonth)} ${h.hYear}'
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
              onPressed: () => move(1),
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
                              label: [
                                if (d == date) tr('Today'),
                                ...?marks[d],
                              ].join(', '),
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
                                    border: d == date
                                        ? Border.all(
                                            color: colors.onSurface,
                                            width: 2,
                                          )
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
      heading(listMode ? 'All dates' : 'In this month'),
      if (!marks.keys.any(
        (d) => listMode || !before(d, start) && before(d, end),
      ))
        hint(
          listMode
              ? 'Nothing recorded yet.'
              : 'Nothing recorded for this month.',
        ),
      group([
        for (final d in marks.keys.toList()..sort())
          if (listMode || !before(d, start) && before(d, end))
            row(
              both(d),
              sub: marks[d]!.toSet().join(' · '),
              tap: () => dayPage(d),
            ),
        row(t.why, icon: Icons.help_outline, tap: why),
      ]),
      link(t.history, history),
    ]);
  }

  String priceLabel(Quote x) => switch (x.asset) {
    'Gold' || 'Silver' => tr('{0} · 1 g', [tr(x.asset)]),
    'Authority' => tr('A published nisab amount'),
    _ => ltr('1 ${x.asset}'),
  };

  /// The price as one figure, without trailing zeros.
  String rateText(Quote x) =>
      ltr('${compact(rounded(q(x.value) / q(x.divisor), 'Gold'))} ${x.base}');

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
            priceLabel(x),
            sub: '${tr(x.source)} · ${short(x.date)}',
            value: rateText(x),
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
  final Color color, limit;
  _Graph(this.data, this.color, this.limit);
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
        ..color = threshold ? limit : color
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
