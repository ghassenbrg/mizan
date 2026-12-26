import 'dart:convert';
import 'dart:math' as math;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:local_auth/local_auth.dart';
import 'package:timezone/timezone.dart' as tz;
import '../controller.dart';
import '../main.dart' show zoneFor, currencyFor;
import '../data/import.dart';
import '../data/store.dart';
import '../domain/models.dart';
import '../domain/values.dart';
import '../domain/engine.dart';
import '../services/mobile.dart';
import '../services/export.dart';
import '../l10n/strings.dart';
import '../l10n/labels.dart';
part 'setup.dart';
part 'entries.dart';
part 'overview.dart';
part 'settings.dart';
part 'files.dart';
part 'art.dart';

const green = Color(0xff006442),
    ink = Color(0xff092d22),
    gold = Color(0xffe9b75f),
    mint = Color(0xffe2f3ea);
const pad = SizedBox(height: 16);
const small = SizedBox(height: 8);
const figures = [FontFeature.tabularFigures()];
typedef Update = void Function(VoidCallback);

class Shell extends StatefulWidget {
  final Controller c;
  const Shell(this.c, {super.key});
  @override
  State<Shell> createState() => _Shell();
}

class _Shell extends State<Shell> {
  void rebuild(VoidCallback change) => setState(change);
  Controller get c => widget.c;
  Profile get p => c.p;
  Report get report => c.result;
  Position get pos => report.now;
  Rules get rules => p.rules;
  String get base => rules.base;
  String get date => c.result.now.date;
  Strings get t => Strings.of(context)!;
  ColorScheme get colors => Theme.of(context).colorScheme;
  Color get accent => colors.primary;
  int step = 0, sheets = 0;
  String filter = '1Y';
  bool lunar = false, listMode = false;
  late String month = date;
  String tr(String key) {
    final index = const ['fr', 'ar', 'ja'].indexOf(p.lang);
    return index < 0 ? key : translations[key]?[index] ?? key;
  }

  String get school => '${rules.school}${rules.custom ? " · customised" : ""}';
  String money(Q? value, [String? unit]) {
    if (value == null) return '—';
    if (p.masked) return '••••';
    final u = unit ?? base;
    final parts = decimal(value, digits(u)).split('.');
    final main = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '\u2066$main${parts.length > 1 ? ".${parts.last}" : ""} $u\u2069';
  }

  String both(String d) =>
      '${DateFormat.yMMMd(p.lang).format(civil(d))}  ·  ${hijriLabel(d, rules)}';
  void toast(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  /// A snack bar would be drawn underneath an open sheet, so use a dialog there.
  Future<void> problem(String text) async {
    if (sheets == 0) return toast(text);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
          ),
        ],
      ),
    );
  }

  Future<void> guard(Future<void> Function() fn) async {
    try {
      await fn();
    } on FormatException catch (e) {
      await problem(e.message);
    } catch (_) {
      await problem(
        'Could not complete this action. Check your inputs or device permissions.',
      );
    }
  }

  Future<bool> confirm(String title, String message, {String? action}) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr(action ?? t.save)),
            ),
          ],
        ),
      ) ??
      false;
  void close() => Navigator.of(context).pop();
  Future<void> page(
    String title,
    List<Widget> Function(Update) content, {
    bool sheet = false,
  }) async {
    Widget body(BuildContext ctx) => ListenableBuilder(
      listenable: c,
      builder: (_, child) => StatefulBuilder(
        builder: (ctx, update) {
          final list = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (sheet)
                Row(
                  children: [
                    Expanded(child: heading(title)),
                    IconButton(
                      tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
                      onPressed: close,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ...content(update),
              pad,
            ],
          );
          return sheet
              ? Padding(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.viewInsetsOf(ctx).bottom,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                    child: list,
                  ),
                )
              : Scaffold(
                  appBar: AppBar(title: Text(title, maxLines: 2)),
                  body: scroll(list),
                );
        },
      ),
    );
    if (sheet) {
      sheets++;
      try {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: body,
        );
      } finally {
        sheets--;
      }
    } else {
      await Navigator.push<void>(context, MaterialPageRoute(builder: body));
    }
  }

  Widget scroll(Widget body) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: body,
        ),
      ),
    ),
  );
  Widget heading(String label) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 12),
    child: Text(
      tr(label),
      style: const TextStyle(
        fontSize: 22,
        letterSpacing: -.6,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
  Widget hint(String text, {bool warn = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 15,
        height: 1.4,
        color: warn
            ? (colors.brightness == Brightness.dark
                  ? gold
                  : const Color(0xff854709))
            : colors.onSurfaceVariant,
      ),
    ),
  );
  Widget group(List<Widget> children) => Material(
    color: colors.surface,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < children.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
          children[i],
        ],
      ],
    ),
  );
  Widget row(
    String label, {
    String? sub,
    String? value,
    IconData? icon,
    VoidCallback? tap,
    bool selected = false,
  }) {
    final wide =
        MediaQuery.textScalerOf(context).scale(16) > 20 ||
        MediaQuery.sizeOf(context).width < 355 ||
        (value?.length ?? 0) > 19;
    return InkWell(
      onTap: tap,
      child: Container(
        color: selected ? accent.withValues(alpha: .1) : null,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 22, color: accent),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                  if (sub != null && sub.isNotEmpty)
                    Text(
                      sub,
                      style: TextStyle(
                        fontSize: 14,
                        color: colors.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  if (value != null && wide)
                    Text(
                      value,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFeatures: figures,
                      ),
                    ),
                ],
              ),
            ),
            if (value != null && !wide) const SizedBox(width: 8),
            if (value != null && !wide)
              Flexible(
                flex: 1,
                fit: FlexFit.loose,
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,

                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFeatures: figures,
                    ),
                  ),
                ),
              ),
            if (selected)
              Icon(Icons.check_circle, color: accent)
            else if (tap != null)
              Icon(Icons.chevron_right, size: 20, color: colors.outline),
          ],
        ),
      ),
    );
  }

  Widget button(String text, VoidCallback fn, [IconData? icon]) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: FilledButton.icon(
      onPressed: fn,
      icon: icon == null ? null : Icon(icon),
      label: Text(tr(text), textAlign: TextAlign.center),
    ),
  );
  Widget link(String text, VoidCallback fn) => TextButton(
    onPressed: fn,
    child: Text(tr(text), textAlign: TextAlign.center),
  );
  Widget field(
    String label,
    String initial,
    ValueChanged<String> change, {
    bool number = false,
    bool password = false,
    String? key,
    String? help,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: TextFormField(
      key: ValueKey(key ?? label),
      initialValue: initial,
      obscureText: password,
      autocorrect: false,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true, signed: true)
          : null,
      textDirection: number ? TextDirection.ltr : null,
      decoration: InputDecoration(
        labelText: tr(label),
        helperText: help,
        helperMaxLines: 3,
      ),
      onChanged: (s) => change(password ? s : s.trim()),
    ),
  );
  Widget select(
    String label,
    String current,
    Iterable<String> options,
    ValueChanged<String> change, {
    String Function(String)? display,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: DropdownButtonFormField<String>(
      key: ValueKey('$label-$current'),
      isExpanded: true,
      initialValue: current,
      decoration: InputDecoration(labelText: tr(label)),
      items: [
        for (final s in {current, ...options})
          DropdownMenuItem(value: s, child: Text(display?.call(s) ?? tr(s))),
      ],
      onChanged: (v) {
        if (v != null) change(v);
      },
    ),
  );
  Widget toggle(String label, bool value, ValueChanged<bool> change) =>
      SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        title: Text(tr(label)),
        value: value,
        onChanged: change,
      );
  Widget day(
    String label,
    String d,
    ValueChanged<String> change, {
    bool future = false,
  }) => row(
    label,
    sub: both(d),
    icon: Icons.calendar_month_outlined,
    tap: () async {
      final pick = await showDatePicker(
        context: context,
        initialDate: civil(d),
        firstDate: DateTime(1940),
        lastDate: future ? DateTime(2074) : civil(date),
      );
      if (pick != null) change(iso(pick));
    },
  );
  Widget brand() => Row(
    children: [
      Rosette(color: accent),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          c.id == 'demo' ? 'Mizan · Demo' : 'Mizan',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 26,
            letterSpacing: -1,
          ),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    if (!p.ready) return setup();
    return Scaffold(
      appBar: AppBar(
        title: c.tab == 0
            ? brand()
            : Text([t.home, t.wealth, t.calendar, t.settings][c.tab]),
        actions: [
          IconButton(
            tooltip: p.masked ? t.show : t.privacy,
            onPressed: () =>
                guard(() => c.save(p.copy()..masked = !p.masked, 'Privacy')),
            icon: Icon(
              p.masked
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
          ),
          IconButton(
            tooltip: t.reminders,
            onPressed: reminders,
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: IndexedStack(
        index: c.tab,
        children: [
          home(),
          wealth(),
          calendar(),
          settings(),
        ].map(scroll).toList(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: c.tab,
        onDestinationSelected: c.select,
        backgroundColor: colors.surface,
        indicatorColor: accent.withValues(alpha: .13),
        height: 76,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: t.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: t.wealth,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            label: t.calendar,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            label: t.settings,
          ),
        ],
      ),
    );
  }
}
