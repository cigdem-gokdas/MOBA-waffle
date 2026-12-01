import 'dart:ui';

import '../../domain/session/game_session.dart';
import '../../l10n/strings_tr.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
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
    // gastronorm pan sunk into the counter
    final inner = panFrame(canvas, r);
    canvas.save();
    canvas.clipRRect(rr(inner, 8));
    final s = sprite;
    if (s != null) {
      drawSpriteCover(canvas, s, inner);
    } else {
      canvas.drawRect(inner, fallbackPaint);
    }
    if (!filled) {
      canvas.drawRect(inner, Paint()..color = const Color(0xD92B1A0E));
    }
    insetShadow(canvas, inner);
    canvas.restore();
    if (!filled) {
      drawOutlinedText(
        canvas,
        Tr.fillBin,
        Offset(r.center.dx, r.top + (r.height - 30) / 2),
        size: 26,
        color: const Color(0xFFFFE066),
        maxWidth: r.width - 16,
      );
    }
    labelPlate(
      canvas,
      label,
      Offset(r.center.dx, r.bottom - 20),
      maxWidth: r.width - 12,
      size: 17,
      height: 26,
    );
  }
}
