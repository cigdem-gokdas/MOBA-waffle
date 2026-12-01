import 'dart:ui';

import 'package:flame/components.dart';

import '../../data/ingredient_catalog.dart';
import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../waffle_game.dart';
import '../overlay_style.dart';
import '../paint_utils.dart';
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
          Layout.board.height,
        ),
      );

  static const double boardW = 300;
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
    final b = Rect.fromLTWH(0, 0, boardW, r.height);
    canvas.drawRRect(rr(b, 28), Paint()..color = kWood);
    canvas.drawRRect(
      rr(b, 28),
      Paint()
        ..color = kWoodDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    final grain = Paint()
      ..color = kWoodDark.withValues(alpha: 0.35)
      ..strokeWidth = 2;
    for (var i = 1; i < 6; i++) {
      final y = b.height * i / 6;
      canvas.drawLine(
        Offset(20, y),
        Offset(boardW - 20, y + (i.isEven ? 6 : -6)),
        grain,
      );
    }
    final s = game.session;
    if (!s.board.hasWaffle) {
      drawText(
        canvas,
        Tr.cuttingBoard,
        b.center,
        size: 22,
        color: const Color(0xAA3B2412),
      );
    } else {
      final area = b.deflate(24);
      final fit = Rect.fromCenter(center: area.center, width: 252, height: 162);
      if (_waffle != null) {
        drawSpriteFit(canvas, _waffle!, area);
      } else {
        canvas.drawOval(fit, Paint()..color = const Color(0xFFE0A33A));
      }
      for (final id in overlayIds) {
        paintOverlay(canvas, id, fit);
      }
    }
    final drink = s.selectedDrink;
    if (drink != null) {
      final box = Layout.boardDrink.shift(-Layout.board.topLeft);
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
