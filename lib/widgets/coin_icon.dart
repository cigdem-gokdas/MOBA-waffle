import 'package:flutter/material.dart';

/// Code-drawn gold coin.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 24});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _CoinPainter());
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFB8860B));
    canvas.drawCircle(c, r * 0.88, Paint()..color = const Color(0xFFFFC53D));
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..color = const Color(0xFFE09A00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.14,
    );
    canvas.drawCircle(
      c.translate(-r * 0.3, -r * 0.3),
      r * 0.12,
      Paint()..color = const Color(0xCCFFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
