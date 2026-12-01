import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../data/game_config.dart';
import '../../data/ingredient_catalog.dart';
import '../../domain/models/customer_state.dart';
import '../../l10n/strings_tr.dart';
import '../overlay_style.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import 'tap_target.dart';

/// Speech-bubble order card attached to its customer (tail points at the
/// customer); tapping it opens / selects the customer.
class OrderTicket extends TapTarget {
  OrderTicket(this.customer, super.rect) {
    priority = 20;
    final order = customer.order;
    itemIds = [
      ...IngredientCatalog.all.map((i) => i.id).where(order.extras.contains),
      if (order.drinkId != null) order.drinkId!,
    ];
  }

  final Customer customer;
  late final List<String> itemIds;
  final Map<String, Sprite?> _icons = {};
  double _t = 0;

  bool get selected =>
      customer.isOpen && game.session.selectedCustomerId == customer.id;
  double get remaining => customer.remainingPatience(game.session.elapsed);
  bool get urgent =>
      customer.isOpen && remaining <= GameConfig.urgencyThreshold;

  @override
  Future<void> onLoad() async {
    for (final id in itemIds) {
      _icons[id] = await game.spriteFor(IngredientCatalog.byId(id)!.assetPath);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
  }

  @override
  void onTap() => game.tapCustomer(customer.id, this);

  /// Visual bubble height for this order: grows with the item rows.
  double get cardHeight => min(
    Layout.ticketH - Layout.ticketBarH - 8,
    max(
      Layout.ticketMinVisualH,
      Layout.ticketHeaderH + Layout.ticketRowPitch * itemIds.length + 12,
    ),
  );

  /// Bubble body (above the bar) and tail, in local coordinates.
  Rect _bubble(Rect area) => Rect.fromLTWH(
    area.left,
    area.bottom - Layout.ticketBarH - 8 - cardHeight,
    area.width,
    cardHeight,
  );

  void _tail(Canvas canvas, Rect b, Color fill, Color edge, double strokeW) {
    final y1 = b.bottom - 50, y2 = b.bottom - 20;
    final tip = Offset(b.left - 36, b.bottom - 2);
    final tail = Path()
      ..moveTo(b.left + 3, y1)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(b.left + 3, y2);
    canvas.drawPath(tail..close(), Paint()..color = fill);
    canvas.drawPath(
      Path()
        ..moveTo(b.left + 3, y1)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(b.left + 3, y2),
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    // erase the bubble outline across the tail mouth
    canvas.drawRect(
      Rect.fromLTRB(b.left - 2.5, y1 + 2, b.left + 5, y2 - 2),
      Paint()..color = fill,
    );
  }

  void _bar(Canvas canvas, Rect area, double frac, Color color) {
    final bar = Rect.fromLTWH(
      area.left + 8,
      area.bottom - Layout.ticketBarH,
      area.width - 16,
      Layout.ticketBarH,
    );
    dropShadow(canvas, rr(bar, 8), dy: 3, blur: 3, alpha: 0.28);
    canvas.drawRRect(rr(bar, 8), Paint()..color = const Color(0xFF5A3A24));
    final w = (bar.width - 4) * frac;
    if (w > 1) {
      canvas.drawRRect(
        rr(Rect.fromLTWH(bar.left + 2, bar.top + 2, w, bar.height - 4), 6),
        Paint()..color = color,
      );
    }
    canvas.drawRRect(
      rr(bar, 8),
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _paintClosed(Canvas canvas, Rect area) {
    final b = Rect.fromLTWH(
      area.left + 20,
      area.bottom - Layout.ticketBarH - 8 - Layout.ticketMinVisualH,
      area.width - 40,
      Layout.ticketMinVisualH,
    );
    final left = customer.remainingOpenWindow(game.session.elapsed);
    final frac = (left / GameConfig.orderOpenWindow).clamp(0.0, 1.0);
    final pulse = 0.5 + 0.5 * sin(_t * 8);
    final edge = Color.lerp(
      kInkLine,
      const Color(0xFFD62828),
      pulse * (1 - frac),
    )!;
    dropShadow(canvas, rr(b, 24), dy: 6, blur: 7, alpha: 0.3);
    inkRRect(canvas, rr(b, 24), kPlate, stroke: 4.5, ink: edge);
    _tail(canvas, b, kPlate, edge, 4.5);
    drawOutlinedText(
      canvas,
      '!',
      Offset(b.center.dx, b.center.dy - 8),
      size: 92,
      color: const Color(0xFFFF9F1C),
      outlineWidth: 9,
    );
    drawText(
      canvas,
      '${left.ceil()}',
      Offset(b.center.dx, b.bottom - 24),
      size: 28,
      color: kWoodDark,
    );
    _bar(
      canvas,
      area,
      frac,
      Color.lerp(
        const Color(0xFFFF9F1C),
        const Color(0xFFD62828),
        pulse * (1 - frac),
      )!,
    );
  }

  @override
  void paintBody(Canvas canvas, Rect area) {
    if (!customer.isOpen) {
      _paintClosed(canvas, area);
      return;
    }
    final r = _bubble(area);
    final isSelected = selected;
    final urgentNow = urgent && customer.status == CustomerStatus.waiting;
    final pulse = urgentNow ? 0.5 + 0.5 * sin(_t * 10) : 0.0;
    canvas.save();
    if (urgentNow) {
      final k = 1 + 0.025 * sin(_t * 10);
      canvas
        ..translate(r.center.dx, r.center.dy)
        ..scale(k)
        ..translate(-r.center.dx, -r.center.dy);
    }
    final edge = urgentNow
        ? Color.lerp(const Color(0xFFD62828), const Color(0xFFFF8A80), pulse)!
        : isSelected
        ? const Color(0xFFFF8A00)
        : kInkLine;
    final edgeW = isSelected || urgentNow ? 6.0 : 4.5;
    if (isSelected) {
      canvas.drawRRect(
        rr(r.inflate(3), 26),
        Paint()
          ..color = const Color(0xCCFFB300)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }
    dropShadow(canvas, rr(r, 24), dy: 6, blur: 7, alpha: 0.3);
    inkRRect(canvas, rr(r, 24), kPlate, stroke: edgeW, ink: edge);
    _tail(canvas, r, kPlate, edge, edgeW);

    // item rows
    final icon = Layout.ticketIconSize;
    var y = r.top + Layout.ticketHeaderH;
    for (final id in itemIds) {
      final iconRect = Rect.fromLTWH(r.left + 14, y, icon, icon);
      final s = _icons[id];
      if (s != null) {
        drawSpriteFit(canvas, s, iconRect);
      } else {
        canvas.drawCircle(
          iconRect.center,
          icon / 2 - 2,
          Paint()..color = overlayColor(id),
        );
        canvas.drawCircle(
          iconRect.center,
          icon / 2 - 2,
          Paint()
            ..color = const Color(0x66000000)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      final name = Tr.ingredientNames[id] ?? id;
      final textX = iconRect.right + 8;
      final maxW = r.right - 12 - textX;
      var fs = Layout.ticketTextSize;
      while (fs > Layout.ticketTextMinSize &&
          measureText(name, fs).width > maxW) {
        fs -= 1;
      }
      final h = measureText(name, fs).height;
      drawText(
        canvas,
        name,
        Offset(textX, y + (icon - h) / 2),
        size: fs,
        centered: false,
        maxWidth: maxW,
      );
      y += Layout.ticketRowPitch;
    }

    // patience bar under the bubble
    final frac = (remaining / GameConfig.patienceDuration).clamp(0.0, 1.0);
    final barColor = urgentNow
        ? Color.lerp(const Color(0xFFD62828), const Color(0xFFFF5252), pulse)!
        : frac > 0.5
        ? const Color(0xFF39B45F)
        : const Color(0xFFF4A300);
    _bar(canvas, area, frac, barColor);

    if (isSelected) {
      final pill = Rect.fromCenter(
        center: Offset(r.center.dx, r.top - 2),
        width: 96,
        height: 28,
      );
      inkRRect(canvas, rr(pill, 14), const Color(0xFFFF9F1C), stroke: 3);
      drawText(
        canvas,
        Tr.selected,
        pill.center,
        size: 19,
        color: const Color(0xFFFFFFFF),
      );
    }
    canvas.restore();
  }
}
