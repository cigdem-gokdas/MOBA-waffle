import '../models/run_stats.dart';

/// Result of a player command. UI uses it to pick feedback.
enum CommandResult {
  accepted,
  servedCorrect,
  servedIncorrect,
  notInService,
  machineBusy,
  boardOccupied,
  noWaffleOnBoard,
  unknownIngredient,
  locked,
  wrongCategory,
  alreadyAdded,
  nothingToClear,
  noSuchCustomer,
  noCustomerSelected,
  orderNotOpen,
  alreadyFilled,
  notInPrep;

  bool get isAccepted =>
      this == accepted || this == servedCorrect || this == servedIncorrect;
}

sealed class GameEvent {
  const GameEvent();
}

class CustomerArrived extends GameEvent {
  const CustomerArrived(this.customerId);
  final int customerId;
}

/// Hook for M4 rewards: the order was completed correctly (once).
class CustomerServed extends GameEvent {
  const CustomerServed(
    this.customerId,
    this.orderId,
    this.remainingPatience, {
    this.slot = 0,
    this.reward = 0,
  });
  final int customerId;
  final int slot;
  final int orderId;

  /// Coins awarded for this order.
  final int reward;
  final double remainingPatience;
}

class CustomerLost extends GameEvent {
  const CustomerLost(this.customerId, {this.slot = 0});
  final int customerId;
  final int slot;
}

class IncorrectServe extends GameEvent {
  const IncorrectServe(this.customerId, {this.slot = 0});
  final int customerId;
  final int slot;
}

class SessionEnded extends GameEvent {
  const SessionEnded(this.stats);
  final RunStats stats;
}
