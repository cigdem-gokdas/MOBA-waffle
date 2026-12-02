import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart' show Sprite, Vector2;

import '../data/ingredient_catalog.dart';
import '../domain/models/ingredient.dart';

/// Procedurally drawn, flat-cartoon toppings and sauces for the waffle.
///
/// Everything is drawn once into a normalized [kWaffleW] x [kWaffleH] canvas
/// (the waffle ellipse fills it), cached as a [Picture] per ingredient set and
/// scaled to wherever it is needed: the cutting board and the order bubbles'
/// mini preview use exactly the same code, so the player can match by picture.
///
/// If the owner later supplies PNG piece sprites (e.g.
/// `assets/images/overlays/<id>.png`), the per-id painters in
/// [_paintPiece] are the single place to swap them in.
const double kWaffleW = 320;
const double kWaffleH = 206;

const Color _ink = Color(0xFF3B2414);

/// Sauce colours, one map for the whole game (drizzle + fallbacks).
const Map<String, Color> kSauceColors = {
  'cikolata_sos': Color(0xFF6E3412),
  'beyaz_cikolata_sos': Color(0xFFFFF3D6),
  'limon_sos': Color(0xFFF6D820),
  'visne_sos': Color(0xFFA6102F),
  'karamel_sos': Color(0xFFDB8A1C),
  'bitter_sos': Color(0xFF3A1A0C),
  'antep_sos': Color(0xFF9CCB4B),
};

/// (piece count, piece size as a fraction of the waffle width) at full
/// density.
const Map<String, (int, double)> _spec = {
  'muz': (16, 0.115),
  'cilek': (16, 0.105),
  'kivi': (16, 0.105),
  'yaban_mersini': (22, 0.078),
  'oreo': (14, 0.115),
  'lotus': (14, 0.10),
  'antep_parca': (24, 0.075),
  'pasta_susu': (48, 0.078),
  'bonibon': (26, 0.068),
  'damla_cikolata': (22, 0.078),
  'hindistan_cevizi': (52, 0.055),
  'cakil_tasi': (30, 0.07),
};

/// Whether [id] is drawn as a drizzle (sauce) rather than pieces.
bool isSauceId(String id) => kSauceColors.containsKey(id);

int _fnv(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0x7fffffff;
  }
  return h;
}

/// Ids in catalog order (so the same set always draws the same picture),
/// fruits/toppings first, sauces last.
List<String> canonicalOrder(Iterable<String> ids) {
  final set = ids.toSet();
  final order = [for (final i in IngredientCatalog.all) i.id];
  final known = [
    for (final id in order)
      if (set.contains(id) &&
          IngredientCatalog.byId(id)!.category != IngredientCategory.drink)
        id,
  ];
  return [...known.where((id) => !isSauceId(id)), ...known.where(isSauceId)];
}

class ToppingPiece {
  const ToppingPiece(this.pos, this.size, this.rot, this.variant);
  final Offset pos;
  final double size;
  final double rot;
  final int variant;
}

/// Deterministic, evenly spread piece positions for each non-sauce id in
/// [ids] (already in draw order). Uses "best candidate" sampling against every
/// piece placed so far, so pieces of different toppings interleave instead of
/// clumping. Later toppings get slightly fewer/smaller pieces.
Map<String, List<ToppingPiece>> placeToppings(List<String> ids) {
  final out = <String, List<ToppingPiece>>{};
  final placed = <Offset>[];
  const cx = kWaffleW / 2, cy = kWaffleH / 2;
  const rx = kWaffleW / 2 * 0.86, ry = kWaffleH / 2 * 0.84;
  var k = 0;
  for (final id in ids) {
    final spec = _spec[id];
    if (spec == null) continue;
    final rng = Random(_fnv(id) + k * 7919);
    final count = max(8, (spec.$1 * (1 - 0.1 * k)).round());
    final baseSize = spec.$2 * 1.18 * kWaffleW * (1 - 0.05 * k);
    final list = <ToppingPiece>[];
    for (var i = 0; i < count; i++) {
      Offset? best;
      var bestD = -1.0;
      for (var t = 0; t < 10; t++) {
        final a = rng.nextDouble() * 2 * pi;
        final rad = sqrt(rng.nextDouble());
        final p = Offset(cx + cos(a) * rad * rx, cy + sin(a) * rad * ry);
        var d = double.infinity;
        for (final q in placed) {
          d = min(d, (p - q).distanceSquared);
        }
        if (d > bestD) {
          bestD = d;
          best = p;
        }
      }
      placed.add(best!);
      list.add(
        ToppingPiece(
          best,
          baseSize * (0.88 + rng.nextDouble() * 0.24),
          rng.nextDouble() * 2 * pi,
          rng.nextInt(1 << 16),
        ),
      );
    }
    // painter's order inside one topping: back (small y) to front
    list.sort((a, b) => a.pos.dy.compareTo(b.pos.dy));
    out[id] = list;
    k++;
  }
  return out;
}

// ---------------------------------------------------------------------------
// Pieces
// ---------------------------------------------------------------------------

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(double w, [Color c = _ink]) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

void _inkPath(Canvas c, Path p, Color fill, [double w = 3]) {
  c.drawPath(p, _fill(fill));
  c.drawPath(p, _stroke(w));
}

void _inkOval(Canvas c, Rect r, Color fill, [double w = 3]) {
  c.drawOval(r, _fill(fill));
  c.drawOval(r, _stroke(w));
}

void _dot(Canvas c, Offset o, double r, Color col) =>
    c.drawCircle(o, r, _fill(col));

void _paintPiece(Canvas c, String id, ToppingPiece p) {
  c
    ..save()
    ..translate(p.pos.dx, p.pos.dy)
    ..rotate(p.rot);
  final s = p.size;
  final r = s / 2;
  final v = p.variant;
  switch (id) {
    case 'muz':
      _inkOval(
        c,
        Rect.fromCenter(center: Offset.zero, width: s, height: s * 0.93),
        const Color(0xFFF6DA86),
      );
      _inkOval(
        c,
        Rect.fromCenter(center: Offset.zero, width: s * 0.62, height: s * 0.58),
        const Color(0xFFFFF4C8),
        1.6,
      );
      for (var i = 0; i < 4; i++) {
        final a = i * pi / 2 + 0.5;
        _dot(
          c,
          Offset(cos(a) * s * 0.12, sin(a) * s * 0.12),
          s * 0.035,
          const Color(0xFF6B4A1E),
        );
      }
    case 'cilek':
      final heart = Path()
        ..moveTo(0, r * 0.95)
        ..cubicTo(-r * 1.25, r * 0.05, -r * 0.95, -r * 0.95, 0, -r * 0.5)
        ..cubicTo(r * 0.95, -r * 0.95, r * 1.25, r * 0.05, 0, r * 0.95)
        ..close();
      _inkPath(c, heart, const Color(0xFFE6313F));
      final inner = Path()
        ..moveTo(0, r * 0.55)
        ..cubicTo(-r * 0.7, r * 0.05, -r * 0.5, -r * 0.45, 0, -r * 0.2)
        ..cubicTo(r * 0.5, -r * 0.45, r * 0.7, r * 0.05, 0, r * 0.55)
        ..close();
      c.drawPath(inner, _fill(const Color(0xFFFFC4BE)));
      for (final o in [
        Offset(-r * 0.45, -r * 0.1),
        Offset(r * 0.45, -r * 0.1),
        Offset(-r * 0.2, r * 0.3),
        Offset(r * 0.2, r * 0.3),
        Offset(0, -r * 0.05),
      ]) {
        _dot(c, o, s * 0.035, const Color(0xFFFFD84A));
      }
      if (v % 3 == 0) {
        for (final a in [-0.9, 0.0, 0.9]) {
          c
            ..save()
            ..translate(0, -r * 0.5)
            ..rotate(a);
          final leaf = Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(-r * 0.3, -r * 0.45, 0, -r * 0.7)
            ..quadraticBezierTo(r * 0.3, -r * 0.45, 0, 0);
          _inkPath(c, leaf, const Color(0xFF4FA83B), 2);
          c.restore();
        }
      }
    case 'kivi':
      _inkOval(
        c,
        Rect.fromCircle(center: Offset.zero, radius: r),
        const Color(0xFF7DBE3A),
      );
      c.drawCircle(Offset.zero, r * 0.78, _fill(const Color(0xFFA6D95E)));
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * 0.62, height: r * 0.5),
        _fill(const Color(0xFFF1F8C4)),
      );
      for (var i = 0; i < 10; i++) {
        final a = i * 2 * pi / 10;
        c
          ..save()
          ..translate(cos(a) * r * 0.5, sin(a) * r * 0.5)
          ..rotate(a);
        c.drawOval(
          Rect.fromCenter(
            center: Offset.zero,
            width: s * 0.09,
            height: s * 0.045,
          ),
          _fill(const Color(0xFF1B1B1B)),
        );
        c.restore();
      }
    case 'yaban_mersini':
      _inkOval(
        c,
        Rect.fromCircle(center: Offset.zero, radius: r),
        const Color(0xFF3B4BA6),
      );
      _dot(c, Offset(-r * 0.38, -r * 0.4), r * 0.2, const Color(0xAA9AA8F0));
      final star = Path();
      for (var i = 0; i < 10; i++) {
        final a = -pi / 2 + i * pi / 5;
        final rad = i.isEven ? r * 0.36 : r * 0.15;
        final pt = Offset(cos(a) * rad, sin(a) * rad + r * 0.08);
        i == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
      }
      star.close();
      c.drawPath(star, _fill(const Color(0xFF1B2362)));
    case 'oreo':
      final half = v % 4 == 0;
      if (half) {
        final path = Path()
          ..moveTo(-r, 0)
          ..arcTo(
            Rect.fromCircle(center: Offset.zero, radius: r),
            pi,
            pi,
            false,
          )
          ..close();
        c.save();
        c.clipPath(path);
        c.drawPath(path, _fill(const Color(0xFF3A2A2A)));
        c.drawCircle(
          Offset.zero,
          r * 0.62,
          _stroke(1.6, const Color(0xFF5E4A48)),
        );
        c.restore();
        c.drawRect(
          Rect.fromLTRB(-r, 0, r, r * 0.26),
          _fill(const Color(0xFFF7ECD2)),
        );
        c.drawRect(Rect.fromLTRB(-r, 0, r, r * 0.26), _stroke(2.4));
        c.drawPath(path, _stroke(3));
      } else {
        c.drawCircle(Offset(0, r * 0.14), r, _fill(const Color(0xFFF7ECD2)));
        c.drawCircle(Offset(0, r * 0.14), r, _stroke(3));
        c.drawCircle(Offset.zero, r, _fill(const Color(0xFF3A2A2A)));
        c.drawCircle(Offset.zero, r, _stroke(3));
        c.drawCircle(
          Offset.zero,
          r * 0.62,
          _stroke(1.6, const Color(0xFF5E4A48)),
        );
        for (var i = 0; i < 6; i++) {
          final a = i * pi / 3;
          _dot(
            c,
            Offset(cos(a) * r * 0.3, sin(a) * r * 0.3),
            1.4,
            const Color(0xFF5E4A48),
          );
        }
      }
    case 'lotus':
      final w = s * 1.2, h = s * 0.76;
      if (v % 4 == 0) {
        // broken piece with a jagged corner
        final path = Path()
          ..moveTo(-w / 2, -h / 2)
          ..lineTo(w * 0.15, -h / 2)
          ..lineTo(w * 0.28, -h * 0.18)
          ..lineTo(w * 0.1, h * 0.05)
          ..lineTo(w / 2, h * 0.2)
          ..lineTo(w / 2, h / 2)
          ..lineTo(-w / 2, h / 2)
          ..close();
        _inkPath(c, path, const Color(0xFFC77B2E));
        c.drawPath(
          Path()
            ..moveTo(-w / 2 + 5, -h / 2 + 5)
            ..lineTo(w * 0.1, -h / 2 + 5)
            ..lineTo(-w / 2 + 5, h / 2 - 5)
            ..close(),
          _stroke(1.8, const Color(0xFFE9AA62)),
        );
      } else {
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h),
          const Radius.circular(6),
        );
        c.drawRRect(rect, _fill(const Color(0xFFC77B2E)));
        c.drawRRect(rect.deflate(4.5), _stroke(2, const Color(0xFFE9AA62)));
        c.drawRRect(rect.deflate(7), _stroke(1.4, const Color(0xFF8E5420)));
        for (var i = -1; i <= 1; i++) {
          _dot(c, Offset(i * w * 0.22, 0), 1.6, const Color(0xFF8E5420));
        }
        c.drawRRect(rect, _stroke(3));
      }
    case 'antep_parca':
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: s * 1.1,
        height: s * 0.66,
      );
      c.drawOval(rect, _fill(const Color(0xFF9CC03E)));
      c.save();
      c.clipPath(Path()..addOval(rect));
      c.drawOval(
        rect.shift(Offset(s * 0.12, s * 0.1)).inflate(-1),
        _stroke(s * 0.16, const Color(0xFF8A4D63)),
      );
      c.restore();
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-s * 0.18, -s * 0.12),
          width: s * 0.3,
          height: s * 0.12,
        ),
        _fill(const Color(0x99E6F2A8)),
      );
      c.drawOval(rect, _stroke(2.4));
    case 'pasta_susu':
      const cols = [
        Color(0xFFFF6FB5),
        Color(0xFFFFD93D),
        Color(0xFF4DB8FF),
        Color(0xFF5CD65C),
        Color(0xFFFF9A3C),
        Color(0xFFFFFFFF),
        Color(0xFFB07CFF),
      ];
      final len = s * 1.25, t = s * 0.34;
      final rr = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: len, height: t),
        Radius.circular(t / 2),
      );
      c.drawRRect(rr, _fill(cols[v % cols.length]));
      c.drawRRect(rr, _stroke(1.9));
    case 'bonibon':
      const cols = [
        Color(0xFFFF4D6D),
        Color(0xFF2EC4F1),
        Color(0xFFFFD23F),
        Color(0xFF7BD93F),
        Color(0xFFA855F7),
        Color(0xFFFF9330),
      ];
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: s,
        height: s * 0.78,
      );
      _inkOval(c, rect, cols[v % cols.length], 2.4);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-s * 0.16, -s * 0.15),
          width: s * 0.3,
          height: s * 0.14,
        ),
        _fill(const Color(0xCCFFFFFF)),
      );
    case 'damla_cikolata':
      final path = Path()
        ..moveTo(0, -s * 0.58)
        ..cubicTo(s * 0.1, -s * 0.28, s * 0.4, -s * 0.08, s * 0.4, s * 0.16)
        ..cubicTo(s * 0.4, s * 0.46, -s * 0.4, s * 0.46, -s * 0.4, s * 0.16)
        ..cubicTo(-s * 0.4, -s * 0.08, -s * 0.1, -s * 0.28, 0, -s * 0.58)
        ..close();
      _inkPath(c, path, const Color(0xFF6B3A1B), 2.6);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-s * 0.15, s * 0.1),
          width: s * 0.14,
          height: s * 0.26,
        ),
        _fill(const Color(0xAAC98F5A)),
      );
    case 'hindistan_cevizi':
      final rr = Random(v);
      final path = Path();
      const n = 6;
      for (var i = 0; i < n; i++) {
        final a = i * 2 * pi / n + rr.nextDouble() * 0.5;
        final rad = r * (0.55 + rr.nextDouble() * 0.5);
        final pt = Offset(cos(a) * rad, sin(a) * rad * 0.8);
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      _inkPath(
        c,
        path,
        v.isEven ? const Color(0xFFFFFDF2) : const Color(0xFFF0E6CE),
        1.8,
      );
    case 'cakil_tasi':
      const cols = [
        Color(0xFF3DB7B0),
        Color(0xFFFF8CA8),
        Color(0xFFF4EFE6),
        Color(0xFF9A6A42),
      ];
      final rr = Random(v);
      final path = Path();
      const n = 7;
      final pts = <Offset>[
        for (var i = 0; i < n; i++)
          Offset(
            cos(i * 2 * pi / n) * r * (0.82 + rr.nextDouble() * 0.28),
            sin(i * 2 * pi / n) * r * 0.72 * (0.82 + rr.nextDouble() * 0.28),
          ),
      ];
      path.moveTo(
        (pts.last.dx + pts.first.dx) / 2,
        (pts.last.dy + pts.first.dy) / 2,
      );
      for (var i = 0; i < n; i++) {
        final nx = pts[(i + 1) % n];
        path.quadraticBezierTo(
          pts[i].dx,
          pts[i].dy,
          (pts[i].dx + nx.dx) / 2,
          (pts[i].dy + nx.dy) / 2,
        );
      }
      path.close();
      _inkPath(c, path, cols[(v >> 3) % cols.length], 2.2);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-r * 0.3, -r * 0.25),
          width: r * 0.4,
          height: r * 0.2,
        ),
        _fill(const Color(0x88FFFFFF)),
      );
  }
  c.restore();
}

// ---------------------------------------------------------------------------
// Sauce drizzle
// ---------------------------------------------------------------------------

/// Zig-zag points edge to edge. [pattern] 0 = horizontal sweeps tilted a bit,
/// 1 = vertical sweeps, 2 = diagonal.
List<Offset> _drizzlePoints(int pattern) {
  const cx = kWaffleW / 2, cy = kWaffleH / 2;
  const rx = kWaffleW / 2, ry = kWaffleH / 2;
  final pts = <Offset>[];
  switch (pattern) {
    case 1:
      const n = 6;
      for (var i = 0; i < n; i++) {
        final t = -0.82 + 1.64 * i / (n - 1);
        final x = cx + t * rx;
        final h = sqrt(max(0.0, 1 - t * t)) * ry * 1.02;
        pts.add(Offset(x, cy + (i.isEven ? -h : h)));
      }
    case 2:
      const n = 5;
      for (var i = 0; i < n; i++) {
        final t = -0.8 + 1.6 * i / (n - 1);
        final y = cy + t * ry;
        final w = sqrt(max(0.0, 1 - t * t)) * rx * 1.02;
        final x = cx + (i.isEven ? -w : w);
        // lean the sweeps: shift the whole pattern diagonally
        pts.add(Offset(x * 0.9 + cx * 0.1 + t * 18, y));
      }
    default:
      const n = 5;
      for (var i = 0; i < n; i++) {
        final t = -0.78 + 1.56 * i / (n - 1);
        final y = cy + t * ry - 6;
        final w = sqrt(max(0.0, 1 - t * t)) * rx * 1.02;
        pts.add(Offset(cx + (i.isEven ? -w : w), y + (i.isEven ? 10 : -10)));
      }
  }
  return pts;
}

void _paintSauce(Canvas c, String id, int k) {
  final color = kSauceColors[id]!;
  final w = kWaffleW * 0.04;
  final pts = _drizzlePoints(k % 3 == 0 ? 0 : (k % 3 == 1 ? 1 : 2));
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final d = b - a;
    final n = Offset(-d.dy, d.dx) / max(1.0, d.distance);
    final wob = (i.isEven ? 1 : -1) * 14.0;
    path.quadraticBezierTo(
      mid.dx + n.dx * wob,
      mid.dy + n.dy * wob,
      b.dx,
      b.dy,
    );
  }
  final outline = Color.lerp(color, _ink, 0.62)!;
  final blobs = <(Offset, double)>[
    for (var i = 0; i < pts.length; i++) (pts[i], w * (i.isEven ? 0.66 : 0.55)),
  ];
  // 1. outline
  c.drawPath(path, _stroke(w + 5, outline));
  for (final b in blobs) {
    c.drawCircle(b.$1, b.$2 + 2.5, _fill(outline));
  }
  // 2. body
  c.drawPath(path, _stroke(w, color));
  for (final b in blobs) {
    c.drawCircle(b.$1, b.$2, _fill(color));
  }
  // 3. a few drips hanging off the turns
  for (var i = 1; i < pts.length; i += 2) {
    final o = pts[i];
    final drip = Path()
      ..moveTo(o.dx - w * 0.28, o.dy)
      ..quadraticBezierTo(o.dx - w * 0.3, o.dy + w * 1.3, o.dx, o.dy + w * 1.5)
      ..quadraticBezierTo(o.dx + w * 0.3, o.dy + w * 1.3, o.dx + w * 0.28, o.dy)
      ..close();
    c.drawPath(drip, _stroke(3.5, outline));
    c.drawPath(drip, _fill(color));
  }
  // 4. glossy highlight
  final hl = _stroke(w * 0.22, const Color(0xAAFFFFFF));
  c
    ..save()
    ..translate(-w * 0.16, -w * 0.2)
    ..drawPath(path, hl)
    ..restore();
}

// ---------------------------------------------------------------------------
// Cached picture of the whole topping layer
// ---------------------------------------------------------------------------

final Map<String, Picture> _cache = {};

/// The topping + sauce layer for [ids] in the normalized waffle space,
/// clipped to the waffle ellipse. Cached per canonical id list.
Picture toppingPicture(List<String> ids) {
  final key = ids.join('|');
  final hit = _cache[key];
  if (hit != null) return hit;
  if (_cache.length > 200) _cache.clear();
  final rec = PictureRecorder();
  final c = Canvas(rec, const Rect.fromLTWH(0, 0, kWaffleW, kWaffleH));
  c.clipPath(
    Path()..addOval(const Rect.fromLTWH(0, 0, kWaffleW, kWaffleH).deflate(2)),
  );
  final pieces = ids.where((i) => !isSauceId(i)).toList();
  final placed = placeToppings(pieces);
  for (final id in pieces) {
    for (final p in placed[id] ?? const <ToppingPiece>[]) {
      _paintPiece(c, id, p);
    }
  }
  var k = 0;
  for (final id in ids.where(isSauceId)) {
    _paintSauce(c, id, k++);
  }
  return _cache[key] = rec.endRecording();
}

/// Draws the ordered waffle (waffle sprite or a flat fallback, then toppings,
/// then sauces) into [area] (the waffle's bounding box, any aspect: the
/// ellipse is stretched to fit). [extras] may be in any order.
void paintWaffleStack(
  Canvas canvas,
  Rect area,
  Iterable<String> extras, {
  Sprite? waffle,
}) {
  if (waffle != null) {
    waffle.render(
      canvas,
      position: Vector2(area.left, area.top),
      size: Vector2(area.width, area.height),
    );
  } else {
    canvas.drawOval(area, _fill(const Color(0xFFE0A33A)));
    canvas.drawOval(area, _stroke(2.5, const Color(0xFF9A6420)));
  }
  final ids = canonicalOrder(extras);
  if (ids.isEmpty) return;
  canvas
    ..save()
    ..translate(area.left, area.top)
    ..scale(area.width / kWaffleW, area.height / kWaffleH)
    ..drawPicture(toppingPicture(ids))
    ..restore();
}
