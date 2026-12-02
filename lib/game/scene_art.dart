import 'dart:math';
import 'dart:ui' show Gradient;

import 'package:flame/components.dart' show Sprite;
import 'package:flutter/painting.dart' hide Gradient;

import 'paint_utils.dart';

/// Shared "cartoon" drawing helpers for the code-drawn environment: thick
/// dark-brown outlines, soft drop shadows, warm palette.
const Color kInkLine = Color(0xFF3B2414);
const Color kPlate = Color(0xFFFFF1D0);
const Color kMetal = Color(0xFFB9C4CD);
const Color kMetalDark = Color(0xFF8795A1);
const Color kMetalLight = Color(0xFFE4EBF0);

/// Soft elliptical contact shadow below an object whose footprint is [foot].
void softShadow(
  Canvas canvas,
  Rect foot, {
  double alpha = 0.32,
  double blur = 9,
}) {
  canvas.drawOval(
    foot,
    Paint()
      ..color = const Color(0xFF2A160A).withValues(alpha: alpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );
}

/// Soft rectangular drop shadow (offset down) under [r].
void dropShadow(
  Canvas canvas,
  RRect r, {
  double dy = 8,
  double blur = 10,
  double alpha = 0.3,
}) {
  canvas.drawRRect(
    r.shift(Offset(0, dy)),
    Paint()
      ..color = const Color(0xFF2A160A).withValues(alpha: alpha)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );
}

/// Filled shape with a thick ink outline.
void inkRRect(
  Canvas canvas,
  RRect r,
  Color fill, {
  double stroke = 4,
  Color ink = kInkLine,
}) {
  canvas.drawRRect(r, Paint()..color = fill);
  canvas.drawRRect(
    r,
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round,
  );
}

void inkPath(
  Canvas canvas,
  Path p,
  Color fill, {
  double stroke = 4,
  Color ink = kInkLine,
}) {
  canvas.drawPath(p, Paint()..color = fill);
  canvas.drawPath(
    p,
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round,
  );
}

void inkOval(
  Canvas canvas,
  Rect r,
  Color fill, {
  double stroke = 4,
  Color ink = kInkLine,
}) {
  canvas.drawOval(r, Paint()..color = fill);
  canvas.drawOval(
    r,
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke,
  );
}

/// Vertical two-stop gradient fill of [r].
void gradientRect(Canvas canvas, Rect r, Color top, Color bottom) {
  canvas.drawRect(
    r,
    Paint()
      ..shader = Gradient.linear(r.topCenter, r.bottomCenter, [top, bottom]),
  );
}

/// Text with a dark outline (cartoon style).
void drawOutlinedText(
  Canvas canvas,
  String s,
  Offset center, {
  double size = 24,
  Color color = const Color(0xFFFFFFFF),
  Color outline = kInkLine,
  double outlineWidth = 5,
  double? maxWidth,
  FontWeight weight = FontWeight.w900,
}) {
  var fs = size;
  TextPainter build(Paint? stroke) => TextPainter(
    text: TextSpan(
      text: s,
      style: gameTextStyle(
        size: fs,
        weight: weight,
        color: color,
        foreground: stroke,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  if (maxWidth != null) {
    while (build(null).width > maxWidth && fs > 8) {
      fs -= 1;
    }
  }
  final o = build(
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineWidth
      ..strokeJoin = StrokeJoin.round
      ..color = outline,
  );
  final f = build(null);
  final off = center - Offset(f.width / 2, f.height / 2);
  o.paint(canvas, off);
  f.paint(canvas, off);
}

/// Cream label plate ("Hamur", "Çilek", ...) with ink outline, centered.
/// The text wraps to at most [maxLines] lines and then shrinks (never "...").
/// [height] is the minimum plate height; two-line labels grow the plate.
/// Returns the plate rect.
Rect labelPlate(
  Canvas canvas,
  String text,
  Offset center, {
  double maxWidth = 120,
  double size = 18,
  double minSize = 14,
  double height = 28,
  int maxLines = 2,
  Color fill = kPlate,
}) {
  final f = fitLabel(
    text,
    size: size,
    minSize: minSize,
    maxWidth: maxWidth - 12,
    maxLines: maxLines,
    weight: FontWeight.w800,
  );
  final w = min(maxWidth, f.size.width + 16);
  final h = max(height, f.size.height + 8);
  final r = Rect.fromCenter(center: center, width: w, height: h);
  dropShadow(canvas, rr(r, 8), dy: 3, blur: 3, alpha: 0.25);
  inkRRect(canvas, rr(r, 8), fill, stroke: 3);
  f.painter.paint(
    canvas,
    r.center - Offset(f.size.width / 2, f.size.height / 2),
  );
  return r;
}

/// Draws [sprite] filling [box] while keeping its aspect ratio (center crop).
void drawSpriteCover(Canvas canvas, Sprite sprite, Rect box) {
  final iw = sprite.srcSize.x, ih = sprite.srcSize.y;
  final k = max(box.width / iw, box.height / ih);
  final sw = box.width / k, sh = box.height / k;
  final src = Rect.fromCenter(
    center: Offset(iw / 2, ih / 2),
    width: sw,
    height: sh,
  );
  canvas.drawImageRect(
    sprite.image,
    src,
    box,
    Paint()..filterQuality = FilterQuality.medium,
  );
}

/// Inner shadow along the top and left of [r] (sunk-in look). Call with the
/// canvas clipped to the pan's shape.
void insetShadow(Canvas canvas, Rect r, {double depth = 26, double a = 0.55}) {
  final dark = const Color(0xFF1C0E05).withValues(alpha: a);
  final clear = const Color(0x001C0E05);
  canvas.drawRect(
    Rect.fromLTWH(r.left, r.top, r.width, depth),
    Paint()
      ..shader = Gradient.linear(r.topCenter, r.topCenter.translate(0, depth), [
        dark,
        clear,
      ]),
  );
  canvas.drawRect(
    Rect.fromLTWH(r.left, r.top, depth, r.height),
    Paint()
      ..shader = Gradient.linear(
        r.centerLeft,
        r.centerLeft.translate(depth, 0),
        [dark, clear],
      ),
  );
  // subtle lighter lip at the bottom/right (light from top-left)
  final light = const Color(0xFFFFFFFF).withValues(alpha: 0.10);
  canvas.drawRect(
    Rect.fromLTWH(r.left, r.bottom - 6, r.width, 6),
    Paint()..color = light,
  );
}

/// Gastronorm-style pan: metal frame sunk into the counter. [inner] is the
/// content area (returned for the caller to paint into).
Rect panFrame(Canvas canvas, Rect r, {double frame = 6}) {
  final outer = rr(r.deflate(1), 12);
  // recess: dark cut-out in the counter around the pan + soft contact shadow
  canvas.drawRRect(
    outer.inflate(3),
    Paint()
      ..color = const Color(0x66000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  canvas.drawRRect(outer.inflate(2), Paint()..color = const Color(0x77000000));
  inkRRect(canvas, outer, kMetal, stroke: 3.5);
  // metal rim highlight (double line)
  canvas.drawRRect(
    rr(r.deflate(1 + frame * 0.45), 10),
    Paint()
      ..color = kMetalLight.withValues(alpha: 0.95)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );
  canvas.drawRRect(
    rr(r.deflate(frame - 0.5), 9),
    Paint()
      ..color = kMetalDark.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );
  return r.deflate(frame + 1);
}
