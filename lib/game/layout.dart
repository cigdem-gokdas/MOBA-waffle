import 'dart:ui';

import '../data/game_config.dart';
import '../data/ingredient_catalog.dart';
import '../domain/models/ingredient.dart';

/// All positions/sizes in logical pixels. The camera has a fixed height of
/// [height] and a variable width; everything below lives in a centered
/// "core" frame of [width] x [height] (16:9). Wider screens simply show more
/// wall / counter on both sides (see `WaffleGame.visibleRect`).
///
/// Composition follows the owner-approved shop interior (Ref-B): top ~45%
/// is the back wall (stations, customers behind the counter, drinks fridge),
/// bottom ~55% is one counter across the full width.
abstract final class Layout {
  static const double width = GameConfig.logicalWidth;
  static const double height = GameConfig.logicalHeight;

  /// Back edge of the counter (wall above, counter top below).
  static const double counterY = 404;

  /// Front edge of the counter top (dark fascia below).
  static const double counterFrontY = 838;

  // ---- HUD (top strip) ----
  /// Pause button tap rect, top-left (visual is a ~80 px round button).
  static const Rect pauseButton = Rect.fromLTWH(16, 0, 120, 120);

  /// Coin counter pill, right of the pause button.
  static const Rect coinHud = Rect.fromLTWH(160, 18, 250, 64);

  /// Stopwatch + MM:SS pill, top-right.
  static const Rect timerHud = Rect.fromLTWH(1334, 18, 250, 64);

  /// Compact prep banner in the wall area (no customers yet, nothing
  /// interactive is covered).
  static const Rect prepBanner = Rect.fromLTWH(560, 100, 480, 200);

  // ---- Back wall: stations on the left shelf ----
  static const Rect cayStation = Rect.fromLTWH(16, 132, 132, 204);
  static const Rect kahveStation = Rect.fromLTWH(156, 132, 132, 204);

  /// Wall shelf the stations stand on (decor).
  static const Rect stationShelf = Rect.fromLTWH(0, 336, 296, 18);

  // ---- Customers: 3 slots behind the counter ----
  static const int slotCount = 3;

  /// Slot pitch.
  static const double slotWidth = 290;
  static const double slotsLeft = 292;

  /// Order bubble: right of the customer's head, tail pointing at him/her.
  static const double ticketOffsetX = 146;
  static const double ticketW = 196;
  static const double ticketH = 212;
  static const double ticketTop = 96;
  static const double ticketBottom = ticketTop + ticketH; // 308

  /// Closed ("!") bubble visual height (tap rect stays [ticketH]).
  static const double ticketMinVisualH = 130;

  /// Height of the patience / open-window bar under the bubble.
  static const double ticketBarH = 16;

  /// Order-bubble content metrics (logical px).
  static const double ticketRowPitch = 32;
  static const double ticketIconSize = 30;
  static const double ticketTextSize = 22;
  static const double ticketTextMinSize = 15;
  static const double ticketHeaderH = 12;

  /// Customer sprite: bottom is hidden behind the counter.
  static const double customerBottom = 470;
  static const double customerHeight = 330;

  /// X of the customer's center inside its slot.
  static const double customerCenterX = 95;

  static Rect slotRect(int i) =>
      Rect.fromLTWH(slotsLeft + i * slotWidth, 0, slotWidth, counterY);
  static Rect ticketRect(int i) => Rect.fromLTWH(
    slotsLeft + i * slotWidth + ticketOffsetX,
    ticketTop,
    ticketW,
    ticketH,
  );

  // ---- Fridge drinks (right, glass shelves: 3 columns x 2 rows) ----
  static const Rect fridge = Rect.fromLTWH(1212, 108, 384, 298);
  static const double drinkW = 120;
  static const double drinkH = 126;
  static const double drinksLeft = 1224;
  static const double drinksTop = 142;
  static const int drinkCols = 3;
  static const int drinkSlots = 6;
  static Rect drinkRect(int i) {
    assert(i >= 0 && i < drinkSlots);
    return Rect.fromLTWH(
      drinksLeft + (i % drinkCols) * (drinkW + 2),
      drinksTop + (i ~/ drinkCols) * (drinkH + 2),
      drinkW,
      drinkH,
    );
  }

  // ---- Counter: left (batter) ----
  static const Rect dough = Rect.fromLTWH(14, 418, 198, 330);

  // Sauces: one row of up to 7 bottles in a rack on the back of the counter.
  static const double sauceW = 120;
  static const double sauceH = 142;
  static const double sauceGap = 2;
  static const int sauceSlots = 7;
  static const double sauceLeft = 220;
  static const double sauceTop = 410;
  static Rect sauceRect(int i) {
    assert(i >= 0 && i < sauceSlots);
    return Rect.fromLTWH(
      sauceLeft + i * (sauceW + sauceGap),
      sauceTop,
      sauceW,
      sauceH,
    );
  }

  // Fruit/topping bins sunk into the counter: 6 columns x 2 rows = 12 slots,
  // row-major, under the sauce rack.
  static const double binW = 138;
  static const double binH = 122;
  static const double binGap = 2;
  static const int binCols = 6;
  static const int binSlots = 12;
  static const double binLeft = 220;
  static const double binTop = 574;
  static Rect binRect(int i) {
    assert(i >= 0 && i < binSlots);
    return Rect.fromLTWH(
      binLeft + (i % binCols) * (binW + binGap),
      binTop + (i ~/ binCols) * (binH + binGap),
      binW,
      binH,
    );
  }

  // ---- Counter: center-right (the star of the scene) ----
  /// Full art box of the waffle machine (~390 px, largest object).
  static const Rect machineArt = Rect.fromLTWH(1086, 404, 388, 388);

  /// Machine tap rect (its lower part is covered by the cutting board).
  static const Rect machine = Rect.fromLTWH(1116, 410, 344, 268);

  static const Rect board = Rect.fromLTWH(1096, 714, 290, 120);
  static const Rect boardDrink = Rect.fromLTWH(1392, 708, 84, 124);

  static const Rect serveButton = Rect.fromLTWH(1474, 416, 120, 120);
  static const Rect trashButton = Rect.fromLTWH(1474, 548, 120, 120);

  /// Decor: paper cups below the trash / serve column.
  static const Rect cupsDecor = Rect.fromLTWH(1482, 690, 112, 136);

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
