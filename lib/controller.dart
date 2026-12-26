import 'package:flutter/foundation.dart';
import 'data/store.dart';
import 'domain/engine.dart';
import 'domain/models.dart';
import 'domain/values.dart';
import 'services/mobile.dart';

int _last = 0;

/// Time-ordered and unique, including for entries created in the same tick.
String uid() {
  final now = DateTime.now().microsecondsSinceEpoch;
  return '${_last = now > _last ? now : _last + 1}';
}

/// Sample data, dated in the phone's own time zone.
Profile demo(String d, [String zone = 'Asia/Tokyo']) {
  final first = shift(d, -610);
  return Profile()
    ..ready = true
    ..masked = false
    ..versions = [Rules(fresh: 800, zone: zone)]
    ..accounts = [
      const Account(id: 'bank', name: 'Everyday savings', unit: 'JPY'),
      const Account(id: 'cash', name: 'Euro wallet', unit: 'EUR', kind: 'Cash'),
      const Account(
        id: 'card',
        name: 'Travel card',
        unit: 'JPY',
        kind: 'Card',
        payFrom: 'bank',
      ),
    ]
    ..events = [
      Entry(
        id: 'open',
        date: first,
        type: 'Opening balance',
        account: 'bank',
        unit: 'JPY',
        amount: '2450000',
      ),
      Entry(
        id: 'wallet',
        date: shift(d, -160),
        type: 'Gift',
        account: 'cash',
        unit: 'EUR',
        amount: '250000',
      ),
      Entry(
        id: 'salary',
        date: shift(d, -54),
        type: 'Income',
        account: 'bank',
        unit: 'JPY',
        amount: '320000',
      ),
      Entry(
        id: 'bill',
        date: shift(d, -8),
        type: 'Card charge',
        account: 'card',
        unit: 'JPY',
        amount: '85000',
      ),
      Entry(
        id: 'paid',
        date: shift(d, -250),
        type: 'Zakat payment',
        unit: 'JPY',
        amount: '40000',
        link:
            'period-${const LunarCalendar().anniversary(first, 1, const Rules()).date}',
        credit: '40000',
        source: 'External',
      ),
    ]
    ..prices = [
      Quote(
        id: 'metal',
        date: first,
        asset: 'Gold',
        base: 'JPY',
        value: '20000',
        source: 'Fictional',
      ),
      Quote(
        id: 'euro',
        date: first,
        asset: 'EUR',
        base: 'JPY',
        value: '160',
        source: 'Fictional',
      ),
    ];
}

class Controller extends ChangeNotifier {
  final Repository db;
  final Alerts? alerts;
  final String? frozen;
  final Profile initial;
  Controller(this.db, this.initial, {this.alerts, this.frozen}) {
    p = initial.copy();
    result = evaluate(p, date);
  }
  late Profile p;
  late Report result;
  String get date => frozen ?? today(p.rules);
  int revision = 0, tab = 0;
  bool busy = false, locked = false, alertsFailed = false;
  String id = 'personal';
  Future<void> open([String key = 'personal']) async {
    final loaded = await db.load(key);
    // A journal that starts now keeps the language already on screen.
    final lang = p.lang;
    id = key;
    tab = 0;
    revision = loaded?.$2 ?? 0;
    p =
        loaded?.$1 ??
        (key == 'demo'
            ? demo(frozen ?? today(initial.rules), initial.rules.zone)
            : initial.copy());
    if (loaded == null) p.lang = lang;
    locked = p.lock;
    result = evaluate(p, date);
    if (key == 'demo' && loaded == null) await save(p, 'Demo');
    await remind();
    notifyListeners();
  }

  /// Reminders are planned a year ahead, so they are renewed whenever the
  /// journal opens or the day changes, not only on a save.
  Future<void> remind() async {
    if (id != 'personal' || !p.notifications) return;
    try {
      await alerts?.sync(p, result);
      alertsFailed = false;
    } catch (_) {
      alertsFailed = true;
    }
  }

  void refresh() {
    if (result.now.date != date) {
      result = evaluate(p, date);
      remind();
      notifyListeners();
    }
  }

  /// Redraws after an unsaved setup choice such as the language.
  void touch() => notifyListeners();

  void select(int i) {
    tab = i;
    notifyListeners();
  }

  Future<void> save(
    Profile draft,
    String action, {
    int? expected,
    bool replace = false,
  }) async {
    if (busy || expected != null && expected != revision) {
      throw StateError('Reopen and try again');
    }
    busy = true;
    try {
      final next = draft.copy()
        ..audit.add('${DateTime.now().toUtc().toIso8601String()} · $action');
      final report = evaluate(next, frozen ?? today(next.rules));
      // Keep a fixed copy of each receipt that a payment counts towards.
      next.locked.removeWhere((a) => !report.applied.containsKey(a.id));
      if (next.ready) {
        for (final a in report.assessments) {
          if (report.applied.containsKey(a.id) &&
              !next.locked.any((x) => x.id == a.id)) {
            next.locked.add(a);
          }
        }
      }
      await db.save(id, next, revision);
      final reschedule =
          id == 'personal' &&
          (next.notifications || p.notifications || replace);
      p = next;
      result = report;
      revision++;
      if (reschedule) {
        try {
          await alerts?.sync(p, result);
          alertsFailed = false;
        } catch (_) {
          alertsFailed = true;
        }
      }
      notifyListeners();
    } finally {
      busy = false;
    }
  }

  Future<void> payment(Entry e, int expected) async {
    if (p.events.any((x) => x.id == e.id)) return;
    if (e.type != 'Zakat payment' ||
        native(e.amount, e.unit) <= zero ||
        before(date, e.date)) {
      throw const FormatException('Check amount and date');
    }
    if (e.link.isNotEmpty) {
      final a = result.assessments.firstWhere((a) => a.id == e.link);
      if (before(e.date, a.date) ||
          q(e.credit) > result.balance(a) ||
          q(e.credit) <= zero) {
        throw const FormatException('Review allocation');
      }
    }
    final draft = p.copy();
    draft.events.add(e);
    if (e.account.isNotEmpty && e.source != 'Linked') {
      final after = evaluate(draft, date);
      if (after.gaps
          .difference(result.gaps)
          .any((g) => g.contains('Insufficient eligible funds'))) {
        throw const FormatException('Check payment account and date');
      }
    }
    await save(draft, 'Record payment', expected: expected);
  }

  /// Replaces the personal journal with a restored backup, from any screen.
  Future<void> adopt(Profile restored) async {
    if (busy) throw StateError('Reopen and try again');
    if (id != 'personal') {
      final loaded = await db.load('personal');
      id = 'personal';
      revision = loaded?.$2 ?? 0;
      p = loaded?.$1 ?? initial.copy();
    }
    tab = 0;
    await save(restored, 'Restore', replace: true);
  }

  Future<void> erase() async {
    if (id == 'personal' && p.notifications) {
      try {
        await alerts?.sync(Profile(), result);
      } catch (_) {
        // A notification failure must not prevent local deletion.
      }
    }
    await db.delete(id);
    await open();
  }
}
