import 'dart:math';

import 'package:flame_test/flame_test.dart';
import 'package:moba_waffle/app/progress_store.dart';
import 'package:moba_waffle/domain/models/player_progress.dart';
import 'package:moba_waffle/game/components/ingredient_bin.dart';
import 'package:moba_waffle/game/waffle_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWithGame<WaffleGame>(
    'new run after buying kivi has a kivi bin; earlier snapshot has none',
    () {
      return WaffleGame(
        unlockedIds: ProgressStore(initial: PlayerProgress(coins: 0))
            .unlockedIds,
        random: Random(1),
        loadSprites: false,
      );
    },
    (before) async {
      await before.ready();
      expect(
        before.world.children.query<IngredientBin>().map((b) => b.item.id),
        isNot(contains('kivi')),
      );

      final store = ProgressStore(initial: PlayerProgress(coins: 500));
      await store.purchase('kivi');
      final after = WaffleGame(
        unlockedIds: store.unlockedIds,
        random: Random(1),
        loadSprites: false,
      );
      await after.onLoad();
      expect(after.session.unlockedIds, contains('kivi'));
    },
  );
}
