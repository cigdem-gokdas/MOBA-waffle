import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';

/// Flat-colour placeholder: wall (top band) + wooden counter.
class ShopBackground extends PositionComponent {
  ShopBackground()
    : super(size: Vector2(Layout.width, Layout.height), priority: -10);

  @override
  void render(Canvas canvas) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, Layout.counterY),
      Paint()..color = const Color(0xFFF6DDB0),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, Layout.counterY, width, height - Layout.counterY),
      Paint()..color = const Color(0xFFD9A066),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, Layout.counterY - 6, width, 14),
      Paint()..color = kWoodDark,
    );
  }
}
