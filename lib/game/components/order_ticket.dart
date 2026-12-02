import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../data/game_config.dart';
import '../../data/ingredient_catalog.dart';
import '../../domain/models/customer_state.dart';
import '../../l10n/strings_tr.dart';
import '../layout.dart';
import '../overlay_style.dart';
import '../paint_utils.dart';
import '../scene_art.dart';
import '../topping_painters.dart';
import 'tap_target.dart';

/// One laid-out row of the bubble's item list.
class TicketRow {
  TicketRow(this.id, this.text, this.height);
  final String id;
  final LabelFit text;
  final double height;
}

/// Measured content of an order bubble (pure layout, no canvas needed so it
/// can be unit-tested for the longest possible orders).
class TicketLayout {
  TicketLayout._(
    this.extras,
    this.drinkId,
    this.rows,
    this.drinkText,
    this.bodyH,
  );

  /// Fruit/topping/sauce ids in catalog order.
  final List<String> extras;
  final String? drinkId;
  final List<TicketRow> rows;
  final LabelFit? drinkText;

  /// Visual height of the bubble body (the tap rect is [Layout.ticketH]).
  final double bodyH;

  static const double _gap = 4;
  static const double drinkIcon = 32;
  static const double previewGap = 10;

  /// X offset (inside the bubble) of the item-list column.
  static double get listLeft =>
      Layout.ticketPad + Layout.ticketPreviewW + previewGap;
  static double get listWidth => Layout.ticketW - listLeft - Layout.ticketPad;
  static double get drinkTextWidth => Layout.ticketPreviewW - drinkIcon - 4;

  factory TicketLayout.of(Iterable<String> extras, String? drinkId) {
    final ids = [
      ...IngredientCatalog.all.map((i) => i.id).where(extras.toSet().contains),
    ];
    final iconW = Layout.ticketIconSize + 6;
    final rows = <TicketRow>[];
    var rightH = 0.0;
    for (final id in ids) {
      final f = fitLabel(
        Tr.ingredientNames[id] ?? id,
        size: Layout.ticketTextSize,
        minSize: Layout.ticketTextMinSize,
        maxWidth: listWidth - iconW,
        align: TextAlign.left,
      );
      final h = max(Layout.ticketIconSize, f.size.height);
      rows.add(TicketRow(id, f, h));
      rightH += h;
    }
    if (rows.length > 1) rightH += _gap * (rows.length - 1);
    LabelFit? dt;
    var leftH = Layout.ticketPreviewH;
    if (drinkId != null) {
      dt = fitLabel(
        Tr.ingredientNames[drinkId] ?? drinkId,
        size: Layout.ticketTextSize,
        minSize: Layout.ticketTextMinSize,
        maxWidth: drinkTextWidth,
        align: TextAlign.left,
      );
      leftH += 6 + max(drinkIcon, dt.size.height);
    }
    final bodyH = max(
      Layout.ticketMinVisualH,
      Layout.ticketPad +
          max(leftH, rightH) +
          6 +
          Layout.ticketBarH +
          Layout.ticketPad -
          2,
    );
    return TicketLayout._(ids, drinkId, rows, dt, bodyH);
  }
}

/// Speech-bubble order card above its customer's head (tail points down at
/// him/her); tapping it opens / selects the customer.
class OrderTicket extends TapTarget {
  OrderTicket(this.customer, super.rect) {
    priority = 20;
  }

  final Customer customer;
  final Map<String, Sprite?> _icons = {};
  Sprite? _waffle;
  TicketLayout? _layout;
  double _t = 0;

  TicketLayout get layout => _layout ??= TicketLayout.of(
    customer.order.extras,
    customer.order.drinkId,
  );

  bool get selected =>
      customer.isOpen && game.session.selectedCustomerId == customer.id;
  double get remaining => customer.remainingPatience(game.session.elapsed);
  bool get urgent =>
      customer.isOpen && remaining <= GameConfig.urgencyThreshold;

  @override
  Future<void> onLoad() async {
    _waffle = await game.spriteFor('assets/images/waffle/waffle_cooked.png');
    final order = customer.order;
    for (final id in [
      ...order.extras,
      if (order.drinkId != null) order.drinkId!,
    ]) {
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

  /// Bubble body rect: bottom-anchored in the tap rect, centered horizontally.
  Rect _bubble(Rect area, double w, double h) =>
      Rect.fromLTWH(area.center.dx - w / 2, area.bottom - h, w, h);

  void _tail(Canvas canvas, Rect b, Color fill, Color edge, double strokeW) {
    final cx = b.center.dx;
    final tail = Path()
      ..moveTo(cx - 16, b.bottom - 3)
      ..lineTo(cx + 2, b.bottom + 24)
      ..lineTo(cx + 16, b.bottom - 3);
    canvas.drawPath(tail..close(), Paint()..color = fill);
    canvas.drawPath(
      Path()
        ..moveTo(cx - 16, b.bottom - 2)
        ..lineTo(cx + 2, b.bottom + 24)
        ..lineTo(cx + 16, b.bottom - 2),
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    // erase the bubble outline across the tail mouth
    canvas.drawRect(
      Rect.fromLTRB(cx - 14, b.bottom - strokeW / 2 - 1, cx + 14, b.bottom + 2),
      Paint()..color = fill,
    );
  }

  void _bar(Canvas canvas, Rect b, double frac, Color color) {
    final bar = Rect.fromLTWH(
      b.left + Layout.ticketPad,
      b.bottom - Layout.ticketPad + 2 - Layout.ticketBarH,
      b.width - 2 * Layout.ticketPad,
      Layout.ticketBarH,
    );
    canvas.drawRRect(rr(bar, 7), Paint()..color = const Color(0xFF5A3A24));
    final w = (bar.width - 4) * frac;
    if (w > 1) {
      canvas.drawRRect(
        rr(Rect.fromLTWH(bar.left + 2, bar.top + 2, w, bar.height - 4), 5),
        Paint()..color = color,
      );
    }
    canvas.drawRRect(
      rr(bar, 7),
      Paint()
        ..color = kInkLine
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  void _paintClosed(Canvas canvas, Rect area) {
    final b = _bubble(area, 150, Layout.ticketMinVisualH + 6);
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
      Offset(b.center.dx, b.top + 46),
      size: 78,
      color: const Color(0xFFFF9F1C),
      outlineWidth: 8,
    );
    drawText(
      canvas,
      '${left.ceil()}',
      Offset(b.center.dx, b.bottom - 38),
      size: 24,
      color: kWoodDark,
    );
    _bar(
      canvas,
      b,
      frac,
      Color.lerp(
        const Color(0xFFFF9F1C),
        const Color(0xFFD62828),
        pulse * (1 - frac),
      )!,
    );
  }

  void _icon(Canvas canvas, String id, Rect box) {
    final s = _icons[id];
    if (s != null) {
      drawSpriteFit(canvas, s, box);
    } else {
      canvas.drawCircle(
        box.center,
        box.width / 2 - 2,
        Paint()..color = overlayColor(id),
      );
      canvas.drawCircle(
        box.center,
        box.width / 2 - 2,
        Paint()
          ..color = const Color(0x66000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  void paintBody(Canvas canvas, Rect area) {
    if (!customer.isOpen) {
      _paintClosed(canvas, area);
      return;
    }
    final lay = layout;
    final r = _bubble(area, Layout.ticketW, lay.bodyH);
    final isSelected = selected;
    final urgentNow = urgent && customer.status == CustomerStatus.waiting;
    final pulse = urgentNow ? 0.5 + 0.5 * sin(_t * 10) : 0.0;
    canvas.save();
    if (urgentNow) {
      final k = 1 + 0.02 * sin(_t * 10);
      canvas
        ..translate(r.center.dx, r.bottom)
        ..scale(k)
        ..translate(-r.center.dx, -r.bottom);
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

    // left column: mini waffle preview (same painters as the cutting board)
    final pre = Rect.fromLTWH(
      r.left + Layout.ticketPad,
      r.top + Layout.ticketPad,
      Layout.ticketPreviewW,
      Layout.ticketPreviewH,
    );
    softShadow(
      canvas,
      Rect.fromCenter(
        center: pre.center.translate(0, pre.height * 0.42),
        width: pre.width * 0.9,
        height: 10,
      ),
      alpha: 0.25,
      blur: 4,
    );
    paintWaffleStack(canvas, pre, lay.extras, waffle: _waffle);
    final drink = lay.drinkId;
    if (drink != null) {
      final dy = pre.bottom + 6;
      final dt = lay.drinkText!;
      final rowH = max(TicketLayout.drinkIcon, dt.size.height);
      _icon(
        canvas,
        drink,
        Rect.fromLTWH(
          pre.left,
          dy + (rowH - TicketLayout.drinkIcon) / 2,
          TicketLayout.drinkIcon,
          TicketLayout.drinkIcon,
        ),
      );
      dt.painter.paint(
        canvas,
        Offset(
          pre.left + TicketLayout.drinkIcon + 4,
          dy + (rowH - dt.size.height) / 2,
        ),
      );
    }

    // right column: item list (icon + full name, wrapped, never truncated)
    final x0 = r.left + TicketLayout.listLeft;
    var y = r.top + Layout.ticketPad;
    for (final row in lay.rows) {
      final ic = Layout.ticketIconSize;
      _icon(
        canvas,
        row.id,
        Rect.fromLTWH(x0, y + (row.height - ic) / 2, ic, ic),
      );
      row.text.painter.paint(
        canvas,
        Offset(x0 + ic + 6, y + (row.height - row.text.size.height) / 2),
      );
      y += row.height + 4;
    }

    // patience bar inside the bubble's bottom
    final frac = (remaining / GameConfig.patienceDuration).clamp(0.0, 1.0);
    final barColor = urgentNow
        ? Color.lerp(const Color(0xFFD62828), const Color(0xFFFF5252), pulse)!
        : frac > 0.5
        ? const Color(0xFF39B45F)
        : const Color(0xFFF4A300);
    _bar(canvas, r, frac, barColor);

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
