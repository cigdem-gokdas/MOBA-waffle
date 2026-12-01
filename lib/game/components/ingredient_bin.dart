import 'dart:ui';

import '../../domain/session/game_session.dart';
import '../../l10n/strings_tr.dart';
import '../paint_utils.dart';
import 'ingredient_target.dart';

/// Fruit / topping tray. Starts empty (dimmed, "Doldur" hint); a tap during
/// prep fills it for the rest of the run. After prep it adds to the waffle.
class IngredientBin extends IngredientTarget {
  IngredientBin(super.item, super.rect);

  bool get filled => game.session.binFilled(item.id);

  @override
  void onTap() {
    if (game.session.phase == SessionPhase.prep) {
      game.fillBin(item.id, this);
    } else {
      super.onTap();
    }
  }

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
    if (!filled) {
      canvas.drawRRect(rr(r, 10), Paint()..color = const Color(0xCC2B1A0E));
      drawText(
        canvas,
        Tr.fillBin,
        Offset(r.center.dx, r.top + (r.height - 46) / 2),
        size: 26,
        color: const Color(0xFFFFE066),
      );
    }
  }
}
