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
import 'tap_target.dart';

/// Code-drawn order card; tapping it selects its customer.
class OrderTicket extends TapTarget {
  OrderTicket(this.customer, super.rect) {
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

  /// Visual card height for this order: grows with the item rows, bottom
  /// anchored on the counter edge so the customer's face stays visible.
  double get cardHeight => min(
    Layout.ticketH,
    max(
      Layout.ticketMinVisualH,
      Layout.ticketHeaderH + Layout.ticketRowPitch * itemIds.length + 6,
    ),
  );

  void _paintClosed(Canvas canvas, Rect area) {
    final r = Rect.fromLTWH(
      area.left,
      area.bottom - Layout.ticketMinVisualH,
      area.width,
      Layout.ticketMinVisualH,
    );
    final left = customer.remainingOpenWindow(game.session.elapsed);
    final frac = (left / GameConfig.orderOpenWindow).clamp(0.0, 1.0);
    final pulse = 0.5 + 0.5 * sin(_t * 8);
    canvas.drawRRect(rr(r, 14), Paint()..color = kCream);
    canvas.drawRRect(
      rr(r.deflate(3), 14),
      Paint()
        ..color = Color.lerp(
          const Color(0xFFFF9F1C),
          const Color(0xFFD62828),
          pulse * (1 - frac),
        )!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    final bar = Rect.fromLTWH(r.left + 16, r.top + 16, r.width - 32, 12);
    canvas.drawRRect(rr(bar, 6), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(
      rr(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), 6),
      Paint()..color = const Color(0xFFFF9F1C),
    );
    drawText(
      canvas,
      '!',
      Offset(r.center.dx, r.center.dy - 6),
      size: 96,
      color: const Color(0xFFD62828),
    );
    drawText(
      canvas,
      '${left.ceil()}',
      Offset(r.center.dx, r.bottom - 26),
      size: 28,
      color: kWoodDark,
    );
  }

  @override
  void paintBody(Canvas canvas, Rect area) {
    if (!customer.isOpen) {
      _paintClosed(canvas, area);
      return;
    }
    final r = Rect.fromLTWH(
      area.left,
      area.bottom - cardHeight,
      area.width,
      cardHeight,
    );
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
    canvas.drawRRect(rr(r, 14), Paint()..color = kCream);
    final borderColor = urgentNow
        ? Color.lerp(const Color(0xFFD62828), const Color(0xFFFF8A80), pulse)!
        : isSelected
        ? const Color(0xFFFF9F1C)
        : kWoodDark;
    canvas.drawRRect(
      rr(r.deflate(isSelected ? 4 : 1.5), 14),
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected
            ? 8
            : urgentNow
            ? 6
            : 3,
    );

    // patience bar
    final frac = (remaining / GameConfig.patienceDuration).clamp(0.0, 1.0);
    final bar = Rect.fromLTWH(r.left + 16, r.top + 16, r.width - 32, 12);
    canvas.drawRRect(rr(bar, 6), Paint()..color = const Color(0x33000000));
    final barColor = urgentNow
        ? Color.lerp(const Color(0xFFD62828), const Color(0xFFFF5252), pulse)!
        : frac > 0.5
        ? const Color(0xFF2E9E4F)
        : const Color(0xFFF4A300);
    canvas.drawRRect(
      rr(Rect.fromLTWH(bar.left, bar.top, bar.width * frac, bar.height), 6),
      Paint()..color = barColor,
    );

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
      final textX = iconRect.right + 10;
      final maxW = r.right - 14 - textX;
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

    if (isSelected) {
      final pill = Rect.fromCenter(
        center: Offset(r.center.dx, r.top - 2),
        width: 112,
        height: 32,
      );
      canvas.drawRRect(rr(pill, 16), Paint()..color = const Color(0xFFFF9F1C));
      drawText(
        canvas,
        Tr.selected,
        pill.center,
        size: 22,
        color: const Color(0xFFFFFFFF),
      );
    }
    canvas.restore();
  }
}
