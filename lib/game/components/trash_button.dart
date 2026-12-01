import 'dart:ui';

import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import 'tap_target.dart';

class TrashButton extends TapTarget {
  TrashButton() : super(Layout.trashButton);

  @override
  void onTap() => game.trash(this);

  @override
  void paintBody(Canvas canvas, Rect r) {
    canvas.drawRRect(rr(r, 18), Paint()..color = const Color(0xFF7A7F87));
    canvas.drawRRect(
      rr(r, 18),
      Paint()
        ..color = const Color(0xFF4B4F55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    // little bin icon
    final c = Offset(r.center.dx, r.top + 38);
    final w = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawRect(
      Rect.fromCenter(center: c.translate(0, 6), width: 30, height: 32),
      w,
    );
    canvas.drawRect(
      Rect.fromCenter(center: c.translate(0, -14), width: 40, height: 6),
      w,
    );
    drawText(
      canvas,
      Tr.trash,
      Offset(r.center.dx, r.bottom - 26),
      size: 26,
      color: const Color(0xFFFFFFFF),
    );
  }
}
