import 'dart:math';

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
  void onRemove() {
    ticket?.removeFromParent();
    super.onRemove();
  }

  double _t = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _t += dt;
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
    // The bubble lives in the world (above the counter and the neighbouring
    // customers) so it can overlap them; it is attached to its customer by
    // the tail and by position.
    ticket = OrderTicket(c, Layout.ticketRect(index));
    game.world.add(ticket!);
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
    final w = h * 360 / 512;
    // gentle idle bob; the lower body is hidden behind the counter anyway
    final bob = sin(_t * 2.2 + index * 1.7) * 3;
    final box = Rect.fromLTWH(
      Layout.customerCenterX - w / 2,
      Layout.customerBottom - h + bob,
      w,
      h,
    );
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
          center: Offset(cx, box.top + 100),
          width: 150,
          height: 150,
        ),
        Paint()..color = color,
      );
      canvas.drawRRect(
        rr(Rect.fromLTWH(cx - 80, box.top + 170, 160, box.height - 170), 28),
        Paint()..color = color,
      );
    }
  }
}
