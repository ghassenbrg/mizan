part of 'shell.dart';

extension _Settings on _Shell {
  Widget settings() => stack([
    if (c.id == 'demo') button('Leave demo', () => guard(() => c.open())),
    group([
      row(
        t.language,
        sub: '${p.lang} · $base · ${rules.zone}',
        icon: Icons.language,
        tap: profile,
      ),
      row(t.rules, sub: school, icon: Icons.tune, tap: editRules),
      row(
        t.accounts,
        icon: Icons.account_balance_outlined,
        tap: () => c.select(1),
      ),
      row(t.prices, icon: Icons.show_chart, tap: prices),
      row(t.reminders, icon: Icons.notifications_outlined, tap: reminders),
      row(t.sources, icon: Icons.menu_book_outlined, tap: sources),
    ]),
    heading('Privacy'),
    toggle(
      t.privacy,
      p.masked,
      (v) => guard(() => c.save(p.copy()..masked = v, 'Mask')),
    ),
    toggle(
      'Device lock',
      p.lock,
      (v) => guard(() async {
        if (await LocalAuthentication().authenticate(
          localizedReason: 'Confirm device lock',
        )) {
          await c.save(p.copy()..lock = v, 'Device lock');
        }
      }),
    ),
    hint(
      'Encrypted on this device. Keep a password-protected backup before reinstalling or switching phones.',
    ),
    group([
      row(t.importCsv, icon: Icons.upload_file, tap: importFile),
      row(t.export, icon: Icons.ios_share, tap: export),
      row(t.backup, icon: Icons.lock_outline, tap: () => archive(false)),
      row(t.restore, icon: Icons.restart_alt, tap: () => archive(true)),
      row(
        'Audit log',
        icon: Icons.history,
        tap: () => page(
          'Audit log',
          (_) => [
            for (final s in p.audit.reversed) hint(s),
            for (final e in p.events.reversed)
              row(e.type, sub: '${e.date} · ${e.id}'),
            for (final r in p.versions) row(r.school, sub: r.effective),
          ],
        ),
      ),
    ]),
    pad,
    if (c.id != 'demo') link(t.demo, () => guard(() => c.open('demo'))),
    link(
      c.id == 'demo' ? 'Discard demo' : 'Delete profile',
      () => guard(() async {
        if (await confirm(
          'Delete profile?',
          'This removes this journal and its device key. Save an encrypted backup first if you need it later.',
          action: 'Delete',
        )) {
          step = 0;
          await c.erase();
        }
      }),
    ),
  ]);
  Future<void> profile() async {
    final draft = p.copy();
    await page(
      t.language,
      (u) => [
        ...profileFields(draft, u),
        button(
          t.preview,
          () => guard(() async {
            validate(draft.rules);
            final changed = draft.copy();
            final r = changed.versions.removeLast();
            changed.versions.add(rules);
            if (jsonEncode(r) == jsonEncode(rules)) {
              // Only the display language differs. No rule version is needed.
              await c.save(changed, 'Language');
              if (mounted) close();
              return;
            }
            changed.versions.add(r.edit({'effective': date}));
            await preview(changed);
          }),
        ),
      ],
    );
  }

  Future<void> preview(Profile draft) async {
    final after = evaluate(draft, date);
    String overview(Report x, Rules r) =>
        '${r.school} · ${r.base}\n${t.net} ${money(x.now.net, r.base)} · ${t.remaining} ${money(x.outstanding(r.base), r.base)}\n${x.next ?? t.needs} · ${money(x.reviews[x.next ?? ""], r.base)}\n${x.gaps.length} open questions';
    if (!await confirm(
      t.preview,
      '${overview(report, rules)}\n↓\n${overview(after, draft.rules)}\n${after.breaks.join(", ")}\n${p.masked ? "" : after.corrections.join("\n")}\nPast changes may recalculate estimates. Locked receipts stay unchanged. Confirm the date transition.',
      action: 'Save changes',
    )) {
      return;
    }
    await c.save(draft, 'Rules');
    if (mounted) close();
  }

  Future<void> editRules() async {
    var r = rules,
        effective = p.ready ? date : rules.effective,
        rate = compact(q(r.rate) * q('100')),
        resets = 0;
    await page(t.rules, (u) {
      void change(Json values) =>
          u(() => r = r.edit({...values, 'custom': true}));
      void preset(String name) => u(() {
        r = r.preset(name);
        rate = '2.5';
        resets++;
      });
      return [
        heading('Use preset'),
        ...choices(r, (x) => preset(x.school)),
        link('Restore preset', () => preset(r.school)),
        heading('Customise'),
        select(t.nisab, r.basis, [
          'Gold',
          'Silver',
          'Lower',
          'Authority',
        ], (v) => change({'basis': v})),
        if (['Gold', 'Lower'].contains(r.basis))
          field(
            'Pure gold · g',
            r.grams,
            (s) => r = r.edit({'grams': number(s), 'custom': true}),
            number: true,
            key: 'gold-$resets',
          ),
        if (['Silver', 'Lower'].contains(r.basis))
          field(
            'Pure silver · g',
            r.silver,
            (s) => r = r.edit({'silver': number(s), 'custom': true}),
            number: true,
            key: 'silver-$resets',
          ),
        select('Price basis', r.quoteType, [
          'Spot',
          'Japan retail · tax included',
        ], (v) => change({'quoteType': v})),
        field(
          'Lunar rate %',
          rate,
          (s) {
            rate = s;
            r = r.edit({'custom': true});
          },
          number: true,
          key: 'rate-$resets',
        ),
        toggle(t.combined, r.combined, (v) => change({'combined': v})),
        toggle(t.continuous, r.continuous, (v) => change({'continuous': v})),
        select(t.debts, r.debt, debts, (s) => change({'debt': s})),
        toggle(
          'Deduct throughout the year',
          r.throughout,
          (v) => change({'throughout': v}),
        ),
        hint(
          'A temporary bill may interrupt the year. Turn off to deduct only at assessment.',
        ),
        select('Spending order', r.order, methods, (v) => change({'order': v})),
        select('Price or debt interruption', r.crossing, [
          'Review',
          'Restart',
        ], (v) => change({'crossing': v})),
        select('Rounding', r.rounding, [
          'Half up',
          'Up',
        ], (v) => change({'rounding': v})),
        toggle(
          'Show voluntary round-up',
          r.offerRoundUp,
          (v) => change({'offerRoundUp': v}),
        ),
        field(
          'Carry forward previous quote · days',
          '${r.fresh}',
          (s) => r = r.edit({'fresh': int.tryParse(number(s)) ?? -1}),
          number: true,
          key: 'fresh-$resets',
        ),
        heading(t.when),
        ...startFields(r, (v) => u(() => r = v)),
        if (p.ready)
          day('Effective from', effective, (s) => u(() => effective = s)),
        button(
          t.preview,
          () => guard(() async {
            r = r.edit({
              'rate': compact(q(number(rate)) / q('100')),
              'effective': effective,
            });
            validate(r);
            final draft = p.copy();
            if (!p.ready) draft.versions.clear();
            draft.versions.add(r);
            await preview(draft);
          }),
        ),
      ];
    });
  }

  Future<void> prices() => page(
    t.prices,
    (_) => [
      hint(
        'Manual prices take precedence until removed. Carry forward up to ${rules.fresh} days. ECB quotes are for reference. Bullion is manual or CSV.',
      ),
      button(t.quote, quote),
      for (final x in p.quotes.reversed)
        row(
          '1 ${x.asset} = ${x.value} / ${x.divisor} ${x.base}',
          sub: '${x.date} · ${x.zone} · ${x.source} · ${x.kind}',
          tap: () => guard(() => undo(x.id)),
        ),
    ],
  );
  Future<void> reminders() async {
    final draft = p.copy();
    await page(
      t.reminders,
      (u) => [
        if (c.id == 'demo') hint('Demo reminders stay inside Mizan.'),
        if (c.alertsFailed) hint('Check notification permission', warn: true),
        toggle(
          t.reminders,
          draft.notifications,
          (v) => u(() => draft.notifications = v),
        ),
        toggle(t.monthly, draft.monthly, (v) => u(() => draft.monthly = v)),
        for (final d in [30, 7, 1, 0])
          toggle(
            '$d days before',
            draft.leads.contains(d),
            (v) => u(() {
              if (v) {
                draft.leads.add(d);
              } else {
                draft.leads.remove(d);
              }
            }),
          ),
        select(
          rules.zone,
          '${draft.hour}',
          List.generate(24, (i) => '$i'),
          (s) => u(() => draft.hour = int.parse(s)),
          display: (s) => '$s:00',
        ),
        hint('Review your zakat · includes card due dates'),
        button(
          t.save,
          () => guard(() async {
            if (draft.notifications &&
                c.id != 'demo' &&
                await c.alerts?.permission() != true) {
              throw const FormatException(
                'Enable notifications in device settings',
              );
            }
            await commit(draft, 'Reminders');
          }),
        ),
      ],
    );
  }

  Future<void> sources() => page(
    t.sources,
    (_) => [
      heading('زكاة المال · Zakat al-mal'),
      hint(
        'A personal estimate. Presets and translations await qualified review. No certification or endorsement.',
      ),
      heading('النصاب · Nisab'),
      hint(
        'Gold 85 g or silver 595 g. The threshold is a test, never an allowance. UAE Awqaf Services Guide p. 47.',
      ),
      heading('الحول · Hawl'),
      hint(
        'A lunar year. Maliki salary additions follow Islamweb 246004. Compare Ibn Rushd 5238, Ibn Qudamah 1389 and Islamweb 429106. Hanafi start and end checks follow SeekersGuidance. Renewal and late payments follow Islamweb 169659 and 443035.',
      ),
      heading('الديون · Debt'),
      hint(
        'Compare Islamweb 119873 and Al-Maqased section 12. Newest-first reservations and price review are bookkeeping conventions. Interest is tracked separately following NZF.',
      ),
      hint('Full references · Mizan v1 · pending review'),
      for (final s in schools) row(s, sub: describe(rules.preset(s))),
    ],
  );
}
