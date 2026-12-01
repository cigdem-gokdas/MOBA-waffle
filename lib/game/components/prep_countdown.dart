import 'dart:ui';

import 'package:flame/components.dart';

import '../../domain/session/game_session.dart';
import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import '../waffle_game.dart';

/// Big 15 -> 0 "Hazırlık" overlay; visible only during the prep phase.
/// Title, number and "Hazırlan!" are laid out as one vertically centered
/// block inside a single dark panel that is centered on the frame.
class PrepCountdown extends PositionComponent
    with HasGameReference<WaffleGame> {
  PrepCountdown()
    : super(
        position: Vector2(Layout.prepBanner.left, Layout.prepBanner.top),
        size: Vector2(Layout.prepBanner.width, Layout.prepBanner.height),
        priority: 60,
      );

  static const double titleSize = 32;
  static const double numberSize = 76;
  static const double labelSize = 24;
  static const double gap = 4;

  bool get visible => game.session.phase == SessionPhase.prep;
  int get number => game.session.prepRemaining.ceil();

  /// Bounding rects (panel-local) of title, number and label, centered as a
  /// block. Exposed so tests can check everything sits inside the panel.
  static List<Rect> contentRects(
    double panelW,
    double panelH,
    String numberText,
  ) {
    final sizes = [
      measureText(Tr.prep, titleSize),
      measureText(numberText, numberSize),
      measureText(Tr.getReady, labelSize),
    ];
    final total = sizes.fold<double>(0, (a, s) => a + s.height) + gap * 2;
    var y = (panelH - total) / 2;
    final out = <Rect>[];
    for (final s in sizes) {
      out.add(Rect.fromLTWH((panelW - s.width) / 2, y, s.width, s.height));
      y += s.height + gap;
    }
    return out;
  }

  @override
  void render(Canvas canvas) {
    if (!visible) return;
    final panel = Rect.fromLTWH(0, 0, width, height);
    dropShadow(canvas, rr(panel, 26), dy: 8, blur: 10, alpha: 0.35);
    inkRRect(canvas, rr(panel, 26), const Color(0xFF7A4A2A), stroke: 5);
    inkRRect(
      canvas,
      rr(panel.deflate(10), 18),
      const Color(0xFFFFF1D0),
      stroke: 3,
    );
    final rects = contentRects(width, height, '$number');
    drawOutlinedText(
      canvas,
      Tr.prep,
      rects[0].center,
      size: titleSize,
      color: const Color(0xFFFFB300),
      outlineWidth: 6,
    );
    drawOutlinedText(
      canvas,
      '$number',
      rects[1].center,
      size: numberSize,
      color: const Color(0xFFFFFFFF),
      outlineWidth: 9,
    );
    drawText(
      canvas,
      Tr.getReady,
      rects[2].center,
      size: labelSize,
      color: kInk,
    );
  }
}
