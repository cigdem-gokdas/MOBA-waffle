import 'dart:ui';

import '../paint_utils.dart';
import 'ingredient_target.dart';

/// Fruit / topping tray.
class IngredientBin extends IngredientTarget {
  IngredientBin(super.item, super.rect);

  @override
  void paintArt(Canvas canvas, Rect r) {
    final s = sprite;
    if (s != null) {
      drawSpriteFill(canvas, s, r);
    } else {
      canvas.drawRRect(rr(r, 10), fallbackPaint);
    }
    final band = Rect.fromLTWH(r.left, r.bottom - 46, r.width, 46);
    canvas.drawRRect(rr(band, 8), Paint()..color = const Color(0xAA000000));
    drawLabel(
      canvas,
      label,
      band.center,
      size: 19,
      minSize: 13,
      color: const Color(0xFFFFFFFF),
      maxWidth: r.width - 12,
    );
  }
}
