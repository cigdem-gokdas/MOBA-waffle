import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';

const Color kInk = Color(0xFF3B2412);
const Color kCream = Color(0xFFFFF4DC);
const Color kWood = Color(0xFFB9803F);
const Color kWoodDark = Color(0xFF8A5A26);

/// Font family used for all code-drawn text. `null` = platform default
/// (production). Headless tests/screenshots set it to a loaded real font so
/// text metrics are realistic.
String? gameFontFamily;

TextStyle gameTextStyle({
  required double size,
  Color? color,
  FontWeight weight = FontWeight.w700,
  double? height,
  Paint? foreground,
}) => TextStyle(
  fontFamily: gameFontFamily,
  fontSize: size,
  fontWeight: weight,
  color: foreground == null ? color : null,
  foreground: foreground,
  height: height,
);

/// Draws [s] with [at] as its center (or top-left when [centered] is false).
/// One line; if it is wider than [maxWidth] the font shrinks (never "...").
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
  TextPainter build(double fs) => TextPainter(
    text: TextSpan(
      text: s,
      style: gameTextStyle(size: fs, color: color, weight: weight),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  var fs = size;
  var tp = build(fs);
  if (maxWidth != null) {
    while (tp.width > maxWidth && fs > 6) {
      fs -= 0.5;
      tp = build(fs);
    }
  }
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
      style: gameTextStyle(size: size, weight: weight),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  return tp.size;
}

/// Result of [fitLabel].
class LabelFit {
  const LabelFit(this.painter, this.fontSize);
  final TextPainter painter;
  final double fontSize;
  Size get size => painter.size;
  bool get truncated => painter.didExceedMaxLines;
}

/// Lays [s] out centered in a box [maxWidth] wide: wraps to at most
/// [maxLines] lines at [size]; if it does not fit, the font shrinks (down to
/// [minSize], then further as a last resort) instead of truncating. The text is
/// NEVER cut off with dots.
LabelFit fitLabel(
  String s, {
  double size = 16,
  double minSize = 14,
  Color color = kInk,
  FontWeight weight = FontWeight.w700,
  required double maxWidth,
  int maxLines = 2,
  double? maxHeight,
  TextAlign align = TextAlign.center,
}) {
  TextPainter build(double fs, int lines) => TextPainter(
    text: TextSpan(
      text: s,
      style: gameTextStyle(
        size: fs,
        color: color,
        weight: weight,
        height: 1.05,
      ),
    ),
    textAlign: align,
    textDirection: TextDirection.ltr,
    maxLines: lines,
  )..layout(maxWidth: maxWidth);

  // TextPainter silently splits a word that is wider than the box (e.g.
  // "Limona/ta"), so check each word on its own at the candidate size.
  final words = s.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  bool wordTooWide(double fs) => words.any((w) {
    final p = TextPainter(
      text: TextSpan(
        text: w,
        style: gameTextStyle(size: fs, color: color, weight: weight),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    return p.width > maxWidth + 0.5;
  });

  bool bad(TextPainter t) =>
      t.didExceedMaxLines ||
      wordTooWide(t.text!.style!.fontSize!) ||
      (maxHeight != null && t.height > maxHeight);

  // Prefer one line when it still reads at (almost) the full size; otherwise
  // wrap at the largest size that fits [maxLines] lines.
  if (maxLines > 1) {
    var f1 = size;
    var one = build(f1, 1);
    while (bad(one) && f1 > max(minSize, size - 2)) {
      f1 -= 0.5;
      one = build(f1, 1);
    }
    if (!bad(one)) return LabelFit(one, f1);
  }
  var fs = size;
  var tp = build(fs, maxLines);
  while (bad(tp) && fs > minSize) {
    fs -= 0.5;
    tp = build(fs, maxLines);
  }
  // last resort: keep shrinking below minSize rather than truncating
  while (bad(tp) && fs > 6) {
    fs -= 0.5;
    tp = build(fs, maxLines);
  }
  return LabelFit(tp, fs);
}

/// Draws a label from [fitLabel] centered on [center].
void drawLabel(
  Canvas canvas,
  String s,
  Offset center, {
  double size = 16,
  double minSize = 14,
  Color color = kInk,
  FontWeight weight = FontWeight.w700,
  required double maxWidth,
  int maxLines = 2,
  double? maxHeight,
}) {
  final f = fitLabel(
    s,
    size: size,
    minSize: minSize,
    color: color,
    weight: weight,
    maxWidth: maxWidth,
    maxLines: maxLines,
    maxHeight: maxHeight,
  );
  f.painter.paint(canvas, center - Offset(f.size.width / 2, f.size.height / 2));
}
