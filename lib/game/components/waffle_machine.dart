import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../data/game_config.dart';
import '../../domain/session/game_session.dart';
import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import 'tap_target.dart';

/// The waffle machine, always seen from the FRONT with the lid open:
/// empty -> `machine_front_empty`; cooking -> same art with a pale batter
/// waffle in the lower plate that browns over the cook time (+ steam + a
/// circular timer ring); cooked -> `machine_open_cooked` + "Hazır!".
class WaffleMachine extends TapTarget {
  WaffleMachine() : super(Layout.machine);

  Sprite? _empty;
  Sprite? _cooked;
  Sprite? _waffle;

  MachineStatus get status => game.session.machineStatus;

  /// Lower plate (inner ellipse) in 512-px art space.
  static const Rect _plate = Rect.fromLTRB(124, 254, 356, 398);

  @override
  Future<void> onLoad() async {
    _empty = await game.spriteFor(
      'assets/images/machine/machine_front_empty.png',
    );
    _cooked = await game.spriteFor(
      'assets/images/machine/machine_open_cooked.png',
    );
    _waffle = await game.spriteFor('assets/images/waffle/waffle_cooked.png');
  }

  @override
  void onTap() => game.tapMachine(this);

  double _t = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  Rect _plateRect(Rect art) => Rect.fromLTRB(
    art.left + art.width * _plate.left / 512,
    art.top + art.height * _plate.top / 512,
    art.left + art.width * _plate.right / 512,
    art.top + art.height * _plate.bottom / 512,
  );

  void _sparkle(Canvas canvas, Offset c, double size, double phase) {
    final k = 0.5 + 0.5 * sin(_t * 5 + phase);
    final s = size * (0.55 + 0.45 * k);
    final p = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s);
    canvas.drawPath(p, Paint()..color = const Color(0xFFFFF59D));
    canvas.drawPath(
      p,
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  void paintBody(Canvas canvas, Rect r) {
    final art = Layout.machineArt.shift(-Layout.machine.topLeft);
    softShadow(
      canvas,
      Rect.fromCenter(
        center: Offset(r.center.dx, r.bottom - 4),
        width: r.width * 0.92,
        height: 30,
      ),
      alpha: 0.4,
      blur: 10,
    );
    final cooked = status == MachineStatus.cooked;
    final sprite = cooked ? _cooked : _empty;
    if (sprite != null) {
      drawSpriteFit(canvas, sprite, art);
    } else {
      canvas.drawRRect(
        rr(r.deflate(20), 24),
        Paint()..color = const Color(0xFF9A9A9A),
      );
      canvas.drawOval(
        _plateRect(art),
        Paint()..color = const Color(0xFF555555),
      );
    }
    final p = game.session.cookProgress.clamp(0.0, 1.0);
    final plate = _plateRect(art);
    if (status == MachineStatus.cooking) {
      // pale batter that browns toward golden
      const pale = Color(0xFFFFF1C9);
      final w = _waffle;
      if (w != null) {
        w.render(
          canvas,
          position: Vector2(plate.left, plate.top),
          size: Vector2(plate.width, plate.height),
          overridePaint: Paint()
            ..colorFilter = ColorFilter.mode(
              pale.withValues(alpha: 0.9 * (1 - p)),
              BlendMode.srcATop,
            ),
        );
      } else {
        canvas.drawOval(
          plate.deflate(4),
          Paint()..color = Color.lerp(pale, const Color(0xFFE0A33A), p)!,
        );
      }
      // steam puffs rising from the plates
      for (var i = 0; i < 5; i++) {
        final ph = (_t * 0.5 + i * 0.2) % 1.0;
        final x = plate.center.dx - 70 + i * 35 + sin((_t + i) * 2) * 9;
        final y = plate.top + 10 - ph * 110;
        canvas.drawCircle(
          Offset(x, y),
          10 + ph * 16,
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.6 * (1 - ph))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      _ring(canvas, (Layout.machineBadge.center - Layout.machine.topLeft), p);
    }
    if (cooked) {
      canvas.drawOval(
        plate.inflate(6),
        Paint()
          ..color = const Color(0x882E9E4F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      _sparkle(canvas, plate.topLeft.translate(18, 4), 15, 0);
      _sparkle(canvas, plate.topRight.translate(-10, 26), 12, 2);
      _sparkle(canvas, plate.center.translate(8, -10), 10, 4);
      labelPlate(
        canvas,
        Tr.ready,
        (Layout.machineBadge.center - Layout.machine.topLeft),
        maxWidth: 88,
        size: 22,
        height: 36,
        fill: const Color(0xFFD7F5C8),
      );
    }
  }

  /// Circular cook-timer ring with the remaining seconds in the middle.
  void _ring(Canvas canvas, Offset c, double p) {
    const rad = 30.0;
    canvas.drawCircle(c, rad + 6, Paint()..color = kInkLine);
    canvas.drawCircle(c, rad + 1, Paint()..color = const Color(0xFFFFF1D0));
    canvas.drawCircle(
      c,
      rad - 5,
      Paint()
        ..color = const Color(0xFFE6D3AE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: rad - 5),
      -pi / 2,
      2 * pi * p,
      false,
      Paint()
        ..color = const Color(0xFFFF9F1C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );
    final left = (GameConfig.cookDuration * (1 - p)).ceil().clamp(0, 99);
    drawText(canvas, '$left', c, size: 26, weight: FontWeight.w900);
  }
}
