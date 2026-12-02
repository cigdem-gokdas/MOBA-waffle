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
  int _bins = -1;
  Picture? _pic;
  Rect? _picRect;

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

  int get binCount {
    if (_bins < 0) {
      _bins = IngredientCatalog.unlocked(game.session.unlockedIds)
          .where(
            (i) =>
                i.category == IngredientCategory.fruit ||
                i.category == IngredientCategory.topping,
          )
          .length;
    }
    return _bins;
  }

  /// The counter is static: drawn once into a cached picture.
  @override
  void render(Canvas canvas) {
    final v = game.visibleRect.inflate(2);
    if (_pic == null || _picRect != v) {
      final rec = PictureRecorder();
      _paintAll(Canvas(rec), v);
      _pic = rec.endRecording();
      _picRect = v;
    }
    canvas.drawPicture(_pic!);
  }

  void _paintAll(Canvas canvas, Rect v) {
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
    // wood-plank front panel
    final fas = Rect.fromLTRB(v.left, front, v.right, v.bottom + 8);
    canvas.drawRect(
      fas,
      Paint()
        ..shader = Gradient.linear(fas.topCenter, fas.bottomCenter, [
          fascia,
          fasciaDark,
        ]),
    );
    final grain = Paint()
      ..color = kInkLine.withValues(alpha: 0.22)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var y = front + 16; y < v.bottom; y += 14) {
      canvas.drawLine(Offset(v.left, y), Offset(v.right, y + 1.5), grain);
    }
    final plank = Paint()
      ..color = kInkLine.withValues(alpha: 0.45)
      ..strokeWidth = 3;
    final p0 = (v.left / 200).floor() * 200.0;
    for (var x = p0; x < v.right; x += 200) {
      canvas.drawLine(Offset(x, front + 10), Offset(x, v.bottom + 8), plank);
      canvas.drawCircle(
        Offset(x + 100, front + 24),
        3,
        Paint()..color = kInkLine.withValues(alpha: 0.5),
      );
    }
    // rounded steel front edge (lip) of the counter top
    final lip = Rect.fromLTRB(v.left - 20, front - 16, v.right + 20, front + 8);
    dropShadow(canvas, rr(lip, 11), dy: 6, blur: 6, alpha: 0.4);
    canvas.drawRRect(
      rr(lip, 11),
      Paint()
        ..shader = Gradient.linear(lip.topCenter, lip.bottomCenter, [
          const Color(0xFFEAF3F7),
          const Color(0xFFB4C7D1),
        ]),
    );
    canvas.drawRRect(
      rr(lip, 11),
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );
    canvas.drawLine(
      Offset(v.left, front - 9),
      Offset(v.right, front - 9),
      Paint()
        ..color = const Color(0xAAFFFFFF)
        ..strokeWidth = 3,
    );
    // sheen across the steel top
    canvas.drawPath(
      Path()
        ..moveTo(v.left + 200, back + 20)
        ..lineTo(v.left + 360, back + 20)
        ..lineTo(v.left + 120, front - 30)
        ..lineTo(v.left - 40, front - 30)
        ..close(),
      Paint()..color = const Color(0x0DFFFFFF),
    );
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

    _emptyPans(canvas);
    _sauceRack(canvas);
    _cups(canvas);
  }

  /// Covered (closed) pans in the bin slots that are not unlocked yet, so
  /// the counter is always one continuous built-in row of pans.
  void _emptyPans(Canvas canvas) {
    for (var i = binCount; i < Layout.binSlots; i++) {
      final r = Layout.binRect(i);
      final inner = panFrame(canvas, r);
      canvas.drawRRect(rr(inner, 8), Paint()..color = const Color(0xFFA9B6BF));
      canvas.drawRRect(
        rr(inner.deflate(6), 6),
        Paint()
          ..color = kMetalLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      // lid handle + rivets
      inkRRect(
        canvas,
        rr(Rect.fromCenter(center: inner.center, width: 46, height: 11), 5),
        kMetalDark,
        stroke: 2.5,
      );
      for (final c in [
        inner.topLeft + const Offset(14, 14),
        inner.topRight + const Offset(-14, 14),
        inner.bottomLeft + const Offset(14, -14),
        inner.bottomRight + const Offset(-14, -14),
      ]) {
        canvas.drawCircle(c, 3, Paint()..color = kMetalDark);
      }
    }
  }

  /// Metal rack the sauce bottles stand on (bar + end posts + back rail).
  void _sauceRack(Canvas canvas) {
    final w = Layout.sauceSlots * (Layout.sauceW + Layout.sauceGap) + 8;
    final bar = Rect.fromLTWH(
      Layout.sauceLeft - 6,
      Layout.sauceTop + Layout.sauceH - 8,
      w,
      22,
    );
    // back rail
    canvas.drawLine(
      Offset(bar.left + 8, bar.top - 26),
      Offset(bar.right - 8, bar.top - 26),
      Paint()
        ..color = kInkLine.withValues(alpha: 0.35)
        ..strokeWidth = 3,
    );
    for (final x in [bar.left + 10, bar.right - 10]) {
      inkRRect(
        canvas,
        rr(Rect.fromLTWH(x - 4, bar.top - 28, 8, 34), 3),
        kMetalDark,
        stroke: 2.5,
      );
    }
    dropShadow(canvas, rr(bar, 7), dy: 6, blur: 6, alpha: 0.3);
    inkRRect(canvas, rr(bar, 7), kMetal, stroke: 3.5);
    canvas.drawRect(
      Rect.fromLTWH(bar.left + 8, bar.top + 4, bar.width - 16, 3),
      Paint()..color = kMetalLight,
    );
    // perforation dots
    for (var x = bar.left + 20; x < bar.right - 12; x += 22) {
      canvas.drawCircle(
        Offset(x, bar.bottom - 6),
        2,
        Paint()..color = kMetalDark.withValues(alpha: 0.7),
      );
    }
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
