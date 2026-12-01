import 'dart:math';

import '../../data/game_config.dart';
import '../../data/ingredient_catalog.dart';
import '../models/ingredient.dart';
import '../models/order.dart';

class OrderGenerator {
  OrderGenerator(this._rng);
  final Random _rng;

  /// Builds an order from unlocked, orderable items only.
  /// Extras count is drawn from [minExtras]..[maxExtras], clamped to what is
  /// available (sauces capped at [GameConfig.maxSaucesPerOrder]), at least 1.
  Order generate({
    required int id,
    required Set<String> unlockedIds,
    required int minExtras,
    required int maxExtras,
  }) {
    final items = IngredientCatalog.unlocked(unlockedIds)
        .where((i) => i.orderable)
        .toList();
    final sauces = items
        .where((i) => i.category == IngredientCategory.sauce)
        .toList();
    final plain = items
        .where(
          (i) =>
              i.category == IngredientCategory.fruit ||
              i.category == IngredientCategory.topping,
        )
        .toList();
    final drinks = items.where((i) => i.isDrink).toList();

    final available =
        plain.length + min(sauces.length, GameConfig.maxSaucesPerOrder);
    if (available == 0) {
      throw StateError('No unlocked orderable extras to build an order from.');
    }
    final lo = max(1, minExtras);
    final hi = max(lo, maxExtras);
    final want = min(lo + _rng.nextInt(hi - lo + 1), available);

    final pool = [...plain, ...sauces]..shuffle(_rng);
    final picked = <String>{};
    var sauceCount = 0;
    for (final i in pool) {
      if (picked.length >= want) break;
      if (i.category == IngredientCategory.sauce) {
        if (sauceCount >= GameConfig.maxSaucesPerOrder) continue;
        sauceCount++;
      }
      picked.add(i.id);
    }

    String? drink;
    if (drinks.isNotEmpty && _rng.nextDouble() < GameConfig.drinkChance) {
      drink = drinks[_rng.nextInt(drinks.length)].id;
    }
    return Order(id: id, extras: picked, drinkId: drink);
  }
}
