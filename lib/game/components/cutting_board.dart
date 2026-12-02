import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../data/ingredient_catalog.dart';
import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../waffle_game.dart';
import '../overlay_style.dart';
import '../topping_painters.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import 'feedback_fx.dart';

/// Single prep/serve area: wooden board + cooked waffle + placeholder
/// overlays + selected drink beside it.
class CuttingBoard extends PositionComponent
    with HasGameReference<WaffleGame>, FxShake {
  CuttingBoard()
    : super(
        position: Vector2(Layout.board.left, Layout.board.top),
        size: Vector2(
          Layout.boardDrink.right - Layout.board.left,
          max(Layout.board.height, Layout.boardDrink.height),
        ),
        priority: 14,
      );

  static const double boardW = 278;
  Sprite? _waffle;
  final Map<String, Sprite?> _drinkSprites = {};

  /// Ids currently drawn as overlays on the waffle (insertion order).
  List<String> get overlayIds => game.session.board.extras.toList();

  @override
  Future<void> onLoad() async {
    _waffle = await game.spriteFor('assets/images/waffle/waffle_cooked.png');
  }

  @override
  void update(double dt) {
    super.update(dt);
    final d = game.session.selectedDrink;
    if (d != null && !_drinkSprites.containsKey(d)) {
      _drinkSprites[d] = null; // mark as loading
      game
          .spriteFor(IngredientCatalog.byId(d)!.assetPath)
          .then((s) => _drinkSprites[d] = s);
    }
  }

  @override
  void paintBody(Canvas canvas, Rect r) {
    final b = Rect.fromLTWH(0, 0, boardW, Layout.board.height);
    softShadow(
      canvas,
      Rect.fromLTWH(b.left + 6, b.bottom - 22, b.width - 12, 30),
      alpha: 0.3,
      blur: 8,
    );
    // handle bump on the left, then the board itself
    inkRRect(
      canvas,
      rr(Rect.fromLTWH(b.left - 6, b.center.dy - 14, 34, 28), 12),
      kWood,
      stroke: 4,
    );
    inkRRect(canvas, rr(b, 24), kWood, stroke: 5);
    canvas.drawRRect(
      rr(b.deflate(7), 18),
      Paint()
        ..color = const Color(0x33FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final grain = Paint()
      ..color = kWoodDark.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < 5; i++) {
      final y = b.height * i / 5;
      canvas.drawLine(
        Offset(26, y),
        Offset(boardW - 26, y + (i.isEven ? 4 : -4)),
        grain,
      );
    }
    final s = game.session;
    if (!s.board.hasWaffle) {
      drawText(
        canvas,
        Tr.cuttingBoard,
        b.center,
        size: 20,
        color: const Color(0xAA3B2412),
      );
    } else {
      // generous waffle: slightly larger than the board's inner area
      final area = Rect.fromCenter(
        center: b.center.translate(0, -2),
        width: 196,
        height: 126,
      );
      softShadow(
        canvas,
        Rect.fromCenter(
          center: area.center.translate(0, 50),
          width: 176,
          height: 16,
        ),
        alpha: 0.3,
        blur: 5,
      );
      paintWaffleStack(canvas, area, overlayIds, waffle: _waffle);
    }
    final drink = s.selectedDrink;
    if (drink != null) {
      final box = Layout.boardDrink.shift(-Layout.board.topLeft);
      softShadow(
        canvas,
        Rect.fromCenter(
          center: Offset(box.center.dx, box.bottom - 4),
          width: box.width * 0.9,
          height: 14,
        ),
        alpha: 0.35,
        blur: 5,
      );
      final sprite = _drinkSprites[drink];
      if (sprite != null) {
        drawSpriteFit(canvas, sprite, box);
      } else {
        canvas.drawRRect(
          rr(box.deflate(14), 10),
          Paint()..color = overlayColor(drink),
        );
      }
    }
  }
}
