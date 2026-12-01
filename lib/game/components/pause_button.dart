import 'dart:ui';

import '../layout.dart';
import '../paint_utils.dart';
import 'tap_target.dart';

/// Top-left pause button (120x120 tap target). Works in every phase.
class PauseButton extends TapTarget {
  PauseButton() : super(Layout.pauseButton);

  @override
  void onTap() => game.pauseGame();

  @override
  void paintBody(Canvas canvas, Rect r) {
    final body = r.deflate(8);
    canvas.drawRRect(rr(body, 24), Paint()..color = const Color(0xCC3B2412));
    canvas.drawRRect(
      rr(body, 24),
      Paint()
        ..color = const Color(0xFFFFE08A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final bar = Paint()..color = const Color(0xFFFFFFFF);
    final c = body.center;
    canvas.drawRRect(
      rr(
        Rect.fromCenter(center: c.translate(-14, 0), width: 14, height: 48),
        4,
      ),
      bar,
    );
    canvas.drawRRect(
      rr(Rect.fromCenter(center: c.translate(14, 0), width: 14, height: 48), 4),
      bar,
    );
  }
}
