import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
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
