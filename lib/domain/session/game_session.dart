import 'dart:math';

import '../../data/game_config.dart';
import '../../data/ingredient_catalog.dart';
import '../models/customer_state.dart';
import '../models/ingredient.dart';
import '../models/run_stats.dart';
import 'customer_spawner.dart';
import 'difficulty_controller.dart';
import 'order_generator.dart';
import 'order_validator.dart';
import 'reward_calculator.dart';
import 'session_events.dart';
import 'spawn_policy.dart';

export 'session_events.dart';

enum SessionPhase { prep, service, ended }

enum MachineStatus { empty, cooking, cooked }

class Board {
  bool hasWaffle = false;
  final Set<String> extras = <String>{};

  void clear() {
    hasWaffle = false;
    extras.clear();
  }
}

/// Single authority of a run. Driven only by [tick]; no timers, no clock.
class GameSession {
  GameSession({
    required Set<String> unlockedIds,
    required Random random,
    SpawnPolicy? spawnPolicy,
    DifficultyController? difficulty,
    this.onOrderCompleted,
  }) : unlockedIds = Set.unmodifiable(unlockedIds),
       _rng = random,
       difficulty = difficulty ?? DifficultyController(),
       _generator = OrderGenerator(random) {
    this.spawnPolicy =
        spawnPolicy ??
        CustomerSpawner(random: random, difficulty: this.difficulty);
  }

  /// Tolerance for accumulated floating point error in time comparisons.
  static const double _eps = 1e-6;

  /// Number of available customer looks (customer_01..18).
  static const int characterCount = 18;

  final Set<String> unlockedIds;
  final Random _rng;
  late final SpawnPolicy spawnPolicy;
  final DifficultyController difficulty;
  final OrderGenerator _generator;

  /// Called once per correctly completed order (reward hook for M4).
  final void Function(Customer customer, double remainingPatience)?
  onOrderCompleted;

  double elapsed = 0;
  bool _ended = false;

  /// While true, [tick] does nothing and commands are ignored. Set by the
  /// pause menu / app lifecycle; the run's clock never advances while paused.
  bool paused = false;

  MachineStatus machineStatus = MachineStatus.empty;
  double? cookStartedAt;
  final Board board = Board();
  String? selectedDrink;

  final List<Customer> customers = []; // present customers, arrival order
  int? selectedCustomerId;
  final RunStats stats = RunStats();

  final List<GameEvent> _events = [];
  int _nextOrderId = 1;
  int _nextCustomerId = 1;
  int _spawned = 0;
  double? _lastSlotFreedAt;

  // ---- Derived state ----

  bool _reached(double t) => elapsed >= t - _eps;

  SessionPhase get phase => _ended || _reached(GameConfig.sessionDuration)
      ? SessionPhase.ended
      : _reached(GameConfig.prepDuration)
      ? SessionPhase.service
      : SessionPhase.prep;

  double get remainingTime =>
      max(0, GameConfig.sessionDuration - elapsed).toDouble();
  double get prepRemaining =>
      max(0, GameConfig.prepDuration - elapsed).toDouble();

  double get cookProgress => switch (machineStatus) {
    MachineStatus.empty => 0,
    MachineStatus.cooked => 1,
    MachineStatus.cooking =>
      ((elapsed - cookStartedAt!) / GameConfig.cookDuration)
          .clamp(0.0, 1.0)
          .toDouble(),
  };

  List<Customer> get waitingCustomers => customers
      .where((c) => c.status == CustomerStatus.waiting)
      .toList(growable: false);

  Customer? get selectedCustomer {
    for (final c in customers) {
      if (c.id == selectedCustomerId && c.status == CustomerStatus.waiting) {
        return c;
      }
    }
    return null;
  }

  List<GameEvent> drainEvents() {
    final out = List<GameEvent>.of(_events);
    _events.clear();
    return out;
  }

  // ---- Time ----

  void tick(double dt) {
    if (_ended || paused) return;
    elapsed += dt.clamp(0.0, GameConfig.maxFrameDt).toDouble();
    final reachedEnd = _reached(GameConfig.sessionDuration);
    if (reachedEnd) elapsed = GameConfig.sessionDuration;

    if (machineStatus == MachineStatus.cooking &&
        elapsed - cookStartedAt! >= GameConfig.cookDuration - _eps) {
      machineStatus = MachineStatus.cooked;
    }

    for (final c in List<Customer>.of(customers)) {
      if (c.status == CustomerStatus.waiting &&
          elapsed - c.orderPlacedAt >= GameConfig.patienceDuration - _eps) {
        c.status = CustomerStatus.lost;
        stats.lost++;
        difficulty.recordLost();
        _removeCustomer(c);
        _events.add(CustomerLost(c.id, slot: c.slot));
      }
    }

    if (reachedEnd) {
      _endSession();
      return;
    }
    if (_reached(GameConfig.prepDuration) &&
        spawnPolicy.shouldSpawn(
          SpawnContext(
            elapsed: elapsed,
            waitingCount: waitingCustomers.length,
            spawnedCount: _spawned,
            lastSlotFreedAt: _lastSlotFreedAt,
          ),
        )) {
      _spawnCustomer();
    }
    _ensureSelection();
  }

  void _endSession() {
    _ended = true;
    for (final c in customers) {
      if (c.status == CustomerStatus.waiting) {
        c.status = CustomerStatus.unfinished;
        stats.unfinished++;
      }
    }
    selectedCustomerId = null;
    stats.freeze(
      RewardCalculator.runBonus(correct: stats.correct, lost: stats.lost),
    );
    _events.add(SessionEnded(stats));
  }

  void _spawnCustomer() {
    final complexity = difficulty.complexityRange();
    final order = _generator.generate(
      id: _nextOrderId++,
      unlockedIds: unlockedIds,
      minExtras: complexity.min,
      maxExtras: complexity.max,
    );
    // Character: avoid the looks currently on screen.
    final onScreen = customers.map((c) => c.characterIndex).toSet();
    final looks = [
      for (var i = 0; i < characterCount; i++)
        if (!onScreen.contains(i)) i,
    ];
    // Lowest free display slot; occupants keep theirs until they leave.
    final usedSlots = customers.map((c) => c.slot).toSet();
    var slot = 0;
    while (usedSlots.contains(slot)) {
      slot++;
    }
    final c = Customer(
      id: _nextCustomerId++,
      characterIndex: looks[_rng.nextInt(looks.length)],
      order: order,
      orderPlacedAt: elapsed,
      slot: slot,
    );
    customers.add(c);
    _spawned++;
    stats.generated++;
    _events.add(CustomerArrived(c.id));
  }

  void _removeCustomer(Customer c) {
    customers.remove(c);
    _lastSlotFreedAt = elapsed;
    _ensureSelection();
  }

  void _ensureSelection() {
    if (selectedCustomer != null) return;
    final waiting = waitingCustomers;
    selectedCustomerId = waiting.isEmpty ? null : waiting.first.id;
  }

  // ---- Commands ----

  bool get _inService => !paused && phase == SessionPhase.service;

  CommandResult tapMachine() {
    if (!_inService) return CommandResult.notInService;
    switch (machineStatus) {
      case MachineStatus.cooking:
        return CommandResult.machineBusy;
      case MachineStatus.empty:
        if (board.hasWaffle) return CommandResult.boardOccupied;
        machineStatus = MachineStatus.cooking;
        cookStartedAt = elapsed;
        return CommandResult.accepted;
      case MachineStatus.cooked:
        if (board.hasWaffle) return CommandResult.boardOccupied;
        board.hasWaffle = true;
        machineStatus = MachineStatus.empty;
        cookStartedAt = null;
        return CommandResult.accepted;
    }
  }

  CommandResult tapIngredient(String id) {
    if (!_inService) return CommandResult.notInService;
    final item = IngredientCatalog.byId(id);
    if (item == null) return CommandResult.unknownIngredient;
    if (item.category == IngredientCategory.drink) {
      return CommandResult.wrongCategory;
    }
    if (!unlockedIds.contains(id)) return CommandResult.locked;
    if (!board.hasWaffle) return CommandResult.noWaffleOnBoard;
    if (!board.extras.add(id)) return CommandResult.alreadyAdded;
    return CommandResult.accepted;
  }

  /// Selects (or replaces) the single drink.
  CommandResult tapDrink(String id) {
    if (!_inService) return CommandResult.notInService;
    final item = IngredientCatalog.byId(id);
    if (item == null) return CommandResult.unknownIngredient;
    if (!item.isDrink) return CommandResult.wrongCategory;
    if (!unlockedIds.contains(id)) return CommandResult.locked;
    selectedDrink = id;
    return CommandResult.accepted;
  }

  /// Clears board and drink. Not an incorrect submission; machine untouched.
  CommandResult trash() {
    if (!_inService) return CommandResult.notInService;
    if (!board.hasWaffle && selectedDrink == null) {
      return CommandResult.nothingToClear;
    }
    board.clear();
    selectedDrink = null;
    return CommandResult.accepted;
  }

  CommandResult selectCustomer(int id) {
    if (!_inService) return CommandResult.notInService;
    final match = customers.where(
      (c) => c.id == id && c.status == CustomerStatus.waiting,
    );
    if (match.isEmpty) return CommandResult.noSuchCustomer;
    selectedCustomerId = id;
    return CommandResult.accepted;
  }

  CommandResult serve() {
    if (!_inService) return CommandResult.notInService;
    if (!board.hasWaffle) return CommandResult.noWaffleOnBoard;
    final customer = selectedCustomer;
    if (customer == null) return CommandResult.noCustomerSelected;

    final result = OrderValidator.validate(
      order: customer.order,
      boardExtras: board.extras,
      drinkId: selectedDrink,
    );
    board.clear();
    selectedDrink = null;

    if (!result.isCorrect) {
      stats.incorrect++;
      difficulty.recordIncorrect();
      _events.add(IncorrectServe(customer.id, slot: customer.slot));
      return CommandResult.servedIncorrect;
    }
    if (!customer.order.markRewarded()) return CommandResult.noSuchCustomer;
    final remaining = customer.remainingPatience(elapsed);
    customer.status = CustomerStatus.served;
    stats.correct++;
    stats.patienceAtServe.add(remaining);
    final reward = RewardCalculator.orderReward(
      itemCount: customer.order.itemCount,
      remainingPatience: remaining,
    );
    stats.addOrderCoins(reward);
    difficulty.recordCorrect(remaining);
    _removeCustomer(customer);
    _events.add(
      CustomerServed(
        customer.id,
        customer.order.id,
        remaining,
        slot: customer.slot,
        reward: reward,
      ),
    );
    onOrderCompleted?.call(customer, remaining);
    return CommandResult.servedCorrect;
  }
}
