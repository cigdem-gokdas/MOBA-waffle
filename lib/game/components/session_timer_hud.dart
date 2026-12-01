import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import '../waffle_game.dart';

/// Stopwatch icon + MM:SS countdown pill (top HUD strip, right). Pulses red
/// during the last 30 seconds.
class SessionTimerHud extends PositionComponent
    with HasGameReference<WaffleGame> {
  SessionTimerHud()
    : super(
        position: Vector2(Layout.timerHud.left, Layout.timerHud.top),
        size: Vector2(Layout.timerHud.width, Layout.timerHud.height),
        priority: 50,
      );

  double _t = 0;

  String get text {
    final secs = game.session.remainingTime.ceil();
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  bool get low => game.session.remainingTime <= 30;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
    final s = game.hudShift;
    position = Vector2(
      Layout.timerHud.left - game.hudShiftRight,
      Layout.timerHud.top + s.dy,
    );
  }

  @override
  void render(Canvas canvas) {
    final pulse = low ? 0.5 + 0.5 * sin(_t * 7) : 0.0;
    final r = Rect.fromLTWH(0, 0, width, height);
    final pill = rr(
      Rect.fromLTRB(r.left + 24, r.top + 6, r.right, r.bottom - 6),
      22,
    );
    dropShadow(canvas, pill, dy: 4, blur: 4, alpha: 0.3);
    final fill = Color.lerp(
      const Color(0xFF7A4A2A),
      const Color(0xFFD62828),
      pulse,
    )!;
    inkRRect(canvas, pill, fill, stroke: 4);
    _stopwatch(canvas, Offset(30, height / 2), 29, pulse);
    drawOutlinedText(
      canvas,
      text,
      Offset(66 + (width - 66 - 12) / 2, height / 2),
      size: 34,
      color: low
          ? Color.lerp(const Color(0xFFFFFFFF), const Color(0xFFFFD0D0), pulse)!
          : const Color(0xFFFFFFFF),
      maxWidth: width - 66 - 12,
    );
  }

  void _stopwatch(Canvas canvas, Offset c, double rad, double pulse) {
    final k = 1 + 0.06 * pulse;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(k);
    // crown button
    inkRRect(
      canvas,
      rr(Rect.fromCenter(center: Offset(0, -rad - 1), width: 14, height: 9), 3),
      kMetal,
      stroke: 3,
    );
    inkOval(
      canvas,
      Rect.fromCircle(center: Offset.zero, radius: rad),
      const Color(0xFFD4584B),
      stroke: 4,
    );
    inkOval(
      canvas,
      Rect.fromCircle(center: Offset.zero, radius: rad - 6),
      const Color(0xFFFFF4DC),
      stroke: 2.5,
    );
    final tick = Paint()
      ..color = kInkLine
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i += 3) {
      final a = i * pi / 6;
      canvas.drawLine(
        Offset(sin(a), -cos(a)) * (rad - 10),
        Offset(sin(a), -cos(a)) * (rad - 14),
        tick,
      );
    }
    final frac = (game.session.remainingTime / 180).clamp(0.0, 1.0);
    final a = (1 - frac) * 2 * pi;
    canvas.drawLine(
      Offset.zero,
      Offset(sin(a), -cos(a)) * (rad - 11),
      Paint()
        ..color = const Color(0xFFD62828)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset.zero, 3, Paint()..color = kInkLine);
    canvas.restore();
  }
}
