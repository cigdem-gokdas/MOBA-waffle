enum IngredientCategory { fruit, topping, sauce, drink }

/// Static catalog entry. Display names live in `Tr.ingredientNames`
/// (resolved at the UI layer; the domain stays free of l10n imports).
class Ingredient {
  const Ingredient({
    required this.id,
    required this.category,
    required this.assetPath,
    required this.defaultUnlocked,
    required this.price,
    this.orderable = true,
  });

  final String id;
  final IngredientCategory category;
  final String assetPath;
  final bool defaultUnlocked;

  /// Market price; 0 for default items.
  final int price;

  /// Whether the item may appear in generated orders.
  final bool orderable;

  bool get isDrink => category == IngredientCategory.drink;
}
