import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import '../waffle_game.dart';
import '../../l10n/strings_tr.dart';

/// Back of the shop (L0/L1/L3 environment): wall, wainscot, wooden frame with
/// awning, the wall shelf of the Çay/Kahve stations and the drinks fridge
/// body. Everything is drawn in code; wall tones are slightly desaturated so
/// the saturated foreground (counter + objects) pops.
class ShopBackground extends PositionComponent
    with HasGameReference<WaffleGame> {
  ShopBackground()
    : super(size: Vector2(Layout.width, Layout.height), priority: -10);

  static const Color wallTop = Color(0xFFE9CDA6);
  static const Color wallBottom = Color(0xFFD9B089);
  static const Color wainscot = Color(0xFFC08A5C);
  static const Color wood = Color(0xFFA8683A);
  static const Color woodLight = Color(0xFFC98A52);

  @override
  void render(Canvas canvas) {
    final v = game.visibleRect.inflate(2);
    _wall(canvas, v);
    _backShelf(canvas, v);
    _fridge(canvas);
    _frame(canvas, v);
  }

  void _wall(Canvas canvas, Rect v) {
    final wall = Rect.fromLTRB(v.left, v.top, v.right, Layout.counterY + 40);
    gradientRect(canvas, wall, wallTop, wallBottom);
    // soft vertical wallpaper stripes
    final stripe = Paint()..color = const Color(0x12FFFFFF);
    final start = (v.left / 80).floor() * 80.0;
    for (var x = start; x < v.right; x += 160) {
      canvas.drawRect(Rect.fromLTRB(x, wall.top, x + 80, wall.bottom), stripe);
    }
    // wainscot (lower wall panel) with a chair rail
    final wain = Rect.fromLTRB(v.left, 312, v.right, Layout.counterY + 40);
    gradientRect(canvas, wain, wainscot, const Color(0xFFA9714A));
    canvas.drawRect(
      Rect.fromLTRB(v.left, 308, v.right, 316),
      Paint()..color = woodLight,
    );
    canvas.drawLine(
      Offset(v.left, 308),
      Offset(v.right, 308),
      Paint()
        ..color = kInkLine
        ..strokeWidth = 3,
    );
    canvas.drawLine(
      Offset(v.left, 316),
      Offset(v.right, 316),
      Paint()
        ..color = kInkLine.withValues(alpha: 0.7)
        ..strokeWidth = 2,
    );
    final panel = Paint()
      ..color = kInkLine.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var x = start; x < v.right; x += 150) {
      canvas.drawRRect(rr(Rect.fromLTWH(x + 14, 330, 122, 80), 8), panel);
    }
    // darker floor of the wall under the counter's back edge
    canvas.drawRect(
      Rect.fromLTRB(v.left, Layout.counterY - 26, v.right, Layout.counterY),
      Paint()
        ..shader = Gradient.linear(
          Offset(0, Layout.counterY - 26),
          Offset(0, Layout.counterY),
          [const Color(0x00000000), const Color(0x33000000)],
        ),
    );
  }

  /// Wooden wall shelf under the Çay / Kahve stations.
  void _backShelf(Canvas canvas, Rect v) {
    final shelf = Rect.fromLTRB(
      v.left,
      Layout.stationShelf.top,
      Layout.stationShelf.right,
      Layout.stationShelf.bottom,
    );
    dropShadow(canvas, rr(shelf, 6), dy: 10, blur: 9, alpha: 0.28);
    inkRRect(canvas, rr(shelf, 6), woodLight, stroke: 4);
    canvas.drawRect(
      Rect.fromLTWH(shelf.left, shelf.top + 3, shelf.width, 4),
      Paint()..color = const Color(0x55FFFFFF),
    );
    for (final x in [60.0, 240.0]) {
      final b = Path()
        ..moveTo(x, shelf.bottom)
        ..lineTo(x + 26, shelf.bottom)
        ..lineTo(x, shelf.bottom + 34)
        ..close();
      inkPath(canvas, b, wood, stroke: 3);
    }
  }

  void _fridge(Canvas canvas) {
    final f = Layout.fridge;
    final body = rr(f, 14);
    softShadow(
      canvas,
      Rect.fromLTWH(f.left - 6, Layout.counterY - 8, f.width + 12, 26),
      alpha: 0.35,
      blur: 8,
    );
    dropShadow(canvas, body, dy: 6, blur: 10, alpha: 0.25);
    // cabinet
    inkRRect(canvas, body, const Color(0xFF5F95A8), stroke: 5);
    // sign
    final sign = Rect.fromLTWH(f.left + 8, f.top + 6, f.width - 16, 30);
    inkRRect(canvas, rr(sign, 9), const Color(0xFFFFF1D0), stroke: 3.5);
    drawText(
      canvas,
      Tr.drinksSign,
      sign.center,
      size: 22,
      maxWidth: sign.width - 12,
      weight: FontWeight.w900,
    );
    // glass interior
    final glass = Rect.fromLTRB(
      f.left + 8,
      f.top + 40,
      f.right - 8,
      f.bottom - 6,
    );
    canvas.drawRRect(
      rr(glass, 8),
      Paint()
        ..shader = Gradient.linear(glass.topCenter, glass.bottomCenter, [
          const Color(0xFFCFE6EC),
          const Color(0xFF9CC4D0),
        ]),
    );
    canvas.save();
    canvas.clipRRect(rr(glass, 8));
    insetShadow(canvas, glass, depth: 20, a: 0.35);
    canvas.restore();
    // glass shelves (one under each row of tiles)
    for (var r = 0; r < 2; r++) {
      final y = Layout.drinksTop + (r + 1) * (Layout.drinkH + 2) - 2;
      final shelf = Rect.fromLTRB(glass.left, y, glass.right, y + 7);
      canvas.drawRect(shelf, Paint()..color = const Color(0xFFE8F4F7));
      canvas.drawLine(
        Offset(shelf.left, shelf.bottom),
        Offset(shelf.right, shelf.bottom),
        Paint()
          ..color = kInkLine.withValues(alpha: 0.6)
          ..strokeWidth = 2.5,
      );
    }
    canvas.drawRRect(
      rr(glass, 8),
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  /// Wooden frame (posts + top beam) and the striped awning that carries the
  /// HUD strip.
  void _frame(Canvas canvas, Rect v) {
    // posts on the extreme left/right of the visible area
    for (final left in [true, false]) {
      final post = left
          ? Rect.fromLTWH(v.left, v.top, 14, Layout.counterY - v.top)
          : Rect.fromLTWH(v.right - 14, v.top, 14, Layout.counterY - v.top);
      inkRRect(canvas, rr(post, 3), wood, stroke: 3.5);
    }
    // top beam
    final beam = Rect.fromLTRB(v.left, v.top - 8, v.right, 84);
    final beamPaint = Paint()
      ..shader = Gradient.linear(beam.topCenter, beam.bottomCenter, [
        woodLight,
        wood,
      ]);
    dropShadow(canvas, rr(beam, 0), dy: 8, blur: 8, alpha: 0.35);
    canvas.drawRect(beam, beamPaint);
    canvas.drawLine(
      Offset(beam.left, beam.bottom),
      Offset(beam.right, beam.bottom),
      Paint()
        ..color = kInkLine
        ..strokeWidth = 5,
    );
    final grain = Paint()
      ..color = kInkLine.withValues(alpha: 0.18)
      ..strokeWidth = 2;
    for (var i = 0; i < 4; i++) {
      final y = 14 + i * 17.0;
      canvas.drawLine(Offset(beam.left, y), Offset(beam.right, y + 2), grain);
    }
    // awning scallops hanging under the beam
    const sw = 70.0;
    final start = (v.left / sw).floor() * sw;
    var i = 0;
    for (var x = start; x < v.right; x += sw, i++) {
      final stripe = Path()
        ..moveTo(x, 84)
        ..lineTo(x + sw, 84)
        ..lineTo(x + sw, 94)
        ..arcToPoint(
          Offset(x, 94),
          radius: const Radius.circular(sw * 0.9),
          clockwise: true,
        )
        ..close();
      inkPath(
        canvas,
        stripe,
        i.isEven ? const Color(0xFFE5483C) : const Color(0xFFFFF1D0),
        stroke: 3,
      );
    }
  }
}

/// Faint reflections over the fridge glass, drawn above the bottles.
class FridgeGlass extends PositionComponent {
  FridgeGlass()
    : super(size: Vector2(Layout.width, Layout.height), priority: 12);

  @override
  void render(Canvas canvas) {
    final f = Layout.fridge;
    final glass = Rect.fromLTRB(
      f.left + 8,
      f.top + 40,
      f.right - 8,
      f.bottom - 6,
    );
    canvas.save();
    canvas.clipRRect(rr(glass, 8));
    final p = Paint()..color = const Color(0x22FFFFFF);
    for (final dx in [40.0, 130.0]) {
      final w = dx == 40.0 ? 34.0 : 16.0;
      canvas.drawPath(
        Path()
          ..moveTo(glass.left + dx, glass.top)
          ..lineTo(glass.left + dx + w, glass.top)
          ..lineTo(glass.left + dx + w - 80, glass.bottom)
          ..lineTo(glass.left + dx - 80, glass.bottom)
          ..close(),
        p,
      );
    }
    canvas.restore();
    // door handle
    final h = rr(Rect.fromLTWH(glass.left + 3, glass.center.dy - 36, 7, 72), 3);
    inkRRect(canvas, h, kMetalLight, stroke: 2);
  }
}
