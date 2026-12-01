import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import 'tap_target.dart';

/// Top-left pause button (120x120 tap target, round ~80 px visual). Works in
/// every phase.
class PauseButton extends TapTarget {
  PauseButton() : super(Layout.pauseButton) {
    priority = 50;
  }

  @override
  void update(double dt) {
    super.update(dt);
    final s = game.hudShift;
    position = Vector2(
      Layout.pauseButton.left + s.dx,
      Layout.pauseButton.top + s.dy,
    );
  }

  @override
  void onTap() => game.pauseGame();

  @override
  void paintBody(Canvas canvas, Rect r) {
    final c = Offset(r.center.dx, 52);
    const d = 40.0;
    canvas.drawCircle(
      c.translate(0, 5),
      d,
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(c, d, Paint()..color = const Color(0xFFFF8A2B));
    canvas.drawCircle(
      c.translate(0, -3),
      d - 8,
      Paint()..color = const Color(0xFFFFA24C),
    );
    canvas.drawCircle(
      c,
      d,
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    final bar = Paint()..color = const Color(0xFFFFFFFF);
    for (final dx in [-11.0, 11.0]) {
      final b = rr(
        Rect.fromCenter(center: c.translate(dx, 0), width: 12, height: 36),
        4,
      );
      canvas.drawRRect(b.inflate(2.5), Paint()..color = kInkLine);
      canvas.drawRRect(b, bar);
    }
  }
}
