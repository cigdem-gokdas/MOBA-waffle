import 'dart:ui';

import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import 'tap_target.dart';

class ServeButton extends TapTarget {
  ServeButton() : super(Layout.serveButton);

  @override
  void onTap() => game.serve(this);

  @override
  void paintBody(Canvas canvas, Rect r) {
    final active = game.session.board.hasWaffle;
    canvas.drawRRect(
      rr(r, 18),
      Paint()
        ..color = active ? const Color(0xFF2E9E4F) : const Color(0xFF7FA68A),
    );
    canvas.drawRRect(
      rr(r, 18),
      Paint()
        ..color = const Color(0xFF1B6B36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    drawText(
      canvas,
      Tr.serve,
      r.center,
      size: 32,
      color: const Color(0xFFFFFFFF),
    );
  }
}
