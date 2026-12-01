import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../waffle_game.dart';
import 'feedback_fx.dart';

/// Base for every tappable thing: placed by a layout [Rect], reacts on tap
/// down (fast game), supports shake/pulse feedback.
abstract class TapTarget extends PositionComponent
    with TapCallbacks, HasGameReference<WaffleGame>, FxShake {
  TapTarget(Rect rect)
    : super(
        position: Vector2(rect.left, rect.top),
        size: Vector2(rect.width, rect.height),
        priority: 10,
      );

  /// Rect in the position space of this component's parent.
  Rect get tapRect => Rect.fromLTWH(x, y, width, height);

  void onTap();

  @override
  void onTapDown(TapDownEvent event) => onTap();
}
