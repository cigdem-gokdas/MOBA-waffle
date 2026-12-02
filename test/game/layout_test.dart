import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/ingredient.dart';
import 'package:moba_waffle/game/layout.dart';

const _frame = Rect.fromLTWH(0, 0, Layout.width, Layout.height);

void _check(Set<String> unlocked) {
  final rects = Layout.tapRects(unlocked);
  final all = IngredientCatalog.unlocked(unlocked).length;
  // every unlocked item has a rect, plus machine/dough/trash/serve/pause/3 tickets
  expect(rects.length, all + 8);
  final e = rects.entries.toList();
  final blocked = <String, Rect>{
    'timer': Layout.timerHud,
    'coinHud': Layout.coinHud,
    for (var i = 0; i < Layout.slotCount; i++)
      'ticketArea$i': Layout.ticketRect(i),
    'board': Layout.board,
    'boardDrink': Layout.boardDrink,
    'cups': Layout.cupsDecor,
  };
  for (var i = 0; i < e.length; i++) {
    final r = e[i].value;
    expect(
      r.shortestSide,
      greaterThanOrEqualTo(GameConfig.minTapTarget),
      reason: e[i].key,
    );
    expect(
      _frame.contains(r.topLeft) && _frame.contains(r.bottomRight),
      isTrue,
      reason: '${e[i].key} outside frame',
    );
    for (var j = i + 1; j < e.length; j++) {
      expect(
        r.overlaps(e[j].value),
        isFalse,
        reason: '${e[i].key} overlaps ${e[j].key}',
      );
    }
    for (final b in blocked.entries) {
      if (e[i].key.startsWith('ticket')) continue;
      expect(
        r.overlaps(b.value),
        isFalse,
        reason: '${e[i].key} overlaps ${b.key}',
      );
    }
  }
  // every fruit slot inside the fruit tray, every topping inside its tray,
  // trays apart and clear of everything else
  for (final i in IngredientCatalog.unlocked(unlocked)) {
    final r = rects[i.id]!;
    if (i.category == IngredientCategory.fruit) {
      expect(Layout.fruitGroup.contains(r.topLeft), isTrue, reason: i.id);
      expect(Layout.fruitGroup.contains(r.bottomRight), isTrue, reason: i.id);
      expect(Layout.toppingGroup.overlaps(r), isFalse, reason: i.id);
    } else if (i.category == IngredientCategory.topping) {
      expect(Layout.toppingGroup.contains(r.topLeft), isTrue, reason: i.id);
      expect(Layout.toppingGroup.contains(r.bottomRight), isTrue, reason: i.id);
      expect(Layout.fruitGroup.overlaps(r), isFalse, reason: i.id);
    }
  }
  expect(Layout.fruitGroup.overlaps(Layout.toppingGroup), isFalse);
  for (final g in [Layout.fruitGroup, Layout.toppingGroup]) {
    for (final e in rects.entries) {
      final isBin = IngredientCatalog.byId(e.key)?.category;
      if (isBin == IngredientCategory.fruit ||
          isBin == IngredientCategory.topping) {
        continue;
      }
      expect(g.overlaps(e.value), isFalse, reason: '${e.key} vs tray');
    }
  }
  // fixed pieces never collide with the board / its drink slot
  expect(Layout.board.overlaps(Layout.boardDrink), isFalse);
  expect(Layout.timerHud.overlaps(Layout.coinHud), isFalse);
  expect(
    _frame.contains(Layout.coinHud.topLeft) &&
        _frame.contains(Layout.coinHud.bottomRight),
    isTrue,
  );
}

void main() {
  aspectTests();
  test('layout: defaults', () => _check(IngredientCatalog.defaultUnlockedIds));

  test('layout: all 26 items', () {
    final all = {for (final i in IngredientCatalog.all) i.id};
    expect(all.length, 26);
    _check(all);
  });

  test('layout: 50 random subsets', () {
    final rng = Random(42);
    final ids = [for (final i in IngredientCatalog.all) i.id];
    for (var n = 0; n < 50; n++) {
      final subset = {
        ...IngredientCatalog.defaultUnlockedIds,
        for (final id in ids)
          if (rng.nextBool()) id,
      };
      _check(subset);
    }
  });

  test('slots are stable: unlocking never moves existing items back', () {
    final base = IngredientCatalog.defaultUnlockedIds;
    final before = Layout.tapRects(base);
    final after = Layout.tapRects({...base, 'kivi', 'gazoz', 'karamel_sos'});
    // kivi is appended after the existing fruits -> bins after it may shift
    // by catalog order, but default items before it keep their slot.
    expect(after['muz'], before['muz']);
    // fixed slot per catalog position inside the group
    expect(after['kivi'], Layout.fruitRect(2));
    expect(
      Layout.tapRects(IngredientCatalog.defaultUnlockedIds)['damla_cikolata'],
      Layout.toppingRect(0),
    );
    expect(after['cilek'], before['cilek']);
    expect(after['cikolata_sos'], before['cikolata_sos']);
    expect(after['limonata'], before['limonata']);
    expect(after['cay'], before['cay']);
  });

  test('kahve station only exists when kahve is unlocked', () {
    expect(
      Layout.tapRects(IngredientCatalog.defaultUnlockedIds)['kahve'],
      isNull,
    );
    expect(
      Layout.tapRects({
        ...IngredientCatalog.defaultUnlockedIds,
        'kahve',
      })['kahve'],
      Layout.kahveStation,
    );
  });
}

/// Visible world rect for a screen of [aspect] (width / height), mirroring
/// `WaffleGame.onGameResize` (fixed height 900, core 1600 centered).
Rect _visible(double aspect) {
  final zoomH = 1.0; // height-fitted
  final visW = max(Layout.width, Layout.height * aspect / zoomH);
  final visH = visW / aspect;
  return Rect.fromLTWH(
    (Layout.width - visW) / 2,
    (Layout.height - visH) / 2,
    visW,
    visH,
  );
}

void _aspectChecks(String name, Set<String> unlocked) {
  for (final aspect in [16 / 9, 19.5 / 9]) {
    test(
      '$name @ ${aspect.toStringAsFixed(2)}: core fits visible, no overlaps',
      () {
        final vis = _visible(aspect);
        // no pillar bars: visible area is at least the core and centered
        expect(vis.left, lessThanOrEqualTo(0));
        expect(vis.right, greaterThanOrEqualTo(Layout.width));
        expect(vis.center.dx, closeTo(Layout.width / 2, 1e-6));
        final rects = Layout.tapRects(unlocked); // asserts no overlap / size
        for (final e in rects.entries) {
          expect(vis.contains(e.value.topLeft), isTrue, reason: e.key);
          expect(vis.contains(e.value.bottomRight), isTrue, reason: e.key);
          expect(
            e.value.shortestSide,
            greaterThanOrEqualTo(120),
            reason: e.key,
          );
        }
        for (final r in [Layout.coinHud, Layout.timerHud, Layout.prepBanner]) {
          expect(
            vis.contains(r.topLeft) && vis.contains(r.bottomRight),
            isTrue,
          );
        }
        // the VISIBLE machine (its tap rect) collides with nothing else
        for (final e in rects.entries) {
          if (e.key == 'machine') continue;
          expect(Layout.machine.overlaps(e.value), isFalse, reason: e.key);
        }
        // the machine is the largest object on the counter (visual area)
        for (final e in rects.entries) {
          if (e.key == 'machine' || e.key.startsWith('ticket')) continue;
          expect(
            Layout.machine.width * Layout.machine.height,
            greaterThan(e.value.width * e.value.height * 0.9),
            reason: e.key,
          );
        }
      },
    );
  }
}

void aspectTests() {
  final all = {for (final i in IngredientCatalog.all) i.id};
  _aspectChecks('default', IngredientCatalog.defaultUnlockedIds);
  _aspectChecks('all unlocked', all);
  test('all-unlocked catalog: 12 bins, 7 sauces, 7 drinks all placed', () {
    final rects = Layout.tapRects(all);
    final items = IngredientCatalog.all;
    expect(
      items
          .where(
            (i) =>
                i.category == IngredientCategory.fruit ||
                i.category == IngredientCategory.topping,
          )
          .length,
      Layout.binSlots,
    );
    expect(
      items.where((i) => i.category == IngredientCategory.sauce).length,
      Layout.sauceSlots,
    );
    expect(items.where((i) => i.isDrink).length, 7);
    expect(rects.length, items.length + 8);
  });
}
