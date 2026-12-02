import 'dart:math';

import '../../data/game_config.dart';
import '../../data/ingredient_catalog.dart';
import '../models/ingredient.dart';
import '../models/order.dart';

class OrderGenerator {
  OrderGenerator(this._rng);
  final Random _rng;

  /// Builds an order from unlocked, orderable items only.
  ///
  /// Rules:
  /// - at least 1 fruit, 1 sauce and 1 topping (a category with no unlocked
  ///   item is skipped instead of failing);
  /// - the extras count is drawn from [minExtras]..[maxExtras] (never below
  ///   the mandatory picks); extra items beyond the mandatory ones come from
  ///   any of the three categories;
  /// - no duplicates, at most [GameConfig.maxFruitsPerOrder] fruits,
  ///   [GameConfig.maxToppingsPerOrder] toppings and
  ///   [GameConfig.maxSaucesPerOrder] sauces;
  /// - exactly one drink with probability [GameConfig.drinkChance].
  Order generate({
    required int id,
    required Set<String> unlockedIds,
    required int minExtras,
    required int maxExtras,
  }) {
    final items = IngredientCatalog.unlocked(unlockedIds)
        .where((i) => i.orderable)
        .toList();
    List<Ingredient> of(IngredientCategory c) =>
        items.where((i) => i.category == c).toList()..shuffle(_rng);
    final groups = <(List<Ingredient>, int)>[
      (of(IngredientCategory.fruit), GameConfig.maxFruitsPerOrder),
      (of(IngredientCategory.topping), GameConfig.maxToppingsPerOrder),
      (of(IngredientCategory.sauce), GameConfig.maxSaucesPerOrder),
    ];
    final drinks = items.where((i) => i.isDrink).toList();

    final mandatory = groups.where((g) => g.$1.isNotEmpty).length;
    final capacity = groups.fold<int>(0, (n, g) => n + min(g.$1.length, g.$2));
    if (capacity == 0) {
      throw StateError('No unlocked orderable extras to build an order from.');
    }
    final lo = max(1, minExtras);
    final hi = max(lo, maxExtras);
    final want = max(mandatory, min(lo + _rng.nextInt(hi - lo + 1), capacity));

    // one of each category first, then fill from what is left (caps apply)
    final picked = <String>{};
    final rest = <(Ingredient, int)>[]; // (item, group index)
    final taken = List<int>.filled(groups.length, 0);
    for (var g = 0; g < groups.length; g++) {
      final list = groups[g].$1;
      if (list.isEmpty) continue;
      picked.add(list.first.id);
      taken[g] = 1;
      for (final i in list.skip(1)) {
        rest.add((i, g));
      }
    }
    rest.shuffle(_rng);
    for (final (item, g) in rest) {
      if (picked.length >= want) break;
      if (taken[g] >= groups[g].$2) continue;
      taken[g]++;
      picked.add(item.id);
    }

    String? drink;
    if (drinks.isNotEmpty && _rng.nextDouble() < GameConfig.drinkChance) {
      drink = drinks[_rng.nextInt(drinks.length)].id;
    }
    return Order(id: id, extras: picked, drinkId: drink);
  }
}
