import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/session/game_session.dart';
import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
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

  @override
  void paintBody(Canvas canvas, Rect r) {
    final art = Rect.fromLTWH(r.left, r.top, r.width, r.height - 34);
    final sprite = _sprites[status];
    if (sprite != null) {
      drawSpriteFit(canvas, sprite, art);
    } else {
      canvas.drawRRect(
        rr(art.deflate(20), 24),
        Paint()..color = const Color(0xFF9A9A9A),
      );
      drawText(canvas, status.name, art.center);
    }
    if (status == MachineStatus.cooked) {
      canvas.drawRRect(
        rr(r.deflate(2), 18),
        Paint()
          ..color = const Color(0xFF2E9E4F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      drawText(
        canvas,
        Tr.ready,
        Offset(r.center.dx, r.top + 14),
        size: 24,
        color: const Color(0xFF1B7A3A),
      );
    }
    // progress bar
    final bar = Rect.fromLTWH(r.left + 10, r.bottom - 26, r.width - 20, 18);
    canvas.drawRRect(rr(bar, 9), Paint()..color = const Color(0x66000000));
    final p = game.session.cookProgress;
    if (p > 0) {
      canvas.drawRRect(
        rr(Rect.fromLTWH(bar.left, bar.top, bar.width * p, bar.height), 9),
        Paint()
          ..color = status == MachineStatus.cooked
              ? const Color(0xFF2E9E4F)
              : const Color(0xFFFF9F1C),
      );
    }
  }
}
