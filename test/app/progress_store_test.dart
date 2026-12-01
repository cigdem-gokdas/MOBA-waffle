import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/app/progress_store.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/domain/models/player_progress.dart';
import 'package:moba_waffle/domain/services/economy_service.dart';
import 'package:moba_waffle/domain/session/game_session.dart';
import 'package:moba_waffle/domain/session/order_generator.dart';

void main() {
  test('rapid double purchase deducts once and saves once', () async {
    final saved = <PlayerProgress>[];
    final gate = Completer<void>();
    final store = ProgressStore(
      initial: PlayerProgress(coins: 1000),
      onChanged: (p) async {
        saved.add(p);
        await gate.future; // slow save keeps the purchase "in flight"
      },
    );
    final a = store.purchase('kivi');
    final b = store.purchase('kivi');
    gate.complete();
    final results = await Future.wait([a, b]);
    expect(results.first, PurchaseOutcome.success);
    expect(results.last, isNot(PurchaseOutcome.success));
    expect(store.coins, 1000 - GameConfig.prices['kivi']!);
    expect(saved.length, 1);
  });

  test('two different quick purchases: guarded, no double spend', () async {
    final store = ProgressStore(initial: PlayerProgress(coins: 1000));
    final r = await Future.wait([
      store.purchase('kivi'),
      store.purchase('kivi'),
      store.purchase('kivi'),
    ]);
    expect(r.where((o) => o == PurchaseOutcome.success).length, 1);
    expect(store.coins, 1000 - GameConfig.prices['kivi']!);
  });

  test(
    'notifies listeners only on success; failures leave state alone',
    () async {
      final store = ProgressStore(initial: PlayerProgress(coins: 10));
      var n = 0;
      store.addListener(() => n++);
      expect(await store.purchase('kivi'), PurchaseOutcome.insufficientFunds);
      expect(await store.purchase('muz'), PurchaseOutcome.notForSale);
      expect(n, 0);
      expect(store.coins, 10);
    },
  );

  test('purchased kivi appears in orders and gets a session unlock', () async {
    final store = ProgressStore(initial: PlayerProgress(coins: 1000));
    bool kiviSeen(Set<String> unlocked) {
      for (var seed = 0; seed < 300; seed++) {
        final o = OrderGenerator(Random(seed))
            .generate(id: 1, unlockedIds: unlocked, minExtras: 2, maxExtras: 4);
        if (o.extras.contains('kivi')) return true;
      }
      return false;
    }

    expect(store.unlockedIds, isNot(contains('kivi')));
    expect(kiviSeen(store.unlockedIds), isFalse);
    expect(
      GameSession(
        unlockedIds: store.unlockedIds,
        random: Random(1),
      ).unlockedIds,
      isNot(contains('kivi')),
    );

    await store.purchase('kivi');
    expect(kiviSeen(store.unlockedIds), isTrue);
    expect(
      GameSession(
        unlockedIds: store.unlockedIds,
        random: Random(1),
      ).unlockedIds,
      contains('kivi'),
    );
  });
}
