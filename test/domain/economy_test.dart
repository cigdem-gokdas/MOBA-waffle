import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/player_progress.dart';
import 'package:moba_waffle/domain/services/economy_service.dart';

void main() {
  const svc = EconomyService();

  test('default progress: 0 coins + default items', () {
    final p = PlayerProgress.initial();
    expect(p.coins, 0);
    expect(p.unlockedIds, IngredientCatalog.defaultUnlockedIds);
  });

  test('default ids are always included; negative coins clamp to 0', () {
    final p = PlayerProgress(coins: -5, unlockedIds: {'kivi'});
    expect(p.coins, 0);
    expect(p.unlockedIds, containsAll(IngredientCatalog.defaultUnlockedIds));
    expect(p.unlockedIds, contains('kivi'));
  });

  test('success deducts exactly the price once and unlocks', () {
    final r = svc.purchase(PlayerProgress(coins: 1000), 'kivi');
    expect(r.outcome, PurchaseOutcome.success);
    expect(r.progress.coins, 1000 - GameConfig.prices['kivi']!);
    expect(r.progress.owns('kivi'), isTrue);
    // second purchase of the same item: no further deduction
    final again = svc.purchase(r.progress, 'kivi');
    expect(again.outcome, PurchaseOutcome.alreadyOwned);
    expect(again.progress.coins, r.progress.coins);
  });

  test('exact balance succeeds and leaves 0, never negative', () {
    final price = GameConfig.prices['oreo']!;
    final r = svc.purchase(PlayerProgress(coins: price), 'oreo');
    expect(r.outcome, PurchaseOutcome.success);
    expect(r.progress.coins, 0);
  });

  test('insufficient funds leaves progress untouched', () {
    final p = PlayerProgress(coins: GameConfig.prices['kivi']! - 1);
    final r = svc.purchase(p, 'kivi');
    expect(r.outcome, PurchaseOutcome.insufficientFunds);
    expect(identical(r.progress, p), isTrue);
    expect(r.progress.owns('kivi'), isFalse);
  });

  test('default and unknown ids are not for sale', () {
    final p = PlayerProgress(coins: 9999);
    expect(svc.purchase(p, 'muz').outcome, PurchaseOutcome.notForSale);
    expect(svc.purchase(p, 'nope').outcome, PurchaseOutcome.notForSale);
    expect(svc.purchase(p, 'muz').progress.coins, 9999);
  });

  test('buying everything never goes negative and total = sum of prices', () {
    var p = PlayerProgress(coins: 100000);
    var spent = 0;
    for (final i in IngredientCatalog.all.where((i) => !i.defaultUnlocked)) {
      final r = svc.purchase(p, i.id);
      expect(r.outcome, PurchaseOutcome.success);
      expect(r.progress.coins, greaterThanOrEqualTo(0));
      spent += i.price;
      p = r.progress;
    }
    expect(p.coins, 100000 - spent);
    expect(p.unlockedIds.length, 26);
  });
}
