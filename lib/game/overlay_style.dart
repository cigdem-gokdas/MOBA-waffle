import 'dart:ui';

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
