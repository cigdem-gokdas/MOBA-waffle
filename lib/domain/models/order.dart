/// A customer's order. [extras] holds fruit/topping/sauce ids.
class Order {
  Order({
    required this.id,
    this.baseId = 'klasik',
    required Set<String> extras,
    this.drinkId,
  }) : extras = Set.unmodifiable(extras);

  /// Monotonically increasing per session.
  final int id;
  final String baseId;
  final Set<String> extras;
  final String? drinkId;

  bool _rewarded = false;
  bool get rewarded => _rewarded;

  /// Marks the order as rewarded. Returns false if it already was
  /// (a reward may be granted at most once).
  bool markRewarded() {
    if (_rewarded) return false;
    _rewarded = true;
    return true;
  }

  /// Number of items (extras + drink).
  int get itemCount => extras.length + (drinkId == null ? 0 : 1);

  /// Value equality on contents (ignores [id] and [rewarded]).
  bool sameContents(Order other) =>
      baseId == other.baseId &&
      drinkId == other.drinkId &&
      extras.length == other.extras.length &&
      extras.containsAll(other.extras);

  @override
  String toString() => 'Order#$id($baseId, $extras, drink: $drinkId)';
}
