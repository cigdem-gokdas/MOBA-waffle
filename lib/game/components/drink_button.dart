import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/models/ingredient.dart';
import '../../l10n/strings_tr.dart';
import '../overlay_style.dart';
import '../paint_utils.dart';
import 'tap_target.dart';

/// Fridge drink button, or the Çay / Kahve station (via [spritePath]).
class DrinkButton extends TapTarget {
  DrinkButton(this.item, super.rect, {String? spritePath})
    : spritePath = spritePath ?? item.assetPath;

  final Ingredient item;
  final String spritePath;
  Sprite? _sprite;

  bool get selected => game.session.selectedDrink == item.id;

  @override
  Future<void> onLoad() async {
    _sprite = await game.spriteFor(spritePath);
  }

  @override
  void onTap() => game.tapDrink(item.id, this);

  @override
  void paintBody(Canvas canvas, Rect r) {
    canvas.drawRRect(rr(r, 14), Paint()..color = const Color(0x44FFFFFF));
    final art = Rect.fromLTWH(
      r.left + 6,
      r.top + 6,
      r.width - 12,
      r.height - 50,
    );
    final s = _sprite;
    if (s != null) {
      drawSpriteFit(canvas, s, art);
    } else {
      canvas.drawRRect(
        rr(art.deflate(10), 10),
        Paint()..color = overlayColor(item.id),
      );
    }
    drawLabel(
      canvas,
      Tr.ingredientNames[item.id] ?? item.id,
      Offset(r.center.dx, r.bottom - 22),
      size: 18,
      minSize: 12,
      maxWidth: r.width - 8,
    );
    if (selected) {
      canvas.drawRRect(
        rr(r.deflate(2), 14),
        Paint()
          ..color = const Color(0xFF2E9E4F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
    }
  }
}
