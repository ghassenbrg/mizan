part of 'shell.dart';

class Rosette extends StatelessWidget {
  final Color color;
  final double size;
  const Rosette({super.key, this.color = green, this.size = 36});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _Petals(color));
}

class _Petals extends CustomPainter {
  final Color color;
  _Petals(this.color);
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height / 2);
    c.scale(s.width / 40);
    for (int i = 0; i < 8; i++) {
      final leaf = Path()
        ..moveTo(0, -20)
        ..quadraticBezierTo(9, -12, 0, -4)
        ..quadraticBezierTo(-9, -12, 0, -20);
      c.drawPath(leaf, Paint()..color = color);
      c.rotate(math.pi / 4);
    }
    c.drawCircle(Offset.zero, 2.5, Paint()..color = gold);
  }

  @override
  bool shouldRepaint(_Petals old) => old.color != color;
}

class _Sky extends CustomPainter {
  final bool rtl;
  _Sky(this.rtl);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    if (rtl) {
      c.translate(w, 0);
      c.scale(-1, 1);
    }
    c.drawColor(const Color(0xff00523e), BlendMode.src);
    final moon = Offset(w - 54, 48);
    c.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: moon, radius: 20)),
        Path()..addOval(
          Rect.fromCircle(center: moon + const Offset(7, -6), radius: 19),
        ),
      ),
      Paint()..color = gold,
    );
    for (final (x, y, r) in [
      (92, 27, 3),
      (26, 65, 2),
      (30, 24, 1),
      (115, 58, 1),
      (79, 81, 2),
      (102, 87, 1),
      (20, 100, 1),
    ]) {
      c.save();
      c.translate(w - x, y.toDouble());
      c.drawPath(
        Path()
          ..moveTo(0, -r * 1.6)
          ..lineTo(r * .45, -r * .4)
          ..lineTo(r.toDouble(), 0)
          ..lineTo(r * .45, r * .4)
          ..lineTo(0, r * 1.6)
          ..lineTo(-r * .45, r * .4)
          ..lineTo(-r.toDouble(), 0)
          ..lineTo(-r * .45, -r * .4)
          ..close(),
        Paint()..color = const Color(0xfff3d590),
      );
      c.restore();
    }
    c.drawPath(
      Path()
        ..moveTo(0, h - 34)
        ..cubicTo(w * .32, h - 76, w * .38, h + 20, w, h - 88)
        ..lineTo(w, h)
        ..lineTo(0, h),
      Paint()..color = const Color(0xff17775c),
    );
    c.drawPath(
      Path()
        ..moveTo(0, h - 18)
        ..cubicTo(w * .32, h - 70, w * .68, h + 22, w, h - 53)
        ..lineTo(w, h)
        ..lineTo(0, h),
      Paint()..color = const Color(0xff0c6757),
    );
    c.drawPath(
      Path()
        ..moveTo(0, h - 31)
        ..cubicTo(w * .35, h + 19, w * .68, h - 41, w, h - 15)
        ..lineTo(w, h)
        ..lineTo(0, h),
      Paint()..color = const Color(0xff074c42),
    );
  }

  @override
  bool shouldRepaint(_Sky old) => rtl != old.rtl;
}
