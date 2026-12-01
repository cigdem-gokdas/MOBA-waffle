import 'dart:ui';

import 'package:flame/components.dart';

import '../../data/ingredient_catalog.dart';
import '../../domain/models/ingredient.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import '../waffle_game.dart';

/// L4: the counter across the full visible width. Light top surface with a
/// back rail, a dark front fascia and a soft shadow, plus the static pieces
/// that sit on it (sauce rack bar, paper cups). It is drawn above the
/// customers so their lower body is hidden behind it.
class ShopCounter extends PositionComponent with HasGameReference<WaffleGame> {
  ShopCounter()
    : super(size: Vector2(Layout.width, Layout.height), priority: 5);

  static const Color top = Color(0xFFB8CFD8);
  static const Color topFront = Color(0xFF9DB8C4);
  static const Color fascia = Color(0xFF6B3F25);
  static const Color fasciaDark = Color(0xFF4A2A18);

  Sprite? _cupSmall;
  Sprite? _cupLarge;
  int _sauces = -1;

  @override
  Future<void> onLoad() async {
    _cupSmall = await game.spriteFor('assets/images/ui/cup_small.png');
    _cupLarge = await game.spriteFor('assets/images/ui/cup_large.png');
  }

  int get sauceCount {
    if (_sauces < 0) {
      _sauces = IngredientCatalog.unlocked(game.session.unlockedIds)
          .where((i) => i.category == IngredientCategory.sauce)
          .length;
    }
    return _sauces;
  }

  @override
  void render(Canvas canvas) {
    final v = game.visibleRect.inflate(2);
    const back = Layout.counterY;
    const front = Layout.counterFrontY;

    // shadow cast on the wall by the counter's back rail
    // counter top
    final surface = Rect.fromLTRB(v.left, back, v.right, front);
    canvas.drawRect(
      surface,
      Paint()
        ..shader = Gradient.linear(
          surface.topCenter,
          surface.bottomCenter,
          [top, const Color(0xFFC3D8E0), topFront],
          [0.0, 0.45, 1.0],
        ),
    );
    // perspective hints: faint converging seams
    final seam = Paint()
      ..color = const Color(0x14FFFFFF)
      ..strokeWidth = 3;
    final cx = Layout.width / 2;
    final seamStart = ((v.left - cx) / 220).floor() * 220.0;
    for (var x = seamStart; x < v.right - cx + 220; x += 220) {
      canvas.drawLine(
        Offset(cx + x * 0.80, back),
        Offset(cx + x * 1.18, front),
        seam,
      );
    }
    // back rail (raised lip against the wall)
    final rail = Rect.fromLTRB(v.left, back, v.right, back + 14);
    canvas.drawRect(
      rail,
      Paint()
        ..shader = Gradient.linear(rail.topCenter, rail.bottomCenter, [
          const Color(0xFF7FA0AE),
          const Color(0xFF9DBAC6),
        ]),
    );
    canvas.drawLine(
      Offset(v.left, back),
      Offset(v.right, back),
      Paint()
        ..color = kInkLine
        ..strokeWidth = 5,
    );
    canvas.drawLine(
      Offset(v.left, back + 14),
      Offset(v.right, back + 14),
      Paint()
        ..color = kInkLine.withValues(alpha: 0.35)
        ..strokeWidth = 2,
    );
    // front bevel highlight + fascia
    canvas.drawRect(
      Rect.fromLTRB(v.left, front - 12, v.right, front),
      Paint()..color = const Color(0xFFD9E8EE),
    );
    final fas = Rect.fromLTRB(v.left, front, v.right, v.bottom + 8);
    canvas.drawRect(
      fas,
      Paint()
        ..shader = Gradient.linear(fas.topCenter, fas.bottomCenter, [
          fascia,
          fasciaDark,
        ]),
    );
    canvas.drawLine(
      Offset(v.left, front),
      Offset(v.right, front),
      Paint()
        ..color = kInkLine
        ..strokeWidth = 6,
    );
    canvas.drawLine(
      Offset(v.left, front - 12),
      Offset(v.right, front - 12),
      Paint()
        ..color = kInkLine.withValues(alpha: 0.45)
        ..strokeWidth = 2,
    );
    // fascia planks
    final plank = Paint()
      ..color = kInkLine.withValues(alpha: 0.28)
      ..strokeWidth = 3;
    final p0 = (v.left / 180).floor() * 180.0;
    for (var x = p0; x < v.right; x += 180) {
      canvas.drawLine(Offset(x, front + 6), Offset(x, v.bottom + 8), plank);
    }
    // soft edge shadow of the counter top at the very sides (vignette)
    for (final left in [true, false]) {
      final r = left
          ? Rect.fromLTWH(v.left, back, 60, front - back)
          : Rect.fromLTWH(v.right - 60, back, 60, front - back);
      canvas.drawRect(
        r,
        Paint()
          ..shader = Gradient.linear(
            left ? r.centerLeft : r.centerRight,
            left ? r.centerRight : r.centerLeft,
            [const Color(0x30000000), const Color(0x00000000)],
          ),
      );
    }

    _sauceRack(canvas);
    _cups(canvas);
  }

  /// Metal rack bar the sauce bottles stand on.
  void _sauceRack(Canvas canvas) {
    final n = sauceCount.clamp(1, Layout.sauceSlots);
    final w = n * (Layout.sauceW + Layout.sauceGap) + 8;
    final bar = Rect.fromLTWH(
      Layout.sauceLeft - 6,
      Layout.sauceTop + Layout.sauceH - 8,
      w,
      20,
    );
    dropShadow(canvas, rr(bar, 7), dy: 6, blur: 6, alpha: 0.3);
    inkRRect(canvas, rr(bar, 7), kMetal, stroke: 3.5);
    canvas.drawRect(
      Rect.fromLTWH(bar.left + 8, bar.top + 4, bar.width - 16, 3),
      Paint()..color = kMetalLight,
    );
  }

  void _cups(Canvas canvas) {
    final r = Layout.cupsDecor;
    softShadow(
      canvas,
      Rect.fromLTWH(r.left + 4, r.bottom - 14, r.width - 8, 20),
      alpha: 0.35,
      blur: 6,
    );
    final large = _cupLarge;
    final small = _cupSmall;
    if (large != null && small != null) {
      drawSpriteFit(
        canvas,
        large,
        Rect.fromLTWH(r.left + 2, r.top + 4, r.width * 0.56, r.height - 14),
      );
      drawSpriteFit(
        canvas,
        small,
        Rect.fromLTWH(
          r.left + r.width * 0.5,
          r.top + r.height * 0.42,
          r.width * 0.5,
          r.height * 0.52,
        ),
      );
    } else {
      inkRRect(
        canvas,
        rr(Rect.fromLTWH(r.left + 8, r.top + 20, 52, r.height - 40), 8),
        kPlate,
        stroke: 3,
      );
      inkRRect(
        canvas,
        rr(Rect.fromLTWH(r.left + 58, r.top + 56, 46, r.height - 70), 8),
        kPlate,
        stroke: 3,
      );
    }
  }
}
