import 'dart:collection';
import 'dart:convert';
import 'models.dart';
import 'values.dart';

class Lot {
  final String account, origin, acquired, path;
  final Q original;
  Q left, reserved = zero, value = zero;
  String anchor = '', next = '';
  int year = 1, completed = 0;
  Lot(this.account, this.origin, this.acquired, this.left, [this.path = ''])
    : original = left;
  Q get available => positive(value - reserved);
  Lot move(Entry e, Q quantity) =>
      Lot(e.to, origin, acquired, quantity, '$path/${e.id}')
        ..anchor = anchor
        ..next = next
        ..completed = completed
        ..year = year;
}

class Position {
  final String date;
  final Map<String, Q> balances, excluded, converted = {}, rates = {};
  final Map<String, Quote> sources = {};
  final Set<String> missing = {};
  Q assets = zero, debt = zero, cover = zero;
  Q? threshold;
  Q get net => assets - debt;
  Q? get margin => threshold == null ? null : net - threshold!;
  bool get met => margin != null && margin! >= zero;
  Position(this.date, this.balances, this.excluded);
}

String billKey(Entry e) =>
    '${e.account}/${e.link.isEmpty ? e.date.substring(0, 7) : e.link}';

class Report {
  late Position now;
  final history = <Position>[], lots = <Lot>[], bills = <String, Q>{};
  final reviews = SplayTreeMap<String, Q>();
  final assessments = <Assessment>[],
      corrections = <String>[],
      breaks = <String>[];
  final gaps = <String>{};
  final applied = <String, Q>{};

  /// Balance after each entry, keyed by entry and account.
  final running = <String, Q>{};
  String start = '';
  Q paid(Assessment a) => applied[a.id] ?? zero;
  Q balance(Assessment a) => positive(q(a.amount) - paid(a));
  Q outstanding(String base) => assessments
      .where((a) => a.base == base)
      .fold(zero, (s, a) => s + balance(a));
  String? get next => reviews.firstKey();
}

/// The entry that brings a liability to a newly observed [principal], or null
/// when nothing changed. A liability has no billing periods, so an observed
/// balance replaces the outstanding amount instead of adding another bill.
Entry? observed(Account a, Report r, String principal, Entry template) {
  final change = native(principal, a.unit) - (r.now.balances[a.id] ?? zero);
  if (change == zero) return null;
  return template.edit({
    'type': change > zero ? 'Card charge' : 'Settlement',
    'amount': minor(compact(change.abs()), a.unit),
    'link': change > zero ? template.date : '',
  });
}

class Prices {
  final List<Quote> quotes;
  Prices(this.quotes);
  Q? lookup(String asset, Rules r, Position p) {
    if (asset == r.base) return one;
    Quote? chosen;
    for (final x in quotes) {
      if (before(p.date, x.date) ||
          x.asset != asset ||
          x.base != r.base ||
          (metals.contains(asset) && x.kind != r.quoteType)) {
        continue;
      }
      // The newest price wins. On the same day a typed price beats a
      // fetched one.
      if (chosen == null ||
          before(chosen.date, x.date) ||
          x.date == chosen.date && (x.manual || !chosen.manual)) {
        chosen = x;
      }
    }
    if (chosen == null) {
      p.missing.add('$asset / ${r.base}');
      return null;
    }
    p.sources[asset] = chosen;
    if (civil(p.date).difference(civil(chosen.date)).inDays > r.fresh) {
      p.missing.add('$asset · stale since ${chosen.date}');
    }
    final v = q(chosen.value) / q(chosen.divisor);
    if (v <= zero) throw const FormatException('Price must be positive');
    return p.rates[asset] = v;
  }
}

List<Lot> ordered(
  List<Lot> lots,
  Rules r, {
  String first = '',
  String origin = '',
}) {
  final list = lots.where((l) => l.left > zero).toList();
  final index = {for (var i = 0; i < lots.length; i++) lots[i]: i};
  int rank(Lot l) => l.origin == origin
      ? 0
      : l.account == first
      ? 1
      : 2;
  list.sort((a, b) {
    final priority = rank(a) - rank(b);
    if (priority != 0) return priority;
    final time = a.acquired.compareTo(b.acquired);
    return (r.order == 'Oldest first' ? 1 : -1) *
        (time == 0 ? index[a]! - index[b]! : time);
  });
  return list;
}

Report evaluate(Profile profile, String asOf, {LunarCalendar? calendar}) {
  civil(asOf);
  final report = Report(), lots = report.lots;
  final accounts = {for (final a in profile.accounts) a.id: a};
  final active = profile.active.where((e) => !before(asOf, e.date)).toList();
  final ids = active.map((e) => e.id).toSet();
  active.removeWhere(
    (e) =>
        e.type == 'Settlement' &&
        e.source == 'CSV' &&
        e.tags.isNotEmpty &&
        (!ids.contains(e.tags) || !ids.contains(e.note)),
  );
  final cal =
      calendar ??
      LunarCalendar({
        for (final e in active)
          if (e.type == 'Local date') e.link: e.until,
      });
  final prices = Prices(profile.quotes);
  final days = SplayTreeSet<String>()..add(asOf);
  final byDay = <String, List<Entry>>{};
  final charges = <String, Q>{},
      statements = <String, Q>{},
      settled = <String, Q>{},
      cover = <String, Q>{};
  final nonDeduct = <String>{};
  final cash = <String, Q>{}, excluded = <String, Q>{};
  // A bank debit linked to a payment follows the assessment on the same day,
  // exactly like a payment recorded directly against that bank.
  final linked = {
    for (final e in active)
      if (e.type == 'Zakat payment' && e.source == 'Linked') e.tags,
  };
  bool paying(Entry e) => e.type == 'Zakat payment' || linked.contains(e.id);
  // Accepting day 29 settles the date only. It says nothing about prices.
  final checks = active
      .where((e) => e.type == 'Confirm' && e.note != 'Day 29')
      .toList();
  final accepted = {
    for (final e in active)
      if (e.type == 'Confirm' && e.note == 'Day 29') e.period,
  };
  final kinds = {for (final e in active) e.id: e.type};
  bool confirmed(String d) => checks.any(
    (e) =>
        !before(d, e.period) && !before(e.until.isEmpty ? e.date : e.until, d),
  );
  final decisions = {
    for (final e in active)
      if (e.type == 'Decision') e.date: e.note,
  };
  void schedule(String d) {
    if (d.isNotEmpty && !before(asOf, d)) days.add(d);
  }

  for (final e in active) {
    schedule(e.date);
    (byDay[e.date] ??= []).add(e);
  }
  for (final r in profile.versions) {
    schedule(r.effective == '1900-01-01' ? '' : r.effective);
    schedule(r.start);
    schedule(r.anchor);
    for (final x in prices.quotes) {
      schedule(x.date);
    }
  }
  String pool = '', common = '', firstGap = '';
  int commonYear = 1;
  final issues = report.gaps;
  void gap(String d, String message) {
    if (message.startsWith('Confirm day 29') && accepted.contains(d)) return;
    if (confirmed(d) &&
        !message.startsWith('Opening balance') &&
        !message.startsWith('Anniversary') &&
        !message.startsWith('Statement mismatch')) {
      return;
    }
    if (firstGap.isEmpty || before(d, firstGap)) firstGap = d;
    issues.add('$d · $message');
  }

  for (final a in accounts.values) {
    final rows = active.where((e) => e.account == a.id || e.to == a.id);
    if (!a.debt && rows.isEmpty && a.archived.isEmpty) {
      gap(asOf, 'Opening balance · ${a.name}');
    }
    if (a.mode == 'Balance check' && rows.isNotEmpty && a.archived.isEmpty) {
      final latest = rows
          .map((e) => e.date)
          .reduce((x, y) => before(x, y) ? y : x);
      final last = civil(latest);
      var cursor = DateTime.utc(last.year, last.month + 2, 0);
      while (before(iso(cursor), asOf)) {
        if (!confirmed(iso(cursor))) {
          gap(iso(cursor), 'Missing monthly balance · ${a.name}');
          break;
        }
        cursor = DateTime.utc(cursor.year, cursor.month + 2, 0);
      }
    }
    if (a.kind == 'Card' && a.archived.isEmpty && a.mode == 'Bill only') {
      final month = asOf.substring(0, 7);
      if (rows.isNotEmpty) {
        final first = civil(
          rows.map((e) => e.date).reduce((x, y) => before(x, y) ? x : y),
        );
        final covered = rows
            .where(
              (e) => [
                'Unbilled total',
                'Card bill',
                'Card charge',
              ].contains(e.type),
            )
            .map((e) => e.date.substring(0, 7))
            .toSet();
        var cursor = DateTime.utc(first.year, first.month + 2, 0);
        while (before(iso(cursor), asOf)) {
          if (!covered.contains(iso(cursor).substring(0, 7)) &&
              !confirmed(iso(cursor))) {
            gap(iso(cursor), 'Missing card period · ${a.name}');
            break;
          }
          cursor = DateTime.utc(cursor.year, cursor.month + 2, 0);
        }
      }
      if (!rows.any(
        (e) =>
            e.date.startsWith(month) &&
            ['Unbilled total', 'Card charge', 'Card bill'].contains(e.type),
      )) {
        gap(asOf, 'Unreported spending · ${a.name}');
      }
    }
  }
  for (final e in active.where(
    (e) => e.type == 'Card bill' && e.period.isNotEmpty,
  )) {
    if (!active.any(
      (x) =>
          x.type == 'Card charge' &&
          x.account == e.account &&
          x.date.startsWith(e.date.substring(0, 7)),
    )) {
      gap(e.period, 'Purchase dates unknown through ${e.date}');
    }
  }

  void apply(Entry e, Rules r) {
    final a = accounts[e.account];
    if (a == null) return;
    final v = native(e.amount, a.unit);
    final id = a.id;
    void add(String account, Q x) =>
        cash[account] = (cash[account] ?? zero) + x;
    void spend(Q amount, {bool transfer = false}) {
      if (amount <= zero) return;
      final candidates = ordered(
        lots.where((l) => l.account == id).toList(),
        r,
        origin: e.lot,
      );
      final available = candidates.fold(zero, (s, l) => s + l.left);
      var remaining = amount;
      for (final l in candidates) {
        final used = minQ(
          l.left,
          r.order == 'Proportional' && e.lot.isEmpty
              ? amount * l.left / available
              : remaining,
        );
        if (used <= zero) continue;
        l.left -= used;
        remaining -= used;
        if (transfer) {
          lots.add(
            l.move(e, native(e.received, accounts[e.to]!.unit) * used / amount),
          );
        }
      }
      if (remaining > zero) {
        issues.add('${e.date} · Insufficient eligible funds · ${a.name}');
      }
      add(id, -amount);
    }

    void income(Q x) {
      if (x > zero) {
        add(id, x);
        lots.add(Lot(id, e.id, e.date, x));
      }
    }

    if (a.debt) {
      // A card has monthly bills. A loan is one amount that each entry
      // raises or lowers, and spending not billed yet is its own line.
      final loan = a.kind != 'Card', pending = '$id/unbilled';
      final reduces = e.type == 'Settlement' || e.type == 'Refund';
      final k = e.type == 'Unbilled total'
          ? pending
          : loan && e.link.isEmpty && !reduces
          ? '$id/${e.id}'
          : billKey(e);
      if (!e.deduct) nonDeduct.add(k);
      if (e.type == 'External cover') {
        cover[id] = v;
        return;
      }
      if (e.type == 'Settlement' || e.type == 'Refund') {
        var left = v;
        final open = report.bills.keys
            .where((s) => s.startsWith('$id/') && (e.link.isEmpty || k == s))
            .toList();
        for (final bill in [
          ...open.where((s) => s != pending),
          ...open.where((s) => s == pending),
        ]) {
          final used = minQ(left, positive(report.bills[bill]!));
          settled[bill] = (settled[bill] ?? zero) + used;
          report.bills[bill] = report.bills[bill]! - used;
          left -= used;
        }
        if (left > zero) {
          if (e.type == 'Refund' && e.to.isNotEmpty) {
            add(e.to, left);
            lots.add(Lot(e.to, e.id, e.date, left));
          } else {
            issues.add('${e.date} · Unmatched ${e.type} · ${a.name}');
          }
        }
        if (e.type == 'Settlement' && e.to.isNotEmpty) {
          apply(
            Entry(
              id: e.id,
              date: e.date,
              type: 'Expense',
              account: e.to,
              amount: e.amount,
            ),
            r,
          );
        }
      } else {
        if (e.type == 'Unbilled total') {
          statements[k] = v;
          settled.remove(k);
        } else if (e.type == 'Card bill' && !loan) {
          statements[k] = v;
          // A statement takes over the spending that was not billed before.
          statements.remove(pending);
          settled.remove(pending);
          report.bills.remove(pending);
        } else {
          charges[k] = (charges[k] ?? zero) + v;
        }
        final detailed = charges[k], total = statements[k];
        if (detailed != null &&
            total != null &&
            total != detailed &&
            total != detailed - (settled[k] ?? zero)) {
          gap(e.date, 'Statement mismatch · ${a.name}');
        }
        report.bills[k] = positive(
          (detailed ?? total ?? zero) - (settled[k] ?? zero),
        );
      }
      cash[id] = report.bills.entries
          .where((b) => b.key.startsWith('$id/'))
          .fold(zero, (s, b) => s + b.value);
    } else {
      switch (e.type) {
        case 'Interest':
          add(id, v);
          excluded[id] = (excluded[id] ?? zero) + v;
        case 'Exclusion':
          spend(v);
          add(id, v);
          excluded[id] = (excluded[id] ?? zero) + v;
        case 'Dispose interest':
          if (v > (excluded[id] ?? zero)) {
            issues.add('${e.date} · Check excluded balance');
            return;
          }
          excluded[id] = excluded[id]! - v;
          add(id, -v);
        case 'Expense':
        case 'Metal sale':
        case 'Zakat payment':
          spend(v);
        case 'Exchange':
        case 'Transfer':
          spend(v, transfer: true);
          add(e.to, native(e.received, accounts[e.to]!.unit));
          spend(native(e.fee, a.unit));
        case 'Balance check':
          final delta = v - (cash[id] ?? zero);
          if (a.mode == 'Balance check' || e.source == 'CSV') {
            gap(
              e.date,
              'Approximate snapshot · verify ownership for ${a.name}',
            );
          }
          if (delta != zero) {
            if (e.note.isEmpty) {
              gap(e.date, 'Reconcile ${a.name} · ${compact(delta)} ${a.unit}');
            }
            delta > zero ? income(delta) : spend(-delta);
          }
          add(id, zero);
        case 'Adjustment':
          v < zero ? spend(-v) : income(v);
        default:
          income(v);
          add(id, zero);
      }
    }
    report.running['${e.id}/$id'] = cash[id] ?? zero;
    if (accounts.containsKey(e.to)) {
      report.running['${e.id}/${e.to}'] = cash[e.to] ?? zero;
    }
    if (e.expected.isNotEmpty && cash[id] != native(e.expected, a.unit)) {
      gap(e.date, 'Closing balance mismatch · ${a.name}');
    }
  }

  Position value(String d, Rules r) {
    final p = Position(d, Map.of(cash), Map.of(excluded));
    Q? price(String asset) => prices.lookup(asset, r, p);
    Q? threshold(String asset, String grams) {
      final rate = price(asset);
      return rate == null ? null : rate * q(grams);
    }

    p.threshold = switch (r.basis) {
      'Authority' => price('Authority'),
      'Silver' => threshold('Silver', r.silver),
      'Lower' => switch ((
        threshold('Gold', r.grams),
        threshold('Silver', r.silver),
      )) {
        (final Q a, final Q b) => minQ(a, b),
        _ => null,
      },
      _ => threshold('Gold', r.grams),
    };
    final factors = <String, Q>{};
    final deduct = <String, Q>{};
    for (final id in cash.keys) {
      final a = accounts[id]!;
      if (a.excluded) {
        factors[id] = zero;
        continue;
      }
      final rate = cash[id] == zero ? one : price(a.unit);
      if (rate == null) {
        factors[id] = zero;
        continue;
      }
      final factor = rate * q(a.share) / q('100') * q(a.purity) / q('1000');
      factors[id] = a.excluded ? zero : factor;
      p.converted[id] = cash[id]! * factor;
      if (a.debt && !a.excluded && r.debt != 'None') {
        var principal = cash[id]!;
        if (r.debt == 'Itemised') {
          principal = report.bills.entries
              .where(
                (e) => e.key.startsWith('$id/') && !nonDeduct.contains(e.key),
              )
              .fold(zero, (s, b) => s + b.value);
        }
        final offset = r.debt == 'Uncovered'
            ? minQ(cover[id] ?? zero, principal)
            : zero;
        p.cover += offset * factor;
        deduct[id] = positive(principal - offset) * factor;
      }
    }
    for (final l in lots) {
      l.reserved = zero;
      l.value = l.left * (factors[l.account] ?? zero);
      p.assets += l.value;
    }
    for (final bill in deduct.entries) {
      var rest = bill.value;
      final from = accounts[bill.key]!.payFrom;
      final all = ordered(lots, r, first: from);
      for (final group in [
        all.where((l) => l.account == from),
        all.where((l) => l.account != from),
      ]) {
        final sum = group.fold(zero, (s, l) => s + l.available);
        if (sum == zero) continue;
        final want = minQ(rest, sum);
        for (final l in group) {
          final take = r.order == 'Proportional'
              ? want * l.available / sum
              : minQ(l.available, rest);
          l.reserved += take;
          p.debt += take;
          rest -= take;
        }
      }
    }
    return p;
  }

  Rules? previous;
  String usedAnchor = '';
  void reset(String date) {
    if (pool.isNotEmpty) report.breaks.add(date);
    pool = '';
    common = '';
    for (final l in lots) {
      l.anchor = '';
      l.next = '';
      l.year = 1;
    }
  }

  while (days.isNotEmpty) {
    final d = days.first;
    days.remove(d);
    final r = profile.at(d);
    final changes = byDay[d] ?? [];
    final payments = changes.where(paying);
    for (final e in changes.where((e) => !paying(e))) {
      apply(e, r);
    }
    var p = value(d, r);
    final live = lots.where(
      (l) => l.left > zero && !accounts[l.account]!.excluded,
    );
    // A price can be missing, or merely old. An old price is good enough to
    // follow the year from day to day, but not to start it, to close it or to
    // show today's figures.
    final known =
        p.threshold != null && !p.missing.any((s) => !s.contains('stale'));
    final valid = known && (p.missing.isEmpty || confirmed(d));
    final lockedAnchor = r.anchor.isNotEmpty && usedAnchor != r.anchor;
    final mature = live.any((l) => l.next == d);
    final eligible =
        (r.throughout || mature ? p.net : p.assets) >= (p.threshold ?? zero);
    final starting =
        pool.isEmpty && !lockedAnchor && eligible && !before(d, r.start);
    if (live.isNotEmpty &&
        p.missing.isNotEmpty &&
        (known
            ? d == asOf || mature || starting
            : pool.isNotEmpty || d == asOf || changes.isNotEmpty)) {
      gap(
        d,
        p.missing.firstWhere(
          (s) => !s.contains('stale'),
          orElse: () => p.missing.first,
        ),
      );
    }
    if (r.uncertain && live.isNotEmpty) {
      gap(r.anchor.isEmpty ? d : r.anchor, 'Confirm starting date');
    }
    if ((mature ? valid : known) &&
        pool.isNotEmpty &&
        (!eligible && (r.continuous || mature) || p.assets == zero)) {
      // Only what moved the balances counts: a payment or a note recorded
      // that day does not explain a drop below the nisab.
      final ledger = changes
          .where((e) => accounts.containsKey(e.account) && !paying(e))
          .toList();
      // When the nisab is checked only at the year's end, falling short then
      // simply means that nothing is due. There is nothing to ask.
      final disputed =
          r.continuous &&
          (ledger.isEmpty || ledger.any((e) => accounts[e.account]!.debt));
      if (disputed &&
          decisions[d] == null &&
          r.crossing == 'Review' &&
          p.assets > zero) {
        gap(
          d,
          'Possible interruption · ${ledger.isEmpty ? 'price change' : ledger.first.type} · ${compact(p.margin!)} ${r.base}',
        );
      } else if (decisions[d] != 'Keep' || p.assets == zero) {
        reset(d);
      }
    }
    if (live.isEmpty) reset(d);
    if (previous != null &&
        previous.start != r.start &&
        r.start == d &&
        pool.isNotEmpty) {
      reset(d);
    }
    void plan(Lot l) {
      final b = cal.anniversary(l.anchor, l.year, r);
      l.next = b.date;
      if (b.review) gap(b.date, 'Confirm day 29 in place of 30');
      if (before(d, l.next)) schedule(l.next);
    }

    if (lockedAnchor && live.isNotEmpty) {
      pool = r.anchor;
      usedAnchor = r.anchor;
      common = r.anchor;
      commonYear = 0;
      var next = cal.overrides['$common/0'] ?? common;
      while (before(next, d)) {
        final boundary = cal.anniversary(common, ++commonYear, r);
        next = boundary.date;
        if (boundary.review && !before(next, d)) {
          gap(next, 'Confirm day 29 in place of 30');
        }
      }
      if (commonYear > 0) {
        gap(r.anchor, 'Known anniversary predates recorded balances');
      }
      if (known && !eligible) gap(d, 'Locked anniversary conflicts with nisab');
      for (final l in live) {
        l.anchor = common;
        l.year = commonYear;
        l.next = next;
        if (before(d, next)) schedule(next);
      }
    } else if (pool.isEmpty &&
        live.isNotEmpty &&
        valid &&
        eligible &&
        !before(d, r.start)) {
      pool = d;
      common = d;
      commonYear = 1;
    }
    if (pool.isNotEmpty) {
      if (previous != null &&
          previous.adjustment != r.adjustment &&
          r.anchor.isEmpty) {
        for (final l in live.where((l) => l.next.isNotEmpty)) {
          plan(l);
          if (before(l.next, d)) {
            gap(d, 'Calendar transition needs review');
            l.next = d;
          }
        }
      }
      if (r.combined && previous?.combined == false && live.isNotEmpty) {
        final earliest = live.where((l) => l.next.isNotEmpty).toList()
          ..sort((a, b) => a.next.compareTo(b.next));
        if (earliest.isNotEmpty) {
          common = earliest.first.anchor;
          commonYear = earliest.first.year;
        }
      }
      for (final l in live) {
        if (l.next.isEmpty || r.combined && previous?.combined == false) {
          // While a zakat date the person gave is still ahead, what they
          // already held is due on it. Money earned since has its own year.
          final early = before(l.acquired, pool),
              ahead = early && pool == r.anchor && before(d, pool),
              held = const [
                'Opening balance',
                'Balance check',
              ].contains(kinds[l.origin]);
          l.anchor = r.combined
              ? common
              : early && (!ahead || held)
              ? pool
              : l.acquired;
          l.year = r.combined
              ? commonYear
              : ahead && held
              ? 0
              : 1;
          plan(l);
        }
      }
      final due = live.where((l) => l.next == d).toList();
      if (due.isNotEmpty) {
        // Reached only when a check-in hid the missing price itself.
        if (!valid && confirmed(d)) {
          gap(d, 'Anniversary needs a verified valuation');
        }
        final portion = due.fold(zero, (s, l) => s + l.available);
        final amount = rounded(portion * q(r.rate), r.base, r.rounding);
        if (valid &&
            p.met &&
            (firstGap.isEmpty || before(d, firstGap)) &&
            amount > zero) {
          final receipt = Assessment(
            id: 'period-$d',
            date: d,
            base: r.base,
            portion: compact(portion),
            amount: compact(amount),
            rate: r.rate,
            detail: jsonEncode({
              'rules': r.toJson(),
              'assets': compact(p.assets),
              'debt': compact(p.debt),
              'threshold': compact(p.threshold!),
              'quotes': p.sources.values.map((x) => x.toJson()).toList(),
              'balances': p.balances.map((k, v) => MapEntry(k, compact(v))),
              'lots': [
                for (final l in due)
                  {
                    'id': l.origin,
                    'cycle': l.completed,
                    'date': l.acquired,
                    'path': l.path,
                    'reserved': compact(l.reserved),
                    'value': compact(l.value),
                  },
              ],
            }),
            inputs: active
                .where(
                  (e) =>
                      e.type != 'Zakat payment' &&
                      (before(e.date, d) || e.date == d && !paying(e)),
                )
                .map((e) => e.id)
                .join(','),
          );
          report.assessments.add(receipt);
        }
        for (final l in due) {
          l.completed++;
          l.year++;
          plan(l);
        }
        if (r.combined) commonYear++;
      }
    }
    if (payments.isNotEmpty) {
      for (final e in payments) {
        if (e.account.isNotEmpty && e.source != 'Linked') apply(e, r);
      }
      p = value(d, r);
      // Only a payment that itself takes the savings below the nisab
      // restarts the year. A day that was already short is handled above.
      if (p.assets == zero ||
          r.continuous &&
              known &&
              eligible &&
              (r.throughout ? p.net : p.assets) < p.threshold!) {
        reset(d);
      }
    }
    report.now = p;
    report.history.add(p);
    previous = r;
  }
  report.start = pool;
  final r = profile.at(asOf);
  for (final l in lots.where(
    (l) => l.left > zero && l.next.isNotEmpty && !accounts[l.account]!.excluded,
  )) {
    report.reviews.update(
      l.next,
      (v) => v + l.available,
      ifAbsent: () => l.available,
    );
  }
  report.reviews.updateAll(
    (k, v) => rounded(v * q(r.rate), r.base, r.rounding),
  );
  for (final e in active.where(
    (e) => e.type == 'Zakat payment' || e.type == 'Allocate',
  )) {
    if (e.type == 'Allocate' &&
        !active.any((x) => x.type == 'Zakat payment' && x.id == e.tags)) {
      continue;
    }
    if (e.link.isNotEmpty) {
      report.applied.update(
        e.link,
        (x) => x + q(e.credit),
        ifAbsent: () => q(e.credit),
      );
    }
  }
  // Do not re-bill moved portions when a historic edit changes the day.
  // Hold conflicting proposed lines for review alongside their locked receipt.
  Set<String> origins(Assessment a) => (jsonDecode(a.detail)['lots'] as List)
      .map((l) => jsonEncode([l['id'], l['cycle'] ?? 0]))
      .toSet();
  // A receipt is fixed once a payment counts towards it. Until then it is
  // worked out again from the journal, so a correction simply takes effect.
  final fixed = profile.locked
      .where((a) => !before(asOf, a.date) && report.applied.containsKey(a.id))
      .toList();
  for (final locked in fixed) {
    final keys = origins(locked);
    report.assessments.removeWhere((item) {
      if (item.date == locked.date || fixed.any((a) => a.id == item.id)) {
        return false;
      }
      if (origins(item).intersection(keys).isEmpty) return false;
      report.corrections.add(
        'Review moved savings · ${locked.date} → ${item.date}',
      );
      return true;
    });
    final candidate = report.assessments
        .where((a) => a.id == locked.id)
        .firstOrNull;
    if (candidate?.amount != locked.amount ||
        candidate?.base != locked.base ||
        candidate?.portion != locked.portion ||
        candidate?.rate != locked.rate) {
      report.corrections.add(
        '${locked.date} · ${locked.amount} ${locked.base} → ${candidate?.amount ?? "review"} ${candidate?.base ?? ""}',
      );
    }
    report.assessments.removeWhere((a) => a.id == locked.id);
    report.assessments.add(locked);
  }
  report.assessments.sort((a, b) => a.date.compareTo(b.date));
  return report;
}
