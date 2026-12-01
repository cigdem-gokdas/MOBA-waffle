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
  /// Pause button, top-left corner (>= minTapTarget square).
  static const Rect pauseButton = Rect.fromLTWH(30, 6, 120, 120);

  /// Compact timer pill, right of the pause button.
  static const Rect timerHud = Rect.fromLTWH(160, 6, 190, 42);

  /// Running coin counter, right of the timer (clear of the stations
  /// below and the ticket row).
  static const Rect coinHud = Rect.fromLTWH(360, 6, 150, 42);

  /// Prep countdown panel, centered on the 1600x900 frame.
  static const Rect prepBanner = Rect.fromLTWH(490, 280, 620, 340);

  // ---- Top-left stations ----
  static const Rect cayStation = Rect.fromLTWH(30, 132, 130, 200);
  static const Rect kahveStation = Rect.fromLTWH(168, 132, 130, 200);

  // ---- Customer area: 3 slots between the stations and the drinks column ----
  static const int slotCount = 3;
  static const double slotWidth = 300;
  static const double slotsLeft = 308;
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
    slotsLeft + i * slotWidth + ticketMargin,
    ticketTop,
    ticketW,
    ticketH,
  );

  // ---- Fridge drinks (top-right grid: 3 columns x 2 rows = 6 slots, 5 used) ----
  static const double drinkW = 120;
  static const double drinkH = 154;
  static const double drinksLeft = 1216;
  static const int drinkCols = 3;
  static const int drinkSlots = 6;
  static Rect drinkRect(int i) {
    assert(i >= 0 && i < drinkSlots);
    return Rect.fromLTWH(
      drinksLeft + (i % drinkCols) * (drinkW + 9),
      10 + (i ~/ drinkCols) * (drinkH + 8),
      drinkW,
      drinkH,
    );
  }

  // ---- Counter: left block ----
  static const Rect dough = Rect.fromLTWH(40, 380, 210, 340);

  // Sauces: one row of up to 7 bottles along the back of the counter.
  static const double sauceW = 126;
  static const double sauceH = 150;
  static const double sauceGap = 6;
  static const int sauceSlots = 7;
  static Rect sauceRect(int i) {
    assert(i >= 0 && i < sauceSlots);
    return Rect.fromLTWH(262 + i * (sauceW + sauceGap), 352, sauceW, sauceH);
  }

  // Fruit/topping bins: 4 columns x 3 rows = 12 slots, row-major, under the
  // sauce row and left of the machine.
  static const double binW = 154;
  static const double binH = 120;
  static const double binGap = 6;
  static const int binCols = 4;
  static const int binSlots = 12;
  static Rect binRect(int i) {
    assert(i >= 0 && i < binSlots);
    return Rect.fromLTWH(
      262 + (i % binCols) * (binW + binGap),
      512 + (i ~/ binCols) * (binH + binGap),
      binW,
      binH,
    );
  }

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
      'pause': pauseButton,
      for (var i = 0; i < slotCount; i++) 'ticket$i': ticketRect(i),
    };
    final items = IngredientCatalog.unlocked(unlocked);
    final bins = items.where(
      (i) =>
          i.category == IngredientCategory.fruit ||
          i.category == IngredientCategory.topping,
    );
    var b = 0;
    for (final i in bins) {
      rects[i.id] = binRect(b++);
    }
    var s = 0;
    for (final i in items.where(
      (i) => i.category == IngredientCategory.sauce,
    )) {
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
