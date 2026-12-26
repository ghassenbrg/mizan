part of 'shell.dart';

extension _Setup on _Shell {
  String describe(Rules r) =>
      '${r.combined ? t.combined : t.separate} · ${r.continuous ? t.continuous : t.ends} · ${switch (r.debt) {
        'None' => 'No debt deduction',
        'Immediate' => 'Immediate obligations',
        'Uncovered' => 'Uncovered principal',
        _ => 'Selected bills',
      }}';
  List<Widget> profileFields(Profile draft, Update update) {
    final r = draft.rules;
    void set(Json changes) =>
        update(() => draft.versions.last = r.edit(changes));
    return [
      select(
        t.language,
        draft.lang,
        ['en', 'ar', 'fr', 'ja'],
        (v) => update(() => draft.lang = v),
        display: (s) => {
          'en': 'English',
          'ar': 'العربية',
          'ja': '日本語',
          'fr': 'Français',
        }[s]!,
      ),
      field(t.country, r.country, (s) {
        final code = s.toUpperCase();
        if (code.length == 2) {
          set({
            'country': code,
            'base': currencyFor(code),
            'zone': zoneFor(code) ?? r.zone,
          });
        }
      }),
      field(
        t.currency,
        r.base,
        (s) {
          draft.versions.last = draft.rules.edit({'base': s.toUpperCase()});
        },
        key: 'base-${r.country}',
        help: 'ISO · JPY, EUR, USD, TND',
      ),
      field(
        t.zone,
        r.zone,
        (s) {
          draft.versions.last = draft.rules.edit({'zone': s});
        },
        key: 'zone-${r.country}',
        help: 'Asia/Tokyo · Europe/Paris · UTC',
      ),
    ];
  }

  void validate(Rules r) {
    if (!tz.timeZoneDatabase.locations.containsKey(r.zone) ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(r.base) ||
        r.country.length != 2) {
      throw const FormatException('Check country, ISO currency and time zone');
    }
    if (q(r.rate) <= zero ||
        q(r.rate) > one ||
        q(r.grams) <= zero ||
        q(r.silver) <= zero ||
        r.fresh < 0) {
      throw const FormatException('Check weights, rate and quote age');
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
          for (final s in schools) ...[heading(s), hint(describe(r.preset(s)))],
          hint(
            'Independent additions below nisab share the pool test. A combined date includes all surviving additions once. Continuous checks can restart the year. Depletion always restarts it. These presets are estimates pending review.',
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
          selected: r.anchor.isNotEmpty,
          tap: () => set({'anchor': now, 'start': ''}),
        ),
        row(
          t.infer,
          selected: r.start.isEmpty && r.anchor.isEmpty,
          tap: () => set({'anchor': '', 'start': ''}),
        ),
        row(
          t.now,
          selected: r.start.isNotEmpty,
          tap: () => set({'start': now, 'anchor': ''}),
        ),
      ]),
      if (r.start.isNotEmpty)
        hint('Earlier years stay unassessed. Select history to backfill them.'),
      if (r.anchor.isNotEmpty) ...[
        day(
          'First assessment',
          r.anchor,
          (s) => set({'anchor': s}),
          future: true,
        ),
        link('Enter Hijri date', () async {
          var h = hijri(r.anchor, r), text = '${h.hYear}-${h.hMonth}-${h.hDay}';
          await page(
            'Hijri',
            (_) => [
              field('YYYY-MM-DD', text, (s) => text = s),
              button(
                t.save,
                () => guard(() async {
                  final parts = text
                      .split(RegExp('[-/]'))
                      .map((s) => int.tryParse(number(s)))
                      .nonNulls
                      .toList();
                  if (parts.length != 3) {
                    throw const FormatException('Use YYYY-MM-DD');
                  }
                  set({'anchor': gregorian(parts[0], parts[1], parts[2], r)});
                  close();
                }),
              ),
            ],
            sheet: true,
          );
        }),
        toggle('Date is uncertain', r.uncertain, (v) => set({'uncertain': v})),
      ],
      select(
        'Umm al-Qura · local adjustment',
        '${r.adjustment}',
        const ['-2', '-1', '0', '1', '2'],
        (s) => set({
          'adjustment': int.parse(s),
          'calendar': s == '0' ? 'Umm al-Qura' : 'Local adjustment',
        }),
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
            padding: const EdgeInsets.only(right: 20),
            child: Text(
              step == 4 ? '✓' : '${step + 1} / 4',
              style: TextStyle(color: accent, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: scroll(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (int i = 0; i < 4; i++)
                  Expanded(
                    child: Container(
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i <= step ? accent : colors.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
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
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 29,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -1,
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
              if (rules.school == 'Custom') link('Customise', editRules),
            ],
            if (step == 2) ...[
              ...startFields(rules, (r) => rebuild(() => p.versions.last = r)),
              link('Record last payment separately', payment),
              hint('Payments do not set the anniversary.'),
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
                row(g, tap: () => quote(g.split(' ').first)),
              link(t.demo, () => guard(() => c.open('demo'))),
            ],
            if (step == 4) ...[
              group([
                row(
                  t.currency,
                  sub: '$base · ${rules.zone}',
                  tap: () => rebuild(() => step = 0),
                ),
                row(
                  school,
                  sub: describe(rules),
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
            if (step == 0) link(t.demo, () => guard(() => c.open('demo'))),
          ],
        ),
      ),
    );
  }
}
