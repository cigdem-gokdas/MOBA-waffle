import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/models/ingredient.dart';
import '../../l10n/strings_tr.dart';
import '../overlay_style.dart';
import '../paint_utils.dart';
import 'tap_target.dart';

/// Shared base of fruit/topping bins and sauce bottles: one tap adds the
/// ingredient to the waffle on the board. Created only for unlocked items.
abstract class IngredientTarget extends TapTarget {
  IngredientTarget(this.item, super.rect);

  final Ingredient item;
  Sprite? sprite;

  String get label => Tr.ingredientNames[item.id] ?? item.id;
  bool get added => game.session.board.extras.contains(item.id);

  @override
  Future<void> onLoad() async {
    sprite = await game.spriteFor(item.assetPath);
  }

  @override
  void onTap() => game.tapIngredient(item.id, this);

  /// Draws the artwork inside [art].
  void paintArt(Canvas canvas, Rect art);

  @override
  void paintBody(Canvas canvas, Rect r) {
    paintArt(canvas, r);
    if (added) {
      canvas.drawRRect(
          rr(r.deflate(2), 10),
          Paint()
            ..color = const Color(0xFF2E9E4F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5);
      final c = Offset(r.right - 22, r.top + 22);
      canvas.drawCircle(c, 14, Paint()..color = const Color(0xFF2E9E4F));
      canvas.drawPath(
          Path()
            ..moveTo(c.dx - 7, c.dy)
            ..lineTo(c.dx - 2, c.dy + 6)
            ..lineTo(c.dx + 8, c.dy - 6),
          Paint()
            ..color = const Color(0xFFFFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round);
    }
  }

  Paint get fallbackPaint => Paint()..color = overlayColor(item.id);
}
