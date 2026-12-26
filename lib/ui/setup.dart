part of 'shell.dart';

extension _Setup on _Shell {
  String debtName(String mode) => tr(switch (mode) {
    'None' => 'Debts are not deducted',
    'Immediate' => 'Debts are deducted',
    'Uncovered' => 'Debts are deducted unless other assets cover them',
    _ => 'Only the bills you select are deducted',
  });
  String nisabName(String basis, Rules r) => switch (basis) {
    'Gold' => tr('Gold · {0} g', [r.grams]),
    'Silver' => tr('Silver · {0} g', [r.silver]),
    'Lower' => tr('Whichever is lower, gold or silver'),
    _ => tr('A published nisab amount'),
  };
  String describe(Rules r) =>
      '${r.combined ? t.combined : t.separate} · ${r.continuous ? t.continuous : t.ends} · ${debtName(r.debt)}';
  List<Widget> profileFields(Profile draft, Update update) {
    final r = draft.rules;
    void set(Json changes) =>
        update(() => draft.versions.last = draft.rules.edit(changes));
    return [
      select(
        t.language,
        draft.lang,
        ['en', 'ar', 'fr', 'ja'],
        (v) => update(() => draft.lang = v),
        display: languageName,
      ),
      small,
      group([
        row(
          t.currency,
          value: currencyName(r.base),
          icon: Icons.payments_outlined,
          tap: () async {
            final v = await chooseCurrency(r.base);
            if (v != null) set({'base': v});
          },
        ),
        row(
          t.zone,
          sub: zoneName(r.zone),
          icon: Icons.schedule,
          tap: () async {
            final v = await chooseZone(r.zone);
            if (v != null) set({'zone': v});
          },
        ),
      ]),
      hint(
        'Totals are shown in this currency. The time zone decides when each day begins.',
      ),
    ];
  }

  String languageName(String code) => const {
    'en': 'English',
    'ar': 'العربية',
    'ja': '日本語',
    'fr': 'Français',
  }[code]!;

  void validate(Rules r) {
    if (!tz.timeZoneDatabase.locations.containsKey(r.zone) ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(r.base)) {
      throw const FormatException('Choose a currency and a time zone');
    }
    if (q(r.rate) <= zero ||
        q(r.rate) > one ||
        q(r.grams) <= zero ||
        q(r.silver) <= zero ||
        r.fresh < 0) {
      throw const FormatException(
        'Check the nisab weights, the rate and the price age',
      );
    }
  }

  List<Widget> choices(Rules r, ValueChanged<Rules> change) => [
    group([
      for (final name in schools)
        row(
          name,
          sub: describe(r.preset(name)),
          selected: r.school == name,
          tap: () => change(r.preset(name)),
        ),
    ]),
    link(
      t.comparison,
      () => page(
        t.comparison,
        (_) => [
          for (final s in schools.where((s) => s != 'Custom')) ...[
            heading(s),
            hint(describe(r.preset(s))),
            hint(nisabName(r.preset(s).basis, r.preset(s))),
          ],
          hint(
            'Savings added while you are below the nisab join one common pool. With one annual date, everything you still hold is counted once on that date. With continuous checking, falling below the nisab restarts the year. Spending everything always restarts it.',
          ),
          hint(
            'These presets are simplified estimates, not religious rulings. Ask a scholar you trust about your own case.',
          ),
        ],
      ),
    ),
    link(t.sources, sources),
  ];
  List<Widget> startFields(Rules r, ValueChanged<Rules> change) {
    final now = c.frozen ?? today(r);
    void set(Json values) => change(r.edit(values));
    return [
      group([
        row(
          t.known,
          sub: 'You already pay on the same Hijri date each year.',
          selected: r.anchor.isNotEmpty,
          tap: () => set({'anchor': now, 'start': ''}),
        ),
        row(
          t.infer,
          sub: 'Mizan works it out from the balances you enter.',
          selected: r.start.isEmpty && r.anchor.isEmpty,
          tap: () => set({'anchor': '', 'start': ''}),
        ),
        row(
          t.now,
          sub: 'Your year starts today. Earlier years are not calculated.',
          selected: r.start.isNotEmpty,
          tap: () => set({'start': now, 'anchor': ''}),
        ),
      ]),
      if (r.anchor.isNotEmpty) ...[
        day(
          'Your zakat date',
          r.anchor,
          (s) => set({'anchor': s}),
          future: true,
        ),
        link('Enter it as a Hijri date', () async {
          final h = hijri(r.anchor, r);
          var y = h.hYear, m = h.hMonth, d = h.hDay;
          await page(
            'Hijri date',
            (u) => [
              select('Day', '$d', [
                for (int i = 1; i <= 30; i++) '$i',
              ], (s) => u(() => d = int.parse(s))),
              select(
                'Month',
                '$m',
                [for (int i = 1; i <= 12; i++) '$i'],
                (s) => u(() => m = int.parse(s)),
                display: (s) => hijriMonth(p.lang, int.parse(s)),
              ),
              select('Year', '$y', [
                for (int i = hijri(now, r).hYear + 1; i >= 1359; i--) '$i',
              ], (s) => u(() => y = int.parse(s))),
              button(
                t.save,
                () => guard(() async {
                  set({'anchor': gregorian(y, m, d, r)});
                  close();
                }),
              ),
            ],
            sheet: true,
          );
        }),
        toggle(
          'I am not sure of this date',
          r.uncertain,
          (v) => set({'uncertain': v}),
        ),
      ],
      select(
        'Hijri calendar adjustment',
        '${r.adjustment}',
        const ['-2', '-1', '0', '1', '2'],
        (s) => set({
          'adjustment': int.parse(s),
          'calendar': s == '0' ? 'Umm al-Qura' : 'Local adjustment',
        }),
        display: (s) => switch (int.parse(s)) {
          0 => tr('None · Umm al-Qura calendar'),
          final n => tr(n.abs() == 1 ? '{0} day' : '{0} days', [
            ltr(n > 0 ? '+$n' : '$n'),
          ]),
        },
      ),
      hint(
        'Change this only if the moon sighting where you live differs from the Umm al-Qura calendar.',
      ),
    ];
  }

  Future<void> progress(int target) async {
    validate(rules);
    if (target == 4) {
      final draft = p.copy()..ready = true;
      await c.save(draft, 'Setup');
      return;
    }
    await c.save(p, 'Setup draft');
    if (mounted) rebuild(() => step = target);
  }

  Widget setup() {
    final titles = [t.welcome, t.method, t.when, t.addWealth, t.review];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: step == 0
            ? null
            : BackButton(onPressed: () => rebuild(() => step--)),
        title: brand(),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 20),
            child: Semantics(
              label: tr('Step {0} of {1}', [math.min(step + 1, 4), 4]),
              excludeSemantics: true,
              child: Text(
                step == 4 ? '✓' : ltr('${step + 1} / 4'),
                style: TextStyle(color: accent, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
      body: scroll(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Row(
                children: [
                  for (int i = 0; i < 4; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: i <= step ? accent : colors.outline,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            pad,
            if (step == 0)
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: CustomPaint(
                  painter: _Sky(
                    Directionality.of(context) == TextDirection.rtl,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 28, 22, 60),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 70),
                          child: Text(
                            t.welcome,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 29,
                              fontWeight: FontWeight.bold,
                              letterSpacing: p.lang == 'ar' ? 0 : -1,
                            ),
                          ),
                        ),
                        small,
                        Text(
                          t.intro,
                          style: const TextStyle(
                            color: mint,
                            fontSize: 16,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              heading(titles[step]),
            pad,
            if (step == 0)
              ...profileFields(p, (change) {
                change();
                c.touch();
              }),
            if (step == 1) ...[
              ...choices(rules, (r) => rebuild(() => p.versions.last = r)),
              if (rules.school == 'Custom')
                link('Customise', editRules)
              else ...[
                select(
                  'Nisab measured in',
                  rules.basis,
                  const ['Gold', 'Silver', 'Lower'],
                  (v) =>
                      rebuild(() => p.versions.last = rules.edit({'basis': v})),
                  display: (v) => nisabName(v, rules),
                ),
                hint(
                  'Gold sets a higher threshold. Silver sets a lower one, so zakat is due sooner. Many fiqh councils advise the lower of the two for cash savings.',
                ),
              ],
            ],
            if (step == 2) ...[
              ...startFields(rules, (r) => rebuild(() => p.versions.last = r)),
              link('Record a zakat payment you already made', payment),
              hint('A payment never changes your zakat date.'),
            ],
            if (step == 3) ...[
              group([
                for (final a in p.accounts)
                  row(
                    a.name,
                    value: money(pos.balances[a.id], a.unit),
                    tap: () => editAccount(a),
                  ),
                row(
                  t.account,
                  icon: Icons.add_circle_outline,
                  tap: editAccount,
                ),
                row(t.bill, icon: Icons.credit_card, tap: addBill),
                row(t.quote, icon: Icons.price_change_outlined, tap: quote),
                row(t.importCsv, icon: Icons.upload_file, tap: importFile),
              ]),
              for (final g in pos.missing)
                row(
                  issue(g),
                  icon: Icons.warning_amber_rounded,
                  tap: () => quote(g.split(' ').first),
                ),
              if (p.accounts.isEmpty)
                hint(
                  'Start with the accounts that hold your savings. You can add the rest later.',
                ),
              link(t.demo, () => guard(() => c.open('demo'))),
            ],
            if (step == 4) ...[
              group([
                row(
                  t.currency,
                  sub: '$base · ${zoneName(rules.zone)}',
                  tap: () => rebuild(() => step = 0),
                ),
                row(
                  school,
                  sub: '${describe(rules)} · ${nisabName(rules.basis, rules)}',
                  tap: () => rebuild(() => step = 1),
                ),
                row(
                  t.year,
                  sub: rules.anchor.isNotEmpty
                      ? both(rules.anchor)
                      : rules.start.isEmpty
                      ? t.infer
                      : t.now,
                  tap: () => rebuild(() => step = 2),
                ),
                row(
                  t.wealth,
                  sub: '${p.accounts.length} · ${t.accounts}',
                  tap: () => rebuild(() => step = 3),
                ),
              ]),
              ...summary(),
              toggle(t.privacy, p.masked, (v) => rebuild(() => p.masked = v)),
            ],
            pad,
            button(
              step == 4
                  ? t.save
                  : step == 3
                  ? t.review
                  : t.next,
              () => guard(() async {
                if (step == 3) {
                  rebuild(() => step = 4);
                } else {
                  await progress(step == 4 ? 4 : step + 1);
                }
              }),
            ),
            if (step < 3) link(t.skip, () => guard(() => progress(3))),
            if (step == 0) ...[
              link(t.demo, () => guard(() => c.open('demo'))),
              link(t.restore, () => archive(true)),
            ],
          ],
        ),
      ),
    );
  }
}
