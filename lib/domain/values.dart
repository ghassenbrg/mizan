import 'package:hijri/hijri_calendar.dart';
import 'package:rational/rational.dart';
import 'package:timezone/timezone.dart' as tz;
import 'models.dart';

typedef Q = Rational;
final zero = Q.zero, one = Q.fromInt(1);
Q q(String s) {
  if (!RegExp(r'^[-+]?\d{1,40}(\.\d{1,30})?$').hasMatch(s)) {
    throw const FormatException('Enter a decimal number');
  }
  return Q.parse(s);
}

/// Normalises a typed amount to the plain form [q] accepts.
///
/// A comma is a decimal separator in French. Elsewhere it only groups
/// thousands, so "12,50" stays invalid instead of silently becoming 1250.
///
/// With a [unit] that has three decimals, such as TND, "12,500" could mean
/// twelve and a half or twelve thousand five hundred, so it is refused.
String typed(String s, String lang, [String unit = '']) {
  final plain = String.fromCharCodes(
    s.runes.map(
      (n) => switch (n) {
        >= 0xff01 && <= 0xff5e => n - 0xfee0,
        >= 0x660 && <= 0x669 => n - 0x660 + 0x30,
        >= 0x6f0 && <= 0x6f9 => n - 0x6f0 + 0x30,
        _ => n,
      },
    ),
  ).replaceAll(RegExp(r'[\s٬]'), '').replaceAll('٫', '.');
  if (lang == 'fr') return plain.replaceAll(',', '.');
  if (digits(unit) == 3 && RegExp(r'^[-+]?\d{1,3},\d{3}$').hasMatch(plain)) {
    throw const FormatException(
      'Write amounts with a dot for decimals, such as 1234.50',
    );
  }
  return RegExp(r'^[-+]?\d{1,3}(,\d{2,3})*,\d{3}(\.\d+)?$').hasMatch(plain)
      ? plain.replaceAll(',', '')
      : plain;
}

Q minQ(Q a, Q b) => a < b ? a : b;
Q positive(Q a) => a < zero ? zero : a;
int digits(String unit) => switch (unit) {
  'JPY' ||
  'ISK' ||
  'KRW' ||
  'XOF' ||
  'XAF' ||
  'VND' ||
  'CLP' ||
  'BIF' ||
  'DJF' ||
  'GNF' ||
  'KMF' ||
  'PYG' ||
  'RWF' ||
  'UGX' ||
  'VUV' ||
  'XPF' => 0,
  'TND' || 'BHD' || 'IQD' || 'JOD' || 'KWD' || 'LYD' || 'OMR' => 3,
  'Gold' || 'Silver' => 6,
  _ => 2,
};
Q scale(int n) => Q(BigInt.from(10).pow(n));
String decimal(Q x, [int precision = 8]) {
  final n = (x * scale(precision)).round();
  final str = n.abs().toString().padLeft(precision + 1, '0');
  final split = str.length - precision;
  return (n.isNegative ? '-' : '') +
      str.substring(0, split) +
      (precision == 0 ? '' : '.${str.substring(split)}');
}

String compact(Q x) => decimal(
  x,
  15,
).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
String minor(String value, String unit) {
  final raw = q(value) * scale(digits(unit));
  if (!raw.isInteger) {
    throw FormatException('$unit allows ${digits(unit)} decimal places');
  }
  return raw.numerator.toString();
}

Q native(String value, String unit) =>
    Q(BigInt.parse(value)) / scale(digits(unit));
Q rounded(Q x, String unit, [String rounding = 'Half up']) {
  final factor = scale(digits(unit));
  return Q(rounding == 'Up' ? (x * factor).ceil() : (x * factor).round()) /
      factor;
}

String iso(DateTime d) => d.toIso8601String().substring(0, 10);
DateTime civil(String s) {
  final d = DateTime.parse('${s}T00:00:00Z');
  if (iso(d) != s || d.year < 1940 || d.year > 2075) {
    throw const FormatException('Use YYYY-MM-DD, 1940–2075');
  }
  return d;
}

String today(Rules r) => iso(tz.TZDateTime.now(tz.getLocation(r.zone)));
String shift(String s, int days) => iso(civil(s).add(Duration(days: days)));
bool before(String a, String b) => a.compareTo(b) < 0;
HijriCalendar hijri(String s, Rules r) =>
    HijriCalendar.fromDate(civil(shift(s, r.adjustment)));
String hijriLabel(String s, Rules r) => hijri(s, r).toFormat('dd MMMM yyyy');
String gregorian(int y, int m, int d, Rules r) {
  if (y < 1359 ||
      y > 1498 ||
      m < 1 ||
      m > 12 ||
      d < 1 ||
      d > HijriCalendar().getDaysInMonth(y, m)) {
    throw const FormatException('Invalid Hijri date');
  }
  return shift(iso(HijriCalendar().hijriToGregorian(y, m, d)), -r.adjustment);
}

typedef Boundary = ({String date, bool review});

class LunarCalendar {
  final Map<String, String> overrides;
  const LunarCalendar([this.overrides = const {}]);
  Boundary anniversary(String anchor, int years, Rules r) {
    final h = hijri(anchor, r), year = h.hYear + years;
    if (year < 1359 || year > 1498) {
      throw const FormatException('Invalid Hijri date');
    }
    final max = HijriCalendar().getDaysInMonth(year, h.hMonth);
    final manual = overrides['$anchor/$years'];
    return (
      date: manual ?? gregorian(year, h.hMonth, h.hDay > max ? max : h.hDay, r),
      review: manual == null && h.hDay > max,
    );
  }
}

/// The statement a card bill entered on [day] most likely belongs to: the
/// one whose payment falls due next. Its month end, or [day] if that month
/// is still running.
String statementEnd(String day, Account a) {
  final d = civil(day);
  final last = DateTime.utc(d.year, d.month + 1, 0).day;
  final paid = (a.dueDay > last ? last : a.dueDay) < d.day;
  final end = DateTime.utc(d.year, d.month + (paid ? 1 : 0) - a.offset + 1, 0);
  return end.isAfter(d) ? day : iso(end);
}

String dueDate(String end, Account a) {
  final d = civil(end);
  final last = DateTime.utc(d.year, d.month + a.offset + 1, 0).day;
  return iso(
    DateTime.utc(d.year, d.month + a.offset, a.dueDay > last ? last : a.dueDay),
  );
}
