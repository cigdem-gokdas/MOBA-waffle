import 'dart:ui';

import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../scene_art.dart';
import 'tap_target.dart';

/// Service bell standing on the counter (code-drawn). Greens up when there is
/// a waffle on the board.
class ServeButton extends TapTarget {
  ServeButton() : super(Layout.serveButton);

  @override
  void onTap() => game.serve(this);

  @override
  void paintBody(Canvas canvas, Rect r) {
    final active = game.session.board.hasWaffle;
    final cx = r.center.dx;
    final baseY = r.bottom - 44;
    softShadow(
      canvas,
      Rect.fromCenter(center: Offset(cx, baseY + 4), width: 104, height: 22),
      alpha: 0.38,
      blur: 6,
    );
    // base plate
    inkOval(
      canvas,
      Rect.fromCenter(center: Offset(cx, baseY), width: 98, height: 22),
      kMetal,
      stroke: 4,
    );
    // dome
    final body = active ? const Color(0xFF39B45F) : const Color(0xFF8FB89B);
    final dome = Path()
      ..moveTo(cx - 40, baseY - 2)
      ..cubicTo(cx - 40, baseY - 56, cx + 40, baseY - 56, cx + 40, baseY - 2)
      ..close();
    inkPath(canvas, dome, body, stroke: 4.5);
    canvas.drawPath(
      Path()
        ..moveTo(cx - 26, baseY - 14)
        ..quadraticBezierTo(cx - 28, baseY - 34, cx - 12, baseY - 38),
      Paint()
        ..color = const Color(0x88FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    // knob
    inkOval(
      canvas,
      Rect.fromCenter(center: Offset(cx, baseY - 40), width: 16, height: 12),
      kMetalLight,
      stroke: 3,
    );
    labelPlate(
      canvas,
      Tr.serve,
      Offset(cx, r.bottom - 14),
      maxWidth: r.width - 4,
      size: 18,
      height: 26,
    );
  }
}
