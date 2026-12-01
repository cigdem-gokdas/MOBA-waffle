import 'dart:ui';

import '../paint_utils.dart';
import 'ingredient_target.dart';

class SauceBottle extends IngredientTarget {
  SauceBottle(super.item, super.rect);

  @override
  void paintArt(Canvas canvas, Rect r) {
    canvas.drawRRect(
      rr(r.deflate(2), 12),
      Paint()..color = const Color(0x33FFFFFF),
    );
    final art = Rect.fromLTWH(r.left, r.top + 4, r.width, r.height - 30);
    final s = sprite;
    if (s != null) {
      drawSpriteFit(canvas, s, art);
    } else {
      canvas.drawRRect(rr(art.deflate(30), 10), fallbackPaint);
    }
    drawText(
      canvas,
      label,
      Offset(r.center.dx, r.bottom - 14),
      size: 13,
      maxWidth: r.width - 6,
    );
  }
}
