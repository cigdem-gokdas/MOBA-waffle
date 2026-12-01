import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

const Color kInk = Color(0xFF3B2412);
const Color kCream = Color(0xFFFFF4DC);
const Color kWood = Color(0xFFB9803F);
const Color kWoodDark = Color(0xFF8A5A26);

/// Draws [s] with [at] as its center (or top-left when [centered] is false).
void drawText(
  Canvas canvas,
  String s,
  Offset at, {
  double size = 16,
  Color color = kInk,
  FontWeight weight = FontWeight.w700,
  double? maxWidth,
  bool centered = true,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(color: color, fontSize: size, fontWeight: weight),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth ?? double.infinity);
  final o = centered ? at - Offset(tp.width / 2, tp.height / 2) : at;
  tp.paint(canvas, o);
}

/// Draws [sprite] scaled to fit inside [box] keeping its aspect ratio.
void drawSpriteFit(Canvas canvas, Sprite sprite, Rect box) {
  final iw = sprite.srcSize.x, ih = sprite.srcSize.y;
  final k = min(box.width / iw, box.height / ih);
  final w = iw * k, h = ih * k;
  sprite.render(
    canvas,
    position: Vector2(box.center.dx - w / 2, box.center.dy - h / 2),
    size: Vector2(w, h),
  );
}

/// Draws [sprite] stretched over [box].
void drawSpriteFill(Canvas canvas, Sprite sprite, Rect box) {
  sprite.render(
    canvas,
    position: Vector2(box.left, box.top),
    size: Vector2(box.width, box.height),
  );
}

RRect rr(Rect r, double radius) =>
    RRect.fromRectAndRadius(r, Radius.circular(radius));

/// Size of [s] when laid out on one line at [size].
Size measureText(String s, double size, {FontWeight weight = FontWeight.w700}) {
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(fontSize: size, fontWeight: weight),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  return tp.size;
}

/// Draws a centered label that wraps to at most [maxLines] lines; if it still
/// does not fit, the font shrinks (down to [minSize]) instead of truncating.
void drawLabel(
  Canvas canvas,
  String s,
  Offset center, {
  double size = 16,
  double minSize = 11,
  Color color = kInk,
  FontWeight weight = FontWeight.w700,
  required double maxWidth,
  int maxLines = 2,
}) {
  TextPainter build(double fs, {String? ellipsis}) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        color: color,
        fontSize: fs,
        fontWeight: weight,
        height: 1.05,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: ellipsis,
  )..layout(maxWidth: maxWidth);

  var fs = size;
  var tp = build(fs);
  while (tp.didExceedMaxLines && fs > minSize) {
    fs -= 1;
    tp = build(fs);
  }
  if (tp.didExceedMaxLines) tp = build(fs, ellipsis: '…');
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}
