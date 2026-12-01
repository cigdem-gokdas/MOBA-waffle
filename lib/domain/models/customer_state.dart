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

  /// Session time at which the order was placed (patience starts here).
  final double orderPlacedAt;
  CustomerStatus status = CustomerStatus.waiting;

  double remainingPatience(double now) {
    final r = GameConfig.patienceDuration - (now - orderPlacedAt);
    return r < 0 ? 0 : r;
  }
}
