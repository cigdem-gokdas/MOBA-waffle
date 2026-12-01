import 'dart:ui';

import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import 'tap_target.dart';

/// "Hamur" batter bowl (code-drawn: big metal bowl + ladle). Tapping it starts
/// cooking, same as the machine.
class BatterBowl extends TapTarget {
  BatterBowl() : super(Layout.dough);

  @override
  void onTap() => game.tapMachine(this);

  @override
  void paintBody(Canvas canvas, Rect r) {
    final cx = r.center.dx;
    final rimY = r.top + 112;
    softShadow(
      canvas,
      Rect.fromCenter(center: Offset(cx, r.top + 292), width: 170, height: 34),
      alpha: 0.38,
      blur: 8,
    );
    // foot
    inkRRect(
      canvas,
      rr(
        Rect.fromCenter(
          center: Offset(cx, r.top + 280),
          width: 100,
          height: 22,
        ),
        8,
      ),
      kMetalDark,
      stroke: 3.5,
    );
    // body
    final body = Path()
      ..moveTo(cx - 92, rimY)
      ..cubicTo(cx - 100, rimY + 90, cx - 70, rimY + 150, cx - 52, rimY + 160)
      ..lineTo(cx + 52, rimY + 160)
      ..cubicTo(cx + 70, rimY + 150, cx + 100, rimY + 90, cx + 92, rimY)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = Gradient.linear(
          Offset(cx - 92, 0),
          Offset(cx + 92, 0),
          [kMetalDark, kMetalLight, kMetal, kMetalDark],
          [0.0, 0.3, 0.65, 1.0],
        ),
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeJoin = StrokeJoin.round,
    );
    // rim
    final rim = Rect.fromCenter(
      center: Offset(cx, rimY),
      width: 188,
      height: 58,
    );
    inkOval(canvas, rim, kMetal, stroke: 4.5);
    final batter = rim.deflate(8);
    inkOval(canvas, batter, const Color(0xFFFFF0C4), stroke: 3);
    // batter swirl
    canvas.drawArc(
      batter.deflate(14),
      0.4,
      3.6,
      false,
      Paint()
        ..color = const Color(0xFFF1D79A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    // ladle: handle leaning out of the bowl + cup resting inside
    final handle = Path()
      ..moveTo(cx + 40, rimY - 4)
      ..lineTo(cx - 56, r.top + 30);
    canvas.drawPath(
      handle,
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      handle,
      Paint()
        ..color = kMetalLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    inkOval(
      canvas,
      Rect.fromCenter(center: Offset(cx + 44, rimY - 2), width: 44, height: 28),
      kMetal,
      stroke: 4,
    );
    // highlight on the metal
    canvas.drawRRect(
      rr(Rect.fromLTWH(cx - 76, rimY + 30, 9, 70), 4),
      Paint()..color = const Color(0x66FFFFFF),
    );
    labelPlate(
      canvas,
      Tr.dough,
      Offset(cx, rimY + 98),
      maxWidth: 150,
      size: 28,
      height: 40,
    );
  }
}
