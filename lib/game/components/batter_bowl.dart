import 'dart:ui';

import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import 'tap_target.dart';

/// "Hamur" bowl (code-drawn). Tapping it starts cooking, same as the machine.
class BatterBowl extends TapTarget {
  BatterBowl() : super(Layout.dough);

  @override
  void onTap() => game.tapMachine(this);

  @override
  void paintBody(Canvas canvas, Rect r) {
    canvas.drawRRect(rr(r, 20), Paint()..color = const Color(0xFFE8C98F));
    canvas.drawRRect(
      rr(r, 20),
      Paint()
        ..color = kWoodDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final bowl = Rect.fromCenter(
      center: r.center.translate(0, 10),
      width: r.width - 40,
      height: r.width - 40,
    );
    canvas.drawOval(bowl, Paint()..color = const Color(0xFFBFC7CF));
    canvas.drawOval(bowl.deflate(14), Paint()..color = const Color(0xFFFFF1C9));
    drawText(canvas, Tr.dough, Offset(r.center.dx, r.top + 30), size: 28);
  }
}
