import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import '../waffle_game.dart';
import '../../l10n/strings_tr.dart';

/// Back of the shop (L0/L1/L3 environment): wall + wainscot, a framed shop
/// window onto the garden, the wooden shelf of the Çay/Kahve stations, the
/// drinks fridge body, wooden pillars, the awning with string lights and the
/// "MOBA WAFFLE" sign. Everything is code-drawn, purely decorative and drawn
/// once into a cached [Picture] (re-recorded only when the visible area
/// changes).
class ShopBackground extends PositionComponent
    with HasGameReference<WaffleGame> {
  ShopBackground()
    : super(size: Vector2(Layout.width, Layout.height), priority: -10);

  static const Color wallTop = Color(0xFFEBD3AE);
  static const Color wallBottom = Color(0xFFDDB68F);
  static const Color wainscot = Color(0xFFC08A5C);
  static const Color wood = Color(0xFFA8683A);
  static const Color woodLight = Color(0xFFC98A52);

  /// Window onto the garden, behind the three customers.
  static const Rect window = Rect.fromLTWH(296, 112, 908, 196);

  Sprite? _garden;
  Picture? _pic;
  Rect? _picRect;

  @override
  Future<void> onLoad() async {
    _garden = await game.spriteFor('assets/images/menu/menu_background.png');
  }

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
    _wall(canvas, v);
    _window(canvas);
    _lights(canvas, v);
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
      canvas.drawRRect(rr(Rect.fromLTWH(x + 14, 330, 122, 64), 8), panel);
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

  /// Shop window: the garden of the menu art, blurred and slightly
  /// desaturated so the foreground pops, framed in wood.
  void _window(Canvas canvas) {
    final outer = window.inflate(10);
    dropShadow(canvas, rr(outer, 14), dy: 8, blur: 10, alpha: 0.3);
    inkRRect(canvas, rr(outer, 14), wood, stroke: 5);
    canvas.drawRRect(
      rr(outer.deflate(4), 11),
      Paint()
        ..color = const Color(0x44FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final glass = rr(window, 8);
    canvas.save();
    canvas.clipRRect(glass);
    final g = _garden;
    if (g != null) {
      final box = window.inflate(24);
      final iw = g.srcSize.x, ih = g.srcSize.y;
      final k = max(box.width / iw, box.height / ih);
      final src = Rect.fromCenter(
        center: Offset(iw / 2, ih * 0.52),
        width: box.width / k,
        height: box.height / k,
      );
      const sat = 0.62;
      canvas.drawImageRect(
        g.image,
        src,
        box,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..imageFilter = ImageFilter.blur(sigmaX: 5, sigmaY: 5)
          ..colorFilter = const ColorFilter.matrix([
            0.213 + 0.787 * sat,
            0.715 - 0.715 * sat,
            0.072 - 0.072 * sat,
            0,
            0, //
            0.213 - 0.213 * sat,
            0.715 + 0.285 * sat,
            0.072 - 0.072 * sat,
            0,
            0, //
            0.213 - 0.213 * sat,
            0.715 - 0.715 * sat,
            0.072 + 0.928 * sat,
            0,
            0, //
            0, 0, 0, 1, 0,
          ]),
      );
      canvas.drawRect(window, Paint()..color = const Color(0x30FFF4DC));
    } else {
      gradientRect(
        canvas,
        window,
        const Color(0xFFBFE3F0),
        const Color(0xFFA6CE8A),
      );
    }
    // glass sheen
    final sheen = Paint()..color = const Color(0x1AFFFFFF);
    for (final dx in [60.0, 330.0, 640.0]) {
      canvas.drawPath(
        Path()
          ..moveTo(window.left + dx, window.top)
          ..lineTo(window.left + dx + 70, window.top)
          ..lineTo(window.left + dx - 10, window.bottom)
          ..lineTo(window.left + dx - 80, window.bottom)
          ..close(),
        sheen,
      );
    }
    canvas.restore();
    // wooden mullions between the three customer columns
    for (final i in [1, 2]) {
      final x = Layout.slotsLeft + i * Layout.slotWidth;
      inkRRect(
        canvas,
        rr(Rect.fromLTWH(x - 6, window.top - 4, 12, window.height + 8), 3),
        woodLight,
        stroke: 3,
      );
    }
    canvas.drawRRect(
      glass,
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    // sill with two small potted plants
    final sill = Rect.fromLTWH(
      window.left - 18,
      window.bottom + 10,
      window.width + 36,
      14,
    );
    dropShadow(canvas, rr(sill, 5), dy: 6, blur: 6, alpha: 0.28);
    inkRRect(canvas, rr(sill, 5), woodLight, stroke: 3.5);
    canvas.drawRect(
      Rect.fromLTWH(sill.left + 6, sill.top + 3, sill.width - 12, 3),
      Paint()..color = const Color(0x55FFFFFF),
    );
    _plant(canvas, Offset(window.left + 10, sill.top));
    _plant(canvas, Offset(window.right - 30, sill.top));
  }

  void _plant(Canvas canvas, Offset base) {
    final pot = Path()
      ..moveTo(base.dx - 15, base.dy - 22)
      ..lineTo(base.dx + 15, base.dy - 22)
      ..lineTo(base.dx + 11, base.dy)
      ..lineTo(base.dx - 11, base.dy)
      ..close();
    for (final a in [-0.7, -0.25, 0.25, 0.7]) {
      canvas.save();
      canvas.translate(base.dx, base.dy - 22);
      canvas.rotate(a);
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(-12, -26, 0, -44)
        ..quadraticBezierTo(12, -26, 0, 0);
      inkPath(canvas, leaf, const Color(0xFF58A83E), stroke: 2.5);
      canvas.restore();
    }
    inkPath(canvas, pot, const Color(0xFFD9694A), stroke: 3);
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
    canvas.drawLine(
      Offset(shelf.left, shelf.top + 11),
      Offset(shelf.right, shelf.top + 11),
      Paint()
        ..color = kInkLine.withValues(alpha: 0.25)
        ..strokeWidth = 2,
    );
    for (final x in [70.0, 240.0]) {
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
    canvas.drawRRect(
      rr(f.deflate(4), 11),
      Paint()
        ..color = const Color(0x44FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // lit header sign
    final sign = Rect.fromLTWH(f.left + 8, f.top + 6, f.width - 16, 30);
    canvas.drawRRect(
      rr(sign.inflate(4), 12),
      Paint()
        ..color = const Color(0x99FFE9A0)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    inkRRect(canvas, rr(sign, 9), const Color(0xFF2E7FC1), stroke: 3.5);
    canvas.drawRRect(
      rr(Rect.fromLTWH(sign.left + 3, sign.top + 3, sign.width - 6, 9), 5),
      Paint()..color = const Color(0x44FFFFFF),
    );
    drawOutlinedText(
      canvas,
      Tr.drinksSign,
      sign.center,
      size: 21,
      maxWidth: sign.width - 14,
      outlineWidth: 4,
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
          const Color(0xFFD4EAF0),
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

  /// Wooden frame (pillars + top beam), the striped awning with string
  /// lights, and the "MOBA WAFFLE" sign.
  void _frame(Canvas canvas, Rect v) {
    // pillars at the extreme left/right of the visible area, each with a
    // slim glass partition on its inner side
    for (final left in [true, false]) {
      final pw = 30.0;
      final post = left
          ? Rect.fromLTWH(v.left, v.top, pw, Layout.counterY - v.top)
          : Rect.fromLTWH(v.right - pw, v.top, pw, Layout.counterY - v.top);
      final glass = left
          ? Rect.fromLTWH(post.right, 104, 12, Layout.counterY - 104)
          : Rect.fromLTWH(post.left - 12, 104, 12, Layout.counterY - 104);
      canvas.drawRect(glass, Paint()..color = const Color(0x44CFEFF7));
      canvas.drawRect(
        glass,
        Paint()
          ..color = kInkLine.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      dropShadow(canvas, rr(post, 3), dy: 0, blur: 6, alpha: 0.3);
      inkRRect(canvas, rr(post, 3), wood, stroke: 3.5);
      canvas.drawRect(
        Rect.fromLTWH(post.left + 6, post.top + 90, 5, post.height - 100),
        Paint()..color = const Color(0x33FFFFFF),
      );
      // capital + base blocks
      for (final y in [104.0, Layout.counterY - 22]) {
        inkRRect(
          canvas,
          rr(Rect.fromLTWH(post.left - 3, y, post.width + 6, 18), 4),
          woodLight,
          stroke: 3,
        );
      }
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
    _sign(canvas);
  }

  /// String lights draped under the awning (like the menu art).
  void _lights(Canvas canvas, Rect v) {
    const seg = 190.0;
    final start = (v.left / seg).floor() * seg;
    final wire = Paint()
      ..color = kInkLine.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const cols = [
      Color(0xFFFFE27A),
      Color(0xFFFFC857),
      Color(0xFFFFF3B0),
      Color(0xFFFFD166),
    ];
    var n = 0;
    for (var x = start; x < v.right; x += seg) {
      final a = Offset(x, 100),
          c = Offset(x + seg / 2, 128),
          b = Offset(x + seg, 100);
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(c.dx, c.dy, b.dx, b.dy),
        wire,
      );
      for (var k = 1; k < 5; k++) {
        final t = k / 5;
        final px =
            (1 - t) * (1 - t) * a.dx + 2 * (1 - t) * t * c.dx + t * t * b.dx;
        final py =
            (1 - t) * (1 - t) * a.dy + 2 * (1 - t) * t * c.dy + t * t * b.dy;
        final col = cols[n++ % cols.length];
        canvas.drawCircle(
          Offset(px, py + 9),
          11,
          Paint()
            ..color = col.withValues(alpha: 0.5)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        inkOval(
          canvas,
          Rect.fromCenter(center: Offset(px, py + 8), width: 9, height: 13),
          col,
          stroke: 1.8,
        );
      }
    }
  }

  /// Wooden "MOBA WAFFLE" sign hanging in the middle of the beam.
  void _sign(Canvas canvas) {
    final r = Rect.fromCenter(
      center: const Offset(Layout.width / 2, 44),
      width: 330,
      height: 56,
    );
    for (final dx in [-120.0, 120.0]) {
      canvas.drawLine(
        Offset(r.center.dx + dx, r.top - 8),
        Offset(r.center.dx + dx, r.top + 6),
        Paint()
          ..color = kInkLine
          ..strokeWidth = 3,
      );
    }
    dropShadow(canvas, rr(r, 12), dy: 5, blur: 6, alpha: 0.3);
    inkRRect(canvas, rr(r, 12), const Color(0xFFFFF1D0), stroke: 4.5);
    canvas.drawRRect(
      rr(r.deflate(6), 8),
      Paint()
        ..color = const Color(0xFFE5483C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    // waffle emblem
    final em = Offset(r.left + 36, r.center.dy);
    inkOval(
      canvas,
      Rect.fromCircle(center: em, radius: 17),
      const Color(0xFFE8A93E),
      stroke: 3,
    );
    final g = Paint()
      ..color = kInkLine
      ..strokeWidth = 2;
    canvas.drawLine(em.translate(-11, 0), em.translate(11, 0), g);
    canvas.drawLine(em.translate(0, -11), em.translate(0, 11), g);
    drawText(
      canvas,
      Tr.appTitle,
      Offset(r.center.dx + 20, r.center.dy),
      size: 30,
      weight: FontWeight.w900,
      color: const Color(0xFFB32B22),
      maxWidth: r.width - 90,
    );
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
    final p = Paint()..color = const Color(0x26FFFFFF);
    for (final dx in [40.0, 130.0, 250.0]) {
      final w = dx == 40.0 ? 34.0 : (dx == 130.0 ? 16.0 : 24.0);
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
