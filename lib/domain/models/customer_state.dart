import '../../data/game_config.dart';
import 'order.dart';

enum CustomerStatus { waiting, served, lost, unfinished }

class Customer {
  Customer({
    required this.id,
    required this.characterIndex,
    required this.order,
    required this.orderPlacedAt,
    this.slot = 0,
  }) : assert(characterIndex >= 0 && characterIndex < 18);

  final int id;

  /// Fixed display slot (0..2, left to right) for the customer's whole stay.
  final int slot;

  /// 0..17, picks `customers/customer_NN.png` (NN = index + 1).
  final int characterIndex;
  final Order order;

  /// Session time at which the customer arrived (order-open window starts).
  final double orderPlacedAt;

  /// Session time at which the player opened the order (patience starts);
  /// null while the order is still closed.
  double? orderOpenedAt;
  CustomerStatus status = CustomerStatus.waiting;

  bool get isOpen => orderOpenedAt != null;

  /// Remaining time to open the order (0 once opened or expired).
  double remainingOpenWindow(double now) {
    if (isOpen) return 0;
    final r = GameConfig.orderOpenWindow - (now - orderPlacedAt);
    return r < 0 ? 0 : r;
  }

  /// Remaining patience; full until the order is opened.
  double remainingPatience(double now) {
    final opened = orderOpenedAt;
    if (opened == null) return GameConfig.patienceDuration;
    final r = GameConfig.patienceDuration - (now - opened);
    return r < 0 ? 0 : r;
  }
}
