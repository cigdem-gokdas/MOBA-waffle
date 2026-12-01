import 'dart:ui';

import '../data/game_config.dart';
import '../data/ingredient_catalog.dart';
import '../domain/models/ingredient.dart';

/// All positions/sizes in logical pixels (1600x900), following
/// `art_source/ref_shop_layout.jpeg`.
abstract final class Layout {
  static const double width = GameConfig.logicalWidth;
  static const double height = GameConfig.logicalHeight;

  /// Counter top line (top band above, counter below).
  static const double counterY = 340;

  // ---- HUD ----
  /// Compact timer pill, top-left (above the Çay station), so it never eats
  /// ticket height.
  static const Rect timerHud = Rect.fromLTWH(30, 6, 190, 42);

  /// Prep countdown panel, centered on the 1600x900 frame.
  static const Rect prepBanner = Rect.fromLTWH(490, 280, 620, 340);

  // ---- Top-left stations ----
  static const Rect cayStation = Rect.fromLTWH(30, 54, 170, 278);
  static const Rect kahveStation = Rect.fromLTWH(208, 54, 170, 278);

  // ---- Customer area: 3 slots between the stations and the drinks column ----
  static const int slotCount = 3;
  static const double slotWidth = 300;
  static const double slotsLeft = 390;
  static const double ticketMargin = 8;
  static const double ticketW = slotWidth - 2 * ticketMargin; // 284
  static const double ticketH = 204;

  /// Tickets sit on the counter edge, in front of the customers.
  static const double ticketBottom = 330;
  static const double ticketTop = ticketBottom - ticketH; // 126

  /// Visual ticket height never drops below this (tap rect stays [ticketH]).
  static const double ticketMinVisualH = 170;

  /// Order-ticket content metrics (logical px).
  static const double ticketRowPitch = 33;
  static const double ticketIconSize = 32;
  static const double ticketTextSize = 26;
  static const double ticketTextMinSize = 20;
  static const double ticketHeaderH = 36;

  /// Customer sprite: ~244 tall, standing behind the counter / ticket.
  static const double customerBottom = 250;
  static const double customerHeight = 244;

  static Rect slotRect(int i) =>
      Rect.fromLTWH(slotsLeft + i * slotWidth, 0, slotWidth, counterY);
  static Rect ticketRect(int i) => Rect.fromLTWH(
      slotsLeft + i * slotWidth + ticketMargin, ticketTop, ticketW, ticketH);

  // ---- Fridge drinks (top-right column) ----
  static const double drinkW = 140;
  static const double drinkH = 140;
  static Rect drinkRect(int i) => Rect.fromLTWH(
      1300 + (i % 2) * (drinkW + 10), 30 + (i ~/ 2) * (drinkH + 10), drinkW, drinkH);

  // ---- Counter: left block ----
  static const Rect dough = Rect.fromLTWH(40, 380, 210, 340);
  static const double binW = 196;
  static const double binH = 124;
  static const double binGap = 11;
  static Rect binRect(int i) => Rect.fromLTWH(
      270 + (i % 3) * (binW + binGap),
      360 + (i ~/ 3) * (binH + binGap),
      binW,
      binH);

  // ---- Counter: right block ----
  static const double sauceW = 124;
  static const double sauceH = 160;
  static const int saucesPerRow = 5;
  static Rect sauceRect(int i) => Rect.fromLTWH(
      900 + (i % saucesPerRow) * (sauceW + 3),
      350 + (i ~/ saucesPerRow) * (sauceH + 4),
      sauceW,
      sauceH);

  static const Rect machine = Rect.fromLTWH(910, 530, 270, 290);
  static const Rect board = Rect.fromLTWH(1200, 530, 300, 220);
  static const Rect boardDrink = Rect.fromLTWH(1505, 560, 80, 120);
  static const Rect trashButton = Rect.fromLTWH(1200, 770, 170, 120);
  static const Rect serveButton = Rect.fromLTWH(1385, 770, 195, 120);

  /// Ticket-rect (selection tap) for slot [i].
  static Rect tapRectForSlot(int i) => ticketRect(i);

  /// Every tappable rect for the given unlocked ids, keyed by a debug name.
  static Map<String, Rect> tapRects(Set<String> unlocked) {
    final rects = <String, Rect>{
      'machine': machine,
      'dough': dough,
      'trash': trashButton,
      'serve': serveButton,
      for (var i = 0; i < slotCount; i++) 'ticket$i': ticketRect(i),
    };
    final items = IngredientCatalog.unlocked(unlocked);
    final bins = items.where((i) =>
        i.category == IngredientCategory.fruit ||
        i.category == IngredientCategory.topping);
    var b = 0;
    for (final i in bins) {
      rects[i.id] = binRect(b++);
    }
    var s = 0;
    for (final i in items.where((i) => i.category == IngredientCategory.sauce)) {
      rects[i.id] = sauceRect(s++);
    }
    var d = 0;
    for (final i in items.where((i) => i.isDrink)) {
      if (i.id == 'cay') {
        rects[i.id] = cayStation;
      } else if (i.id == 'kahve') {
        rects[i.id] = kahveStation;
      } else {
        rects[i.id] = drinkRect(d++);
      }
    }
    assert(_valid(rects), 'Tap targets overlap or are too small');
    return rects;
  }

  static bool _valid(Map<String, Rect> rects) {
    final e = rects.entries.toList();
    for (var i = 0; i < e.length; i++) {
      final r = e[i].value;
      if (r.width < GameConfig.minTapTarget ||
          r.height < GameConfig.minTapTarget) {
        return false;
      }
      for (var j = i + 1; j < e.length; j++) {
        if (r.overlaps(e[j].value)) return false;
      }
    }
    return true;
  }
}
