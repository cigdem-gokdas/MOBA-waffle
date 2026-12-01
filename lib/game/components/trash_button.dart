import 'dart:ui';

import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import 'tap_target.dart';

/// Metal trash can on the counter (code-drawn).
class TrashButton extends TapTarget {
  TrashButton() : super(Layout.trashButton);

  @override
  void onTap() => game.trash(this);

  @override
  void paintBody(Canvas canvas, Rect r) {
    final cx = r.center.dx;
    final bottom = r.bottom - 32;
    softShadow(
      canvas,
      Rect.fromCenter(center: Offset(cx, bottom + 2), width: 92, height: 20),
      alpha: 0.38,
      blur: 6,
    );
    final body = Path()
      ..moveTo(cx - 36, bottom - 62)
      ..lineTo(cx - 29, bottom)
      ..lineTo(cx + 29, bottom)
      ..lineTo(cx + 36, bottom - 62)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = Gradient.linear(
          Offset(cx - 36, 0),
          Offset(cx + 36, 0),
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
    for (final dx in [-14.0, 0.0, 14.0]) {
      canvas.drawLine(
        Offset(cx + dx, bottom - 50),
        Offset(cx + dx * 0.8, bottom - 10),
        Paint()
          ..color = kInkLine.withValues(alpha: 0.45)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    // lid + handle
    inkRRect(
      canvas,
      rr(
        Rect.fromCenter(center: Offset(cx, bottom - 68), width: 88, height: 14),
        6,
      ),
      kMetalDark,
      stroke: 4,
    );
    inkRRect(
      canvas,
      rr(
        Rect.fromCenter(center: Offset(cx, bottom - 80), width: 26, height: 11),
        5,
      ),
      kMetal,
      stroke: 3.5,
    );
    labelPlate(
      canvas,
      Tr.trash,
      Offset(cx, r.bottom - 14),
      maxWidth: r.width - 4,
      size: 18,
      height: 26,
    );
  }
}
