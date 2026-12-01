import '../../data/ingredient_catalog.dart';

/// Immutable player progress: coin balance and permanently unlocked item ids.
class PlayerProgress {
  /// Default-unlocked catalog ids are always included; coins are clamped >= 0.
  PlayerProgress({int coins = 0, Iterable<String> unlockedIds = const []})
    : coins = coins < 0 ? 0 : coins,
      unlockedIds = Set.unmodifiable({
        ...IngredientCatalog.defaultUnlockedIds,
        ...unlockedIds,
      });

  /// Fresh player: 0 coins + default items.
  factory PlayerProgress.initial() => PlayerProgress();

  /// Debug helper: everything unlocked.
  factory PlayerProgress.all({int coins = 0}) => PlayerProgress(
    coins: coins,
    unlockedIds: [for (final i in IngredientCatalog.all) i.id],
  );

  final int coins;
  final Set<String> unlockedIds;

  bool owns(String id) => unlockedIds.contains(id);

  PlayerProgress copyWith({int? coins, Set<String>? unlockedIds}) =>
      PlayerProgress(
        coins: coins ?? this.coins,
        unlockedIds: unlockedIds ?? this.unlockedIds,
      );
}
