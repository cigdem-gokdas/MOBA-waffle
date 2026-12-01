import 'dart:ui';

import '../paint_utils.dart';
import '../scene_art.dart';
import 'ingredient_target.dart';

/// Sauce bottle standing in the rack on the back of the counter.
class SauceBottle extends IngredientTarget {
  SauceBottle(super.item, super.rect);

  @override
  void paintArt(Canvas canvas, Rect r) {
    softShadow(
      canvas,
      Rect.fromCenter(
        center: Offset(r.center.dx, r.bottom - 8),
        width: r.width * 0.72,
        height: 18,
      ),
      alpha: 0.38,
      blur: 6,
    );
    final art = Rect.fromLTWH(r.left, r.top + 2, r.width, r.height - 8);
    final s = sprite;
    if (s != null) {
      drawSpriteFit(canvas, s, art);
    } else {
      canvas.drawRRect(rr(art.deflate(30), 10), fallbackPaint);
    }
    labelPlate(
      canvas,
      label,
      Offset(r.center.dx, r.bottom - 38),
      maxWidth: r.width - 10,
      size: 14,
      minSize: 10,
      height: 22,
    );
  }
}
