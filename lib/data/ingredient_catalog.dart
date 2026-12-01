import '../domain/models/ingredient.dart';
import 'game_config.dart';

/// Data-driven catalog of all 26 items.
abstract final class IngredientCatalog {
  static const _defaults = <String>{
    'muz',
    'cilek',
    'damla_cikolata',
    'pasta_susu',
    'cikolata_sos',
    'beyaz_cikolata_sos',
    'limonata',
    'cay',
    'su',
  };

  static Ingredient _make(String id, IngredientCategory c, String dir) =>
      Ingredient(
        id: id,
        category: c,
        assetPath: 'assets/images/$dir/$id.png',
        defaultUnlocked: _defaults.contains(id),
        price: GameConfig.prices[id] ?? 0,
      );

  static final List<Ingredient> all = List.unmodifiable([
    for (final id in ['muz', 'cilek', 'kivi', 'yaban_mersini'])
      _make(id, IngredientCategory.fruit, 'fruits'),
    for (final id in [
      'damla_cikolata',
      'pasta_susu',
      'hindistan_cevizi',
      'bonibon',
      'oreo',
      'cakil_tasi',
      'lotus',
      'antep_parca',
    ])
      _make(id, IngredientCategory.topping, 'toppings'),
    for (final id in [
      'cikolata_sos',
      'beyaz_cikolata_sos',
      'limon_sos',
      'visne_sos',
      'karamel_sos',
      'bitter_sos',
      'antep_sos',
    ])
      _make(id, IngredientCategory.sauce, 'sauces'),
    for (final id in [
      'limonata',
      'cay',
      'su',
      'gazoz',
      'cilekli_limonata',
      'kahve',
      'matcha',
    ])
      _make(id, IngredientCategory.drink, 'drinks'),
  ]);

  static final Map<String, Ingredient> _byId = {for (final i in all) i.id: i};

  /// Returns null for unknown ids.
  static Ingredient? byId(String id) => _byId[id];

  static List<Ingredient> byCategory(IngredientCategory c) =>
      all.where((i) => i.category == c).toList();

  /// Catalog items whose id is in [unlockedIds] (unknown ids are ignored).
  static List<Ingredient> unlocked(Set<String> unlockedIds) =>
      all.where((i) => unlockedIds.contains(i.id)).toList();

  static Set<String> get defaultUnlockedIds => {
    for (final i in all)
      if (i.defaultUnlocked) i.id,
  };
}
