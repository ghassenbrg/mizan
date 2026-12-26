import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mizan/l10n/labels.dart';

/// Text that reads the same in every language, and values that are stored
/// or compared but never shown.
const universal = {
  'Mizan', 'UTC', 'CSV', 'PDF', 'ECB', 'OK', 'Cube', //
  'Europe/Berlin', 'YYYY-MM-DD', 'Helvetica',
  'Keep', 'Restart', 'Review', 'Up', 'Half up',
  'Mask', 'Zakat payment', 'Authority', 'Lower', 'Uncovered', 'Immediate',
  'None', 'Itemised', 'Bill only', 'Detailed', 'Automatic', 'Savings',
  'Cards', 'Payments', 'Existing bank debit',
  'English', 'Français', 'PayPay Card', 'Rakuten Card', 'Check excluded',
  'Insufficient', 'Metal', 'Import ',
};

bool worded(String s) =>
    (RegExp(r'^[A-Z“][a-z’ ]').hasMatch(s) ||
        // A sentence that starts with a figure or a placeholder.
        RegExp(r'^(\{\d\}|\d)').hasMatch(s) &&
            RegExp(r'[a-z]{3}').hasMatch(s)) &&
    !s.contains(r'$') &&
    // A time zone identifier.
    !RegExp(r'^[A-Z][A-Za-z_]+/[A-Za-z_]+$').hasMatch(s);

void main() {
  final shown = <String>{};
  final literal = RegExp(
    r'''(?<![\w])'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)"''',
  );
  for (final file in [
    ...Directory('lib/ui').listSync().whereType<File>(),
    File('lib/main.dart'),
    File('lib/services/export.dart'),
    File('lib/services/mobile.dart'),
  ]) {
    for (final line in file.readAsLinesSync()) {
      final code = line.trimLeft();
      if (code.startsWith('//') || code.startsWith('import ')) continue;
      for (final m in literal.allMatches(line)) {
        final s = (m[1] ?? m[2]!)
            .replaceAll(r"\'", "'")
            .replaceAll(r'\n', '\n');
        if (worded(s)) shown.add(s);
      }
    }
  }
  // Text handed straight to tr(), whatever it looks like.
  final direct = RegExp(
    r'''\btr\(\s*(?:[^,'"]*\?\s*)?(['"])((?:(?!\1)[^\\\n])*)\1(?:\s*:\s*(['"])((?:(?!\3)[^\\\n])*)\3)?''',
  );
  for (final file in Directory('lib/ui').listSync().whereType<File>()) {
    for (final m in direct.allMatches(file.readAsStringSync())) {
      for (final s in [m[2], m[4]]) {
        if (s != null && s.isNotEmpty && !s.contains(r'$')) shown.add(s);
      }
    }
  }
  final raised = <String>{};
  final thrown = RegExp(
    r'''(?:FormatException|StateError)\(\s*'((?:[^'\\\n]|\\.)*)''',
  );
  for (final file in Directory(
    'lib',
  ).listSync(recursive: true).whereType<File>()) {
    if (!file.path.endsWith('.dart')) continue;
    for (final m in thrown.allMatches(file.readAsStringSync())) {
      if (!m[1]!.contains(r'$')) raised.add(m[1]!.replaceAll(r"\'", "'"));
    }
  }

  test('Every text on screen has a translation', () {
    final missing =
        {
            ...shown.difference(universal),
            ...raised,
            ...plain.keys,
            ...plain.values,
            for (final (_, text) in issues) text,
          }.where((s) {
            if (translations.containsKey(s)) return false;
            // A plain-English value is reached through its code.
            if (plain.containsValue(s)) return false;
            return !issues.any((i) => i.$1.hasMatch(s));
          }).toList()
          ..sort();
    final out = Platform.environment['MIZAN_MISSING'];
    if (out != null) File(out).writeAsStringSync(missing.join('\n'));
    expect(missing, isEmpty, reason: missing.join('\n'));
  });

  test('Translations are complete and keep their placeholders', () {
    final holes = RegExp(r'\{\d\}');
    for (final MapEntry(:key, :value) in translations.entries) {
      expect(value.length, 3, reason: key);
      final wanted = holes.allMatches(key).map((m) => m[0]).toSet();
      for (final text in value) {
        expect(text.trim(), isNotEmpty, reason: key);
        expect(
          holes.allMatches(text).map((m) => m[0]).toSet(),
          wanted,
          reason: key,
        );
      }
    }
  });

  test('Messages from the engine become sentences', () {
    String read(String raw) {
      for (final (pattern, text) in issues) {
        final m = pattern.firstMatch(raw);
        if (m != null) {
          var out = text;
          for (int i = 1; i <= m.groupCount; i++) {
            out = out.replaceAll('{${i - 1}}', m[i]!);
          }
          return out;
        }
      }
      return plain[raw] ?? raw;
    }

    expect(
      read('Gold / JPY'),
      'There is no price for Gold in JPY on this date. Add one.',
    );
    expect(read('EUR · stale since 2026-01-02'), contains('2026-01-02'));
    expect(read('Reconcile Main · -3500 JPY'), contains('-3500 JPY'));
    expect(
      read('Possible interruption · price change · -1 EUR'),
      contains('-1 EUR'),
    );
    expect(read('250 EUR → 500 EUR'), contains('500 EUR'));
    expect(read('TND allows 3 decimal places'), startsWith('TND amounts'));
    expect(read('Enter a decimal number'), 'Enter a number, such as 1250.50');
  });
}
