import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../paint_utils.dart';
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

/// Running coin counter pill next to the timer.
class CoinHud extends PositionComponent with HasGameReference<WaffleGame> {
  CoinHud()
    : super(
        position: Vector2(Layout.coinHud.left, Layout.coinHud.top),
        size: Vector2(Layout.coinHud.width, Layout.coinHud.height),
        priority: 50,
      );

  int get coins => game.session.stats.totalCoins;

  @override
  void render(Canvas canvas) {
    final r = Rect.fromLTWH(0, 0, width, height);
    canvas.drawRRect(rr(r, 21), Paint()..color = const Color(0xCC3B2412));
    drawCoin(canvas, Offset(24, height / 2), 14);
    // Number centered in the space right of the coin.
    drawLabel(
      canvas,
      '$coins',
      Offset(46 + (width - 46 - 8) / 2, height / 2),
      size: 30,
      minSize: 22,
      maxLines: 1,
      maxWidth: width - 46 - 8,
      color: const Color(0xFFFFE08A),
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
