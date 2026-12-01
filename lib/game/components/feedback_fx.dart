import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../paint_utils.dart';

/// Shake / pulse feedback for any positioned component.
/// Implementers draw their content in [paintBody] (local coordinates).
mixin FxShake on PositionComponent {
  double _shakeLeft = 0;
  double _pulseLeft = 0;
  static const double _shakeTime = 0.35;
  static const double _pulseTime = 0.18;

  void shake() => _shakeLeft = _shakeTime;
  void pulse() => _pulseLeft = _pulseTime;
  bool get isShaking => _shakeLeft > 0;

  void paintBody(Canvas canvas, Rect r);

  @override
  void update(double dt) {
    super.update(dt);
    if (_shakeLeft > 0) _shakeLeft = max(0, _shakeLeft - dt);
    if (_pulseLeft > 0) _pulseLeft = max(0, _pulseLeft - dt);
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    final c = Offset(size.x / 2, size.y / 2);
    if (_shakeLeft > 0) {
      canvas.translate(sin(_shakeLeft * 70) * 8 * (_shakeLeft / _shakeTime), 0);
    }
    if (_pulseLeft > 0) {
      final k = 1 + 0.08 * sin(pi * (1 - _pulseLeft / _pulseTime));
      canvas
        ..translate(c.dx, c.dy)
        ..scale(k)
        ..translate(-c.dx, -c.dy);
    }
    paintBody(canvas, Rect.fromLTWH(0, 0, size.x, size.y));
    canvas.restore();
  }
}

enum MarkKind { check, cross }

/// Green check / red X that floats up and fades out.
class FeedbackMark extends PositionComponent {
  FeedbackMark(this.kind, Offset center)
    : super(position: Vector2(center.dx, center.dy), priority: 100);

  final MarkKind kind;
  double _t = 0;
  static const double _life = 0.8;

  @override
  void update(double dt) {
    _t += dt;
    y -= 40 * dt;
    if (_t >= _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final a = (1 - _t / _life).clamp(0.0, 1.0);
    final color = kind == MarkKind.check
        ? const Color(0xFF2E9E4F)
        : const Color(0xFFD62828);
    final p = Paint()
      ..color = color.withValues(alpha: a)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const s = 40.0;
    if (kind == MarkKind.check) {
      canvas.drawPath(
        Path()
          ..moveTo(-s, 0)
          ..lineTo(-s * 0.3, s * 0.7)
          ..lineTo(s, -s * 0.7),
        p,
      );
    } else {
      canvas.drawLine(const Offset(-s, -s), const Offset(s, s), p);
      canvas.drawLine(const Offset(s, -s), const Offset(-s, s), p);
    }
  }
}

/// Short hint text that floats up and fades out.
class FloatingText extends PositionComponent {
  FloatingText(this.text, Offset center)
    : super(position: Vector2(center.dx, center.dy), priority: 100);

  final String text;
  double _t = 0;
  static const double _life = 1.0;

  @override
  void update(double dt) {
    _t += dt;
    y -= 30 * dt;
    if (_t >= _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final a = (1 - _t / _life).clamp(0.0, 1.0);
    final tp = Rect.fromCenter(center: Offset.zero, width: 240, height: 36);
    canvas.drawRRect(
      rr(tp, 10),
      Paint()..color = const Color(0xFF3B2412).withValues(alpha: 0.85 * a),
    );
    drawText(
      canvas,
      text,
      Offset.zero,
      size: 20,
      color: const Color(0xFFFFFFFF).withValues(alpha: a),
    );
  }
}
