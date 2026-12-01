import 'dart:math';

import 'package:flutter/material.dart';

/// Turkish flag drawn in code (3:2). Proportions per the Turkish Flag Law /
/// TS 2002, in units of G = flag height:
/// field red #E30A17, width 1.5G; crescent outer circle diameter 0.5G centered
/// 0.5G from the hoist; inner circle diameter 0.4G whose center is 1/16G to
/// the right of the outer one; star circumscribed circle diameter 0.25G, one
/// point facing the hoist, its left point 0.0154G past the line joining the
/// crescent tips, toward the hoist (i.e. inside the crescent's opening).
class TurkishFlag extends StatelessWidget {
  const TurkishFlag({super.key, this.height = 40});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: height * 1.5,
    height: height,
    child: const CustomPaint(painter: TurkishFlagPainter()),
  );
}

class TurkishFlagPainter extends CustomPainter {
  const TurkishFlagPainter();

  static const Color red = Color(0xFFE30A17);

  /// Crescent geometry in units of G.
  static const double outerR = 0.25, innerR = 0.2;
  static const double outerCx = 0.5, innerCx = 0.5 + 1 / 16;
  static const double starR = 0.125;

  /// x of the crescent tips (intersection of the two circles), in G.
  static double get tipX =>
      (outerR * outerR -
          innerR * innerR +
          innerCx * innerCx -
          outerCx * outerCx) /
      (2 * (innerCx - outerCx));

  /// The star's left point intrudes 0.0154G past the tip line toward the
  /// hoist; equivalently its circle starts E = 1/3G from the inner circle's
  /// left edge (0.3625G + 1/3G = 0.6958G), giving a centre at ~0.8208G.
  static double get starCx => tipX - 0.0154 + starR;

  @override
  void paint(Canvas canvas, Size size) {
    final g = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = red);
    final white = Paint()..color = Colors.white;
    final cy = g / 2;
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(
        Rect.fromCircle(center: Offset(outerCx * g, cy), radius: outerR * g),
      ),
      Path()..addOval(
        Rect.fromCircle(center: Offset(innerCx * g, cy), radius: innerR * g),
      ),
    );
    canvas.drawPath(crescent, white);

    final star = Path();
    final c = Offset(starCx * g, cy);
    for (var i = 0; i < 10; i++) {
      final r = (i.isEven ? starR : starR * 0.381966) * g;
      final a = pi + i * pi / 5; // vertex 0 points toward the hoist
      final p = c + Offset(cos(a) * r, sin(a) * r);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
