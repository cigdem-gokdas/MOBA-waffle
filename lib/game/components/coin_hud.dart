import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import '../waffle_game.dart';

/// Draws the gold coin (same look as `widgets/coin_icon.dart`).
void drawCoin(Canvas canvas, Offset c, double r) {
  canvas.drawCircle(c, r, Paint()..color = const Color(0xFFB8860B));
  canvas.drawCircle(c, r * 0.88, Paint()..color = const Color(0xFFFFC53D));
  canvas.drawCircle(
    c,
    r * 0.62,
    Paint()
      ..color = const Color(0xFFE09A00)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.14,
  );
  canvas.drawCircle(
    c.translate(-r * 0.3, -r * 0.3),
    r * 0.12,
    Paint()..color = const Color(0xCCFFFFFF),
  );
}

/// Running coin counter: cream pill with an ink outline and the coin icon
/// sitting on its left end (top HUD strip).
class CoinHud extends PositionComponent with HasGameReference<WaffleGame> {
  CoinHud()
    : super(
        position: Vector2(Layout.coinHud.left, Layout.coinHud.top),
        size: Vector2(Layout.coinHud.width, Layout.coinHud.height),
        priority: 50,
      );

  int get coins => game.session.stats.totalCoins;

  @override
  void update(double dt) {
    super.update(dt);
    final s = game.hudShift;
    position = Vector2(Layout.coinHud.left + s.dx, Layout.coinHud.top + s.dy);
  }

  @override
  void render(Canvas canvas) {
    final r = Rect.fromLTWH(0, 0, width, height);
    final pill = rr(
      Rect.fromLTRB(r.left + 24, r.top + 6, r.right, r.bottom - 6),
      22,
    );
    dropShadow(canvas, pill, dy: 4, blur: 4, alpha: 0.3);
    inkRRect(canvas, pill, const Color(0xFF7A4A2A), stroke: 4);
    drawCoin(canvas, Offset(30, height / 2), 29);
    canvas.drawCircle(
      Offset(30, height / 2),
      30,
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    drawOutlinedText(
      canvas,
      '$coins',
      Offset(66 + (width - 66 - 12) / 2, height / 2),
      size: 32,
      color: const Color(0xFFFFE08A),
      maxWidth: width - 66 - 12,
    );
  }
}

/// "+N" with a coin that floats up from a ticket and fades out.
class CoinPopup extends PositionComponent {
  CoinPopup(this.amount, Offset center)
    : super(position: Vector2(center.dx, center.dy), priority: 100);

  final int amount;
  double _t = 0;
  static const double _life = 1.1;

  @override
  void update(double dt) {
    _t += dt;
    y -= 45 * dt;
    if (_t >= _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final a = (1 - _t / _life).clamp(0.0, 1.0);
    final pill = Rect.fromCenter(center: Offset.zero, width: 120, height: 40);
    canvas.drawRRect(
      rr(pill, 20),
      Paint()..color = const Color(0xFF3B2412).withValues(alpha: 0.85 * a),
    );
    canvas.saveLayer(
      pill.inflate(4),
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: a),
    );
    drawCoin(canvas, const Offset(-38, 0), 12);
    drawText(
      canvas,
      '+$amount',
      const Offset(-18, 0),
      size: 26,
      color: const Color(0xFFFFE08A),
      centered: false,
    );
    canvas.restore();
  }
}
