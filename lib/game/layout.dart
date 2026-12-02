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
  static const double counterFrontY = 856;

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
  static const Rect cayStation = Rect.fromLTWH(38, 132, 126, 204);
  static const Rect kahveStation = Rect.fromLTWH(168, 132, 126, 204);

  /// Wall shelf the stations stand on (decor).
  static const Rect stationShelf = Rect.fromLTWH(0, 336, 304, 18);

  // ---- Customers: 3 slots behind the counter ----
  static const int slotCount = 3;

  /// Slot pitch. The three slots span the band between the tea/coffee shelf
  /// and the drinks fridge; every bubble stays inside its own slot column.
  static const double slotWidth = 302;
  static const double slotsLeft = 298;

  /// Order bubble: directly ABOVE its own customer's head (inside the slot
  /// column), tail pointing down at him/her.
  static const double ticketMargin = 8;
  static const double ticketW = slotWidth - 2 * ticketMargin; // 286
  static const double ticketH = 166;
  static const double ticketTop = 106;
  static const double ticketBottom = ticketTop + ticketH; // 272

  /// Closed ("!") bubble visual height (tap rect stays [ticketH]).
  static const double ticketMinVisualH = 124;

  /// Height of the patience / open-window bar inside the bubble's bottom.
  static const double ticketBarH = 14;

  /// Order-bubble content metrics (logical px).
  static const double ticketIconSize = 22;
  static const double ticketTextSize = 16;
  static const double ticketTextMinSize = 14;
  static const double ticketPad = 10;

  /// Mini waffle preview (left column of the bubble).
  static const double ticketPreviewW = 92;
  static const double ticketPreviewH = 59;

  /// Customer sprite: bottom is hidden behind the counter. Small enough that
  /// the bubble above the head fits in the wall band.
  static const double customerBottom = 494;
  static const double customerHeight = 228;
  static const double customerWidth = customerHeight * 360 / 512;

  /// X of the customer's center inside its slot.
  static const double customerCenterX = slotWidth / 2;

  static Rect slotRect(int i) =>
      Rect.fromLTWH(slotsLeft + i * slotWidth, 0, slotWidth, counterY);
  static Rect ticketRect(int i) => Rect.fromLTWH(
    slotsLeft + i * slotWidth + ticketMargin,
    ticketTop,
    ticketW,
    ticketH,
  );

  /// Visual rect of the customer sprite in slot [i] (world coordinates).
  static Rect customerRect(int i) => Rect.fromLTWH(
    slotsLeft + i * slotWidth + customerCenterX - customerWidth / 2,
    customerBottom - customerHeight,
    customerWidth,
    customerHeight,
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
  static const double sauceH = 132;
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

  // Fruit / topping pans sunk into the counter, under the sauce rack, in two
  // clearly separate trays: MEYVELER (2 cols x 2 rows, next to the dough
  // bowl) and SÜSLEMELER (4 cols x 2 rows). Pans fill column by column and
  // sit at a fixed slot per catalog position inside their own group, so
  // unlocking never moves anything.
  static const double binW = 130;
  static const double binH = 120;
  static const double binGap = 2;

  static const int fruitCols = 2;
  static const int fruitSlots = 4;
  static const int toppingCols = 4;
  static const int toppingSlots = 8;
  static const int binSlots = fruitSlots + toppingSlots;

  /// Tray frame: padding around the pans and the header plaque band on top.
  static const double groupPad = 8;
  static const double groupHeaderH = 32;
  static const double groupTop = 560;
  static const double groupGap = 20;
  static const double fruitGroupLeft = 220;

  static const double _fruitPansW = fruitCols * binW + (fruitCols - 1) * binGap;
  static const double _toppingPansW =
      toppingCols * binW + (toppingCols - 1) * binGap;
  static const double _pansH = 2 * binH + binGap;

  static const Rect fruitGroup = Rect.fromLTWH(
    fruitGroupLeft,
    groupTop,
    _fruitPansW + 2 * groupPad,
    groupHeaderH + _pansH + groupPad,
  );
  static const Rect toppingGroup = Rect.fromLTWH(
    fruitGroupLeft + _fruitPansW + 2 * groupPad + groupGap,
    groupTop,
    _toppingPansW + 2 * groupPad,
    groupHeaderH + _pansH + groupPad,
  );

  /// Header plaque ("MEYVELER" / "SÜSLEMELER") centered in a group's top band.
  static Rect groupHeader(Rect group) => Rect.fromLTWH(
    group.left + groupPad,
    group.top + 4,
    group.width - 2 * groupPad,
    groupHeaderH - 6,
  );

  static Rect _pan(Rect group, int i) => Rect.fromLTWH(
    group.left + groupPad + (i ~/ 2) * (binW + binGap),
    group.top + groupHeaderH + (i % 2) * (binH + binGap),
    binW,
    binH,
  );

  static Rect fruitRect(int i) {
    assert(i >= 0 && i < fruitSlots);
    return _pan(fruitGroup, i);
  }

  static Rect toppingRect(int i) {
    assert(i >= 0 && i < toppingSlots);
    return _pan(toppingGroup, i);
  }

  /// Pan rect of the item at catalog position [slot] of its [category]
  /// (fruit or topping).
  static Rect binRect(IngredientCategory category, int slot) =>
      category == IngredientCategory.fruit
      ? fruitRect(slot)
      : toppingRect(slot);

  // ---- Counter: center-right (the star of the scene) ----
  /// Sprite box of the waffle machine (front view, 512x512 art). The visible
  /// content only fills [machineArtContent] of it.
  static const double machineArtSize = 376;
  static const Rect machineArt = Rect.fromLTWH(1090, 374, 376, 376);

  /// Fraction of the machine art box that holds visible pixels
  /// (x 88..391, y 49..448 of 512).
  static const Rect machineArtContent = Rect.fromLTRB(
    88 / 512,
    49 / 512,
    391 / 512,
    448 / 512,
  );

  /// Visible machine = its tap rect (nothing else may overlap it).
  static final Rect machine = Rect.fromLTRB(
    machineArt.left + machineArt.width * machineArtContent.left,
    machineArt.top + machineArt.height * machineArtContent.top,
    machineArt.left + machineArt.width * machineArtContent.right,
    machineArt.top + machineArt.height * machineArtContent.bottom,
  );

  /// Cook-timer ring / "Hazır!" tag right of the machine (decor, not tappable).
  static final Rect machineBadge = Rect.fromCenter(
    center: Offset(machine.right + 46, machine.center.dy),
    width: 88,
    height: 72,
  );

  /// Cutting board sits in front of the machine with a clear gap.
  static const Rect board = Rect.fromLTWH(1098, 730, 278, 120);
  static const Rect boardDrink = Rect.fromLTWH(1382, 730, 88, 120);

  static const Rect serveButton = Rect.fromLTWH(1474, 416, 120, 120);
  static const Rect trashButton = Rect.fromLTWH(1474, 548, 120, 120);

  /// Decor: paper cups below the trash / serve column.
  static const Rect cupsDecor = Rect.fromLTWH(1482, 690, 112, 150);

  /// Visual rects of everything on the counter (never overlap each other).
  /// Sauce/bin rects reflect the maximum (all unlocked) layout.
  static Map<String, Rect> visualRects() => {
    'machine': machine,
    'machineBadge': machineBadge,
    'board': board,
    'boardDrink': boardDrink,
    'dough': dough,
    'serve': serveButton,
    'trash': trashButton,
    'cups': cupsDecor,
    for (var i = 0; i < sauceSlots; i++) 'sauce$i': sauceRect(i),
    'fruitGroup': fruitGroup,
    'toppingGroup': toppingGroup,
  };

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
    for (final c in [IngredientCategory.fruit, IngredientCategory.topping]) {
      final inGroup = IngredientCatalog.byCategory(c);
      for (var slot = 0; slot < inGroup.length; slot++) {
        final i = inGroup[slot];
        if (unlocked.contains(i.id)) rects[i.id] = binRect(c, slot);
      }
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
