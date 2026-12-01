import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/painting.dart';

import '../../domain/models/customer_state.dart';
import '../layout.dart';
import '../paint_utils.dart';
import '../waffle_game.dart';
import 'order_ticket.dart';

/// Shows the customer occupying display slot [index] (0 = left): sprite +
/// order ticket. A customer keeps its slot until it leaves.
class CustomerSlot extends PositionComponent
    with HasGameReference<WaffleGame>, TapCallbacks {
  CustomerSlot(this.index)
    : super(
        position: Vector2(Layout.slotRect(index).left, 0),
        size: Vector2(Layout.slotWidth, Layout.counterY),
      );

  final int index;
  Customer? shown;
  Sprite? _sprite;
  OrderTicket? ticket;

  @override
  void update(double dt) {
    super.update(dt);
    Customer? c;
    for (final x in game.session.customers) {
      if (x.slot == index) c = x;
    }
    if (c?.id == shown?.id) return;
    ticket?.removeFromParent();
    ticket = null;
    _sprite = null;
    shown = c;
    if (c == null) return;
    ticket = OrderTicket(
      c,
      Layout.ticketRect(index).shift(-Offset(position.x, position.y)),
    );
    add(ticket!);
    final n = (c.characterIndex + 1).toString().padLeft(2, '0');
    game.spriteFor('assets/images/customers/customer_$n.png').then((s) {
      if (shown == c) _sprite = s;
    });
  }

  /// Tapping the customer (anywhere in the slot but the ticket) opens or
  /// selects its order.
  @override
  void onTapDown(TapDownEvent event) {
    final c = shown;
    if (c != null) game.tapCustomer(c.id, ticket);
  }

  @override
  void render(Canvas canvas) {
    final c = shown;
    if (c == null) return;
    final h = Layout.customerHeight;
    final w = width - 10;
    final box = Rect.fromLTWH((width - w) / 2, Layout.customerBottom - h, w, h);
    final s = _sprite;
    if (s != null) {
      drawSpriteFit(canvas, s, box);
    } else {
      final color = HSVColor.fromAHSV(
        1,
        (c.characterIndex * 20.0) % 360,
        0.5,
        0.9,
      ).toColor();
      final cx = box.center.dx;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, box.top + 70),
          width: 120,
          height: 120,
        ),
        Paint()..color = color,
      );
      canvas.drawRRect(
        rr(Rect.fromLTWH(cx - 70, box.top + 120, 140, box.height - 120), 28),
        Paint()..color = color,
      );
    }
  }
}
