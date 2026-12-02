import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/models/ingredient.dart';
import '../../l10n/strings_tr.dart';
import '../overlay_style.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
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

  /// Çay / Kahve stand on the wall shelf (bigger sprite, name plate).
  bool get isStation => item.id == 'cay' || item.id == 'kahve';

  @override
  void paintBody(Canvas canvas, Rect r) {
    final sel = selected;
    if (sel) {
      // warm glow behind the picked drink
      canvas.drawRRect(
        rr(r.deflate(2), 14),
        Paint()
          ..color = const Color(0x88FFD54A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    final plateH = isStation ? 34.0 : 38.0;
    softShadow(
      canvas,
      Rect.fromCenter(
        center: Offset(r.center.dx, r.bottom - plateH - 6),
        width: r.width * (isStation ? 0.8 : 0.55),
        height: isStation ? 20 : 14,
      ),
      alpha: 0.35,
      blur: 6,
    );
    final art = Rect.fromLTWH(
      r.left + 4,
      r.top + 4,
      r.width - 8,
      r.height - plateH - 8,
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
    labelPlate(
      canvas,
      Tr.ingredientNames[item.id] ?? item.id,
      Offset(r.center.dx, r.bottom - plateH / 2 - 2),
      maxWidth: r.width - 6,
      size: isStation ? 20 : 16,
      minSize: 14,
      height: isStation ? 30 : 28,
    );
    if (sel) {
      canvas.drawRRect(
        rr(r.deflate(2), 14),
        Paint()
          ..color = const Color(0xFF2E9E4F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      final c = Offset(r.right - 16, r.top + 16);
      canvas.drawCircle(c, 12, Paint()..color = const Color(0xFF2E9E4F));
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - 6, c.dy)
          ..lineTo(c.dx - 1.5, c.dy + 5)
          ..lineTo(c.dx + 7, c.dy - 5),
        Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
  }
}
