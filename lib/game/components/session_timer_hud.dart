import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';
import '../waffle_game.dart';

/// Compact MM:SS countdown pill, top-left.
class SessionTimerHud extends PositionComponent
    with HasGameReference<WaffleGame> {
  SessionTimerHud()
    : super(
        position: Vector2(Layout.timerHud.left, Layout.timerHud.top),
        size: Vector2(Layout.timerHud.width, Layout.timerHud.height),
        priority: 50,
      );

  String get text {
    final secs = game.session.remainingTime.ceil();
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void render(Canvas canvas) {
    final r = Rect.fromLTWH(0, 0, width, height);
    final low = game.session.remainingTime <= 10;
    canvas.drawRRect(rr(r, 21), Paint()..color = const Color(0xCC3B2412));
    drawText(
      canvas,
      text,
      r.center,
      size: 30,
      color: low ? const Color(0xFFFF6B6B) : const Color(0xFFFFFFFF),
    );
  }
}
