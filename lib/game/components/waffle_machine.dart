import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/session/game_session.dart';
import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import 'tap_target.dart';

class WaffleMachine extends TapTarget {
  WaffleMachine() : super(Layout.machine);

  final Map<MachineStatus, Sprite?> _sprites = {};

  MachineStatus get status => game.session.machineStatus;

  @override
  Future<void> onLoad() async {
    _sprites[MachineStatus.empty] = await game.spriteFor(
      'assets/images/machine/machine_open_empty.png',
    );
    _sprites[MachineStatus.cooking] = await game.spriteFor(
      'assets/images/machine/machine_closed_cooking.png',
    );
    _sprites[MachineStatus.cooked] = await game.spriteFor(
      'assets/images/machine/machine_open_cooked.png',
    );
  }

  @override
  void onTap() => game.tapMachine(this);

  double _t = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void paintBody(Canvas canvas, Rect r) {
    // The sprite is the largest object of the scene (~390 px); only its upper
    // part is the tap rect, the lower part sits behind the cutting board.
    final art = Layout.machineArt.shift(-Layout.machine.topLeft);
    softShadow(
      canvas,
      Rect.fromLTWH(art.left + 20, art.bottom - 74, art.width - 40, 46),
      alpha: 0.38,
      blur: 12,
    );
    final sprite = _sprites[status];
    if (sprite != null) {
      drawSpriteFit(canvas, sprite, art);
    } else {
      canvas.drawRRect(
        rr(art.deflate(40), 24),
        Paint()..color = const Color(0xFF9A9A9A),
      );
      drawText(canvas, status.name, art.center);
    }
    if (status == MachineStatus.cooking) {
      // steam puffs rising from the machine
      for (var i = 0; i < 4; i++) {
        final ph = (_t * 0.55 + i * 0.25) % 1.0;
        final x = art.center.dx - 60 + i * 40 + sin((_t + i) * 2) * 8;
        final y = art.top + 70 - ph * 70;
        canvas.drawCircle(
          Offset(x, y),
          12 + ph * 12,
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.55 * (1 - ph))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
    }
    if (status == MachineStatus.cooked) {
      canvas.drawRRect(
        rr(r.deflate(2), 22),
        Paint()
          ..color = const Color(0x882E9E4F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      labelPlate(
        canvas,
        Tr.ready,
        Offset(art.left + 78, r.top + 30),
        maxWidth: 150,
        size: 26,
        height: 38,
        fill: const Color(0xFFD7F5C8),
      );
    }
    // progress bar on the machine's front
    final bar = Rect.fromLTWH(r.left + 40, r.bottom - 30, r.width - 80, 20);
    canvas.drawRRect(rr(bar, 10), Paint()..color = const Color(0xCC3B2414));
    final p = game.session.cookProgress;
    if (p > 0) {
      canvas.drawRRect(
        rr(Rect.fromLTWH(bar.left, bar.top, bar.width * p, bar.height), 10),
        Paint()
          ..color = status == MachineStatus.cooked
              ? const Color(0xFF39B45F)
              : const Color(0xFFFF9F1C),
      );
    }
    canvas.drawRRect(
      rr(bar, 10),
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
  }
}
