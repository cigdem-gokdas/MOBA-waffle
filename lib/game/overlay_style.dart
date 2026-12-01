import 'dart:math';
import 'dart:ui';

import '../data/ingredient_catalog.dart';
import '../domain/models/ingredient.dart';

/// One distinct placeholder color per non-drink ingredient id.
const Map<String, Color> kOverlayColors = {
  'muz': Color(0xFFFFE066),
  'cilek': Color(0xFFE63946),
  'kivi': Color(0xFF7CB518),
  'yaban_mersini': Color(0xFF3F4A9C),
  'damla_cikolata': Color(0xFF4A2511),
  'pasta_susu': Color(0xFFFF6FB5),
  'hindistan_cevizi': Color(0xFFFFFFFF),
  'bonibon': Color(0xFF29B6F6),
  'oreo': Color(0xFF1E1E1E),
  'cakil_tasi': Color(0xFF9E9E9E),
  'lotus': Color(0xFFC2681C),
  'antep_parca': Color(0xFF8DB600),
  'cikolata_sos': Color(0xFF5B2C12),
  'beyaz_cikolata_sos': Color(0xFFFFF8E1),
  'limon_sos': Color(0xFFFFEE58),
  'visne_sos': Color(0xFF8E1538),
  'karamel_sos': Color(0xFFD98A1E),
  'bitter_sos': Color(0xFF2A1208),
  'antep_sos': Color(0xFF9CCC65),
  // drinks (used for icon fallbacks only)
  'limonata': Color(0xFFFFF176),
  'cay': Color(0xFFB5541C),
  'su': Color(0xFF81D4FA),
  'gazoz': Color(0xFFFF8A65),
  'cilekli_limonata': Color(0xFFF48FB1),
  'kahve': Color(0xFF6D4C41),
  'matcha': Color(0xFF9CCC65),
};

Color overlayColor(String id) => kOverlayColors[id] ?? const Color(0xFFBDBDBD);

/// Code-drawn placeholder layer for [id] on the waffle [area].
/// Positions are deterministic per id so layers do not jump around.
void paintOverlay(Canvas canvas, String id, Rect area) {
  final item = IngredientCatalog.byId(id);
  if (item == null) return;
  final rng = Random(id.hashCode);
  final paint = Paint()..color = overlayColor(id);
  final edge = Paint()
    ..color = const Color(0x55000000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  Offset pt() => Offset(
        area.center.dx + (rng.nextDouble() - 0.5) * area.width * 0.7,
        area.center.dy + (rng.nextDouble() - 0.5) * area.height * 0.6,
      );
  switch (item.category) {
    case IngredientCategory.fruit:
      for (var i = 0; i < 4; i++) {
        final p = pt();
        canvas.drawCircle(p, 15, paint);
        canvas.drawCircle(p, 15, edge);
      }
    case IngredientCategory.topping:
      for (var i = 0; i < 16; i++) {
        canvas.drawCircle(pt(), 4.5, paint);
      }
    case IngredientCategory.sauce:
      final stroke = Paint()
        ..color = overlayColor(id)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final y0 = area.center.dy + (rng.nextDouble() - 0.5) * area.height * 0.3;
      final path = Path()..moveTo(area.left + area.width * 0.12, y0);
      const n = 8;
      for (var i = 1; i <= n; i++) {
        final x = area.left + area.width * (0.12 + 0.76 * i / n);
        path.lineTo(x, y0 + (i.isOdd ? -18 : 18));
      }
      canvas.drawPath(path, stroke);
    case IngredientCategory.drink:
      break;
  }
}
