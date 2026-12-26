part of 'shell.dart';

extension _Settings on _Shell {
  Widget settings() => stack([
    if (c.id == 'demo') ...[
      button('Leave demo', () => guard(() => c.open())),
      pad,
    ],
    group([
      row(
        t.language,
        sub: '${languageName(p.lang)} · $base · ${zoneName(rules.zone)}',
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
        if (await verify(p.lang, 'Confirm it is you')) {
          await c.save(p.copy()..lock = v, 'Device lock');
        }
      }),
      sub: 'Ask for Face ID, fingerprint or your passcode when Mizan opens.',
    ),
    hint(
      'Your journal is encrypted and stays on this phone. Save an encrypted backup before you change or reset your phone.',
    ),
    group([
      row(t.backup, icon: Icons.lock_outline, tap: () => archive(false)),
      row(t.restore, icon: Icons.restart_alt, tap: () => archive(true)),
      row(t.importCsv, icon: Icons.upload_file, tap: importFile),
      row(t.export, icon: Icons.ios_share, tap: export),
    ]),
    heading('About'),
    group([
      row('Privacy policy', icon: Icons.privacy_tip_outlined, tap: policy),
      row(
        'About Mizan',
        sub: tr('Version {0}', [version]),
        icon: Icons.info_outline,
        tap: about,
      ),
      row(
        'Audit log',
        icon: Icons.history,
        tap: () => page(
          'Audit log',
          (_) => [
            hint(
              'A technical record of every change, kept for your reference.',
            ),
            for (final s in p.audit.reversed)
              hint(switch (s.split(' · ')) {
                [final stamp, final action] when action.startsWith('Import ') =>
                  '$stamp · ${tr('Import')}${action.substring(6)}',
                [final stamp, final action] => '$stamp · ${tr(action)}',
                _ => s,
              }),
            for (final e in p.events.reversed)
              row(e.type, sub: '${short(e.date)} · ${e.id}'),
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
          c.id == 'demo' ? 'Discard the demo?' : 'Delete your journal?',
          tr(
            c.id == 'demo'
                ? 'The demo data is removed. Your own journal is not affected.'
                : 'Everything you recorded is erased from this phone and cannot be recovered. Save an encrypted backup first if you may need it.',
          ),
          action: 'Delete',
          danger: true,
        )) {
          step = 0;
          await c.erase();
        }
      }),
      danger: true,
    ),
  ]);
  Future<void> policy() => page(
    'Privacy policy',
    (_) => [
      hint(
        'Mizan keeps your journal on this phone only. There is no account, no server, no advertising and no analytics.',
      ),
      hint(
        'Your entries are encrypted with a key kept in this phone’s secure storage. Nobody else, including the developer, can read them.',
      ),
      hint(
        'Mizan uses the internet only when you ask for an exchange rate. It then downloads a public file of rates from the European Central Bank. Nothing about you or your money is sent. As with any website, the bank’s server sees your network address.',
      ),
      hint(
        'Reminders are scheduled on this phone. Backups and exports are files that you save where you choose. A backup is encrypted with your password. A PDF or CSV export is not encrypted.',
      ),
      hint(
        'Deleting your journal in Settings erases your data from this phone.',
      ),
      const SelectableText(
        'github.com/ghassenbrg/mizan/blob/main/docs/PRIVACY.md',
        textDirection: TextDirection.ltr,
      ),
    ],
  );
  Future<void> about() => page(
    'About Mizan',
    (_) => [
      Row(
        children: [
          Rosette(color: accent, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Mizan ${ltr(version)}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      pad,
      hint(
        'A private journal for the zakat on your savings. Free and open source under the MIT licence.',
      ),
      hint(
        'Mizan gives a personal estimate, not a religious ruling. It is not certified or endorsed by any authority. Ask a scholar you trust about your own case.',
      ),
      const SelectableText(
        'github.com/ghassenbrg/mizan',
        textDirection: TextDirection.ltr,
      ),
      pad,
      link(
        'Open-source licences',
        () => showLicensePage(
          context: context,
          applicationName: 'Mizan',
          applicationVersion: version,
        ),
      ),
    ],
  );
  Future<void> profile() async {
    final draft = p.copy();
    await page(
      t.language,
      (u) => [
        ...profileFields(draft, u),
        button(
          t.save,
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
    String overview(Report x, Rules r) => [
      '${tr(r.school)} · ${r.base}',
      '${t.net}: ${money(x.now.net, r.base)}',
      '${t.remaining}: ${money(x.outstanding(r.base), r.base)}',
      x.next == null
          ? t.needs
          : '${tr("Next zakat date")}: ${short(x.next!)} · ${money(x.reviews[x.next], r.base)}',
      if (x.gaps.isNotEmpty) tr('{0} items need review', [x.gaps.length]),
    ].join('\n');
    if (!await confirm(
      t.preview,
      [
        '${tr("Now")}\n${overview(report, rules)}',
        '${tr("After this change")}\n${overview(after, draft.rules)}',
        if (after.breaks.isNotEmpty)
          '${tr("Year restarted")}: ${after.breaks.map(short).join(", ")}',
        if (!p.masked && after.corrections.isNotEmpty)
          after.corrections.map(issue).join('\n'),
        tr(
          'Estimates for past dates may change. Zakat already recorded as due stays as it is.',
        ),
      ].join('\n\n'),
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
        heading('School'),
        ...choices(r, (x) => preset(x.school)),
        link('Reset to this school’s rules', () => preset(r.school)),
        heading('Fine-tune'),
        select(
          'Nisab measured in',
          r.basis,
          const ['Gold', 'Silver', 'Lower', 'Authority'],
          (v) => change({'basis': v}),
          display: (v) => nisabName(v, r),
        ),
        if (['Gold', 'Lower'].contains(r.basis))
          field(
            'Gold nisab in grams',
            r.grams,
            (s) => r = r.edit({'grams': number(s), 'custom': true}),
            number: true,
            key: 'gold-$resets',
          ),
        if (['Silver', 'Lower'].contains(r.basis))
          field(
            'Silver nisab in grams',
            r.silver,
            (s) => r = r.edit({'silver': number(s), 'custom': true}),
            number: true,
            key: 'silver-$resets',
          ),
        select('Metal price used', r.quoteType, [
          'Spot',
          'Japan retail · tax included',
        ], (v) => change({'quoteType': v})),
        field(
          'Zakat rate %',
          rate,
          (s) {
            rate = s;
            r = r.edit({'custom': true});
          },
          number: true,
          key: 'rate-$resets',
          help: '2.5 for a lunar year.',
        ),
        toggle(
          t.combined,
          r.combined,
          (v) => change({'combined': v}),
          sub:
              'All your savings share one zakat date. When off, each addition has its own date.',
        ),
        toggle(
          t.continuous,
          r.continuous,
          (v) => change({'continuous': v}),
          sub:
              'Falling below the nisab during the year restarts it. When off, the nisab is checked only at the start and end.',
        ),
        select(
          t.debts,
          r.debt,
          debts,
          (s) => change({'debt': s}),
          display: debtName,
        ),
        toggle(
          'Count debts all year',
          r.throughout,
          (v) => change({'throughout': v}),
          sub: 'When off, debts are deducted only on the zakat date.',
        ),
        select('Spending order', r.order, methods, (v) => change({'order': v})),
        hint('When you spend, this decides which savings are used up first.'),
        select(
          'If a price change or a debt puts you below the nisab',
          r.crossing,
          const ['Review', 'Restart'],
          (v) => change({'crossing': v}),
          display: (v) => tr(v == 'Review' ? 'Ask me' : 'Restart the year'),
        ),
        select(
          'Rounding',
          r.rounding,
          const ['Half up', 'Up'],
          (v) => change({'rounding': v}),
          display: (v) => tr(v == 'Up' ? 'Always up' : 'To the nearest unit'),
        ),
        toggle(
          'Suggest rounding up',
          r.offerRoundUp,
          (v) => change({'offerRoundUp': v}),
        ),
        field(
          'Days a price stays valid',
          '${r.fresh}',
          (s) => r = r.edit({'fresh': int.tryParse(number(s)) ?? -1}),
          number: true,
          key: 'fresh-$resets',
        ),
        heading(t.when),
        ...startFields(r, (v) => u(() => r = v)),
        if (p.ready)
          day('Apply from', effective, (s) => u(() => effective = s)),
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
        tr(
          'Mizan uses the newest price on or before each date. A price older than {0} days counts as out of date. ECB rates are reference rates. Gold and silver prices are entered by hand or imported.',
          [rules.fresh],
        ),
      ),
      button(t.quote, quote),
      if (p.quotes.isEmpty) hint('No prices yet.'),
      group([
        for (final x in p.quotes.reversed)
          row(
            priceLabel(x),
            sub: '${short(x.date)} · ${tr(x.source)}',
            value: rateText(x),
            trailing: Icons.delete_outline,
            tap: () => guard(() => undo(x.id)),
          ),
      ]),
    ],
  );
  Future<void> reminders() async {
    final draft = p.copy();
    await page(
      t.reminders,
      (u) => [
        if (c.id == 'demo') hint('The demo does not send reminders.'),
        if (c.alertsFailed)
          hint(
            'Notifications are turned off for Mizan in your phone settings.',
            warn: true,
          ),
        toggle(
          t.reminders,
          draft.notifications,
          (v) => u(() => draft.notifications = v),
        ),
        toggle(
          t.monthly,
          draft.monthly,
          draft.notifications ? (v) => u(() => draft.monthly = v) : null,
          sub: 'On the first day of each month.',
        ),
        heading('Before each zakat date'),
        for (final d in [30, 7, 1, 0])
          toggle(
            d == 0
                ? 'On the day'
                : d == 1
                ? 'The day before'
                : tr('{0} days before', [d]),
            draft.leads.contains(d),
            draft.notifications
                ? (v) => u(() {
                    if (v) {
                      draft.leads.add(d);
                    } else {
                      draft.leads.remove(d);
                    }
                  })
                : null,
          ),
        select(
          'Reminder time',
          '${draft.hour}',
          List.generate(24, (i) => '$i'),
          (s) => u(() => draft.hour = int.parse(s)),
          display: (s) => ltr('${s.padLeft(2, "0")}:00'),
        ),
        hint(
          tr('Reminders also cover card payment days. Times follow {0}.', [
            zoneName(rules.zone),
          ]),
        ),
        button(
          t.save,
          () => guard(() async {
            if (draft.notifications &&
                c.id != 'demo' &&
                await c.alerts?.permission() != true) {
              throw const FormatException(
                'Allow notifications for Mizan in your phone settings first',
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
      hint(
        'Mizan gives a personal estimate, not a religious ruling. It is not certified or endorsed by any authority. Ask a scholar you trust about your own case.',
      ),
      heading('Zakat al-mal · زكاة المال'),
      hint(
        'The yearly zakat on savings: 2.5% of eligible wealth that you have held for a full lunar year.',
      ),
      heading('Nisab · النصاب'),
      hint(
        'The least wealth on which zakat is due. Mizan uses 85 g of gold unless you choose otherwise (UAE Awqaf Services Guide, p. 47). Many fiqh councils advise the lower of gold and 595 g of silver for cash (Islamweb fatwa 429106). Hanafi texts weigh it as 87.48 g of gold and 612.36 g of silver. Once you reach the nisab, zakat is due on all of it, not only on the part above.',
      ),
      heading('Hawl · الحول'),
      hint(
        'One lunar year of ownership. Maliki, Shafi‘i and Hanbali scholars give each new addition, such as a salary, its own year (Islamweb fatwa 246004; Ibn Qudamah, al-Mughni, Book of Zakat). Hanafi scholars add it to the year already running and check the nisab at its start and end (SeekersGuidance). Zakat is due again each year on savings you still hold, and paying late does not move the date (Islamweb fatwas 169659 and 443035).',
      ),
      heading('Debts · الديون'),
      hint(
        'Scholars differ on whether a debt reduces zakatable wealth (Islamweb fatwa 119873; Al-Maqased, section 12). The Maliki rule deducts a debt only when other assets do not cover it. The Hanafi and Hanbali presets deduct what you owe. The later Shafi‘i view deducts nothing.',
      ),
      heading('Interest · الفوائد الربوية'),
      hint(
        'Bank interest is tracked separately and left out of your zakatable wealth. It should be given away to charity (National Zakat Foundation). Mizan does not count that as a zakat payment.',
      ),
      heading('Hijri calendar'),
      hint(
        'Dates follow the Umm al-Qura calendar as tabulated by R.H. van Gent. Dates after 1450 AH are projections and can differ by a day from the official announcement. Adjust the calendar if your local moon sighting differs.',
      ),
      heading('Bookkeeping choices'),
      hint(
        'Which savings a purchase uses up first, how prices are chosen and how amounts are rounded are practical conventions of this app, not religious rules. You can change them under Calculation rules.',
      ),
      group([
        for (final s in schools.where((s) => s != 'Custom'))
          row(
            s,
            sub:
                '${describe(rules.preset(s))} · ${nisabName(rules.preset(s).basis, rules.preset(s))}',
          ),
      ]),
    ],
  );
}
