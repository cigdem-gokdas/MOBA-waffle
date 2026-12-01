import 'dart:math';

import '../../data/game_config.dart';
import 'difficulty_controller.dart';
import 'spawn_policy.dart';

/// Real arrival scheduler.
///
/// - The first [GameConfig.initialCustomers] customers arrive together,
///   exactly at [GameConfig.firstCustomerAt] (the caller keeps asking until
///   [shouldSpawn] returns false).
/// - After every spawn the next one is scheduled at `now + U(min, max)` where
///   the range comes from the [DifficultyController].
/// - If the waiting cap is reached when the scheduled time arrives, it waits;
///   once a slot frees it spawns no earlier than
///   `freeTime + minDelayAfterSlotFrees` (and never before the schedule).
/// - Never spawns at/after the end of the session.
///
/// Contract: when [shouldSpawn] returns true the caller spawns exactly one
/// customer (the spawner commits its schedule at that moment).
class CustomerSpawner implements SpawnPolicy {
  CustomerSpawner({required Random random, required this.difficulty})
    : _rng = random;

  static const double _eps = 1e-6;

  final Random _rng;
  final DifficultyController difficulty;

  double _nextAt = GameConfig.firstCustomerAt;
  bool _blockedByCapacity = false;
  int _initialLeft = GameConfig.initialCustomers;

  /// Session time at which the next customer is scheduled.
  double get nextScheduledAt => _nextAt;

  @override
  bool shouldSpawn(SpawnContext ctx) {
    if (ctx.elapsed >= GameConfig.sessionDuration - _eps) return false;
    if (ctx.elapsed < _nextAt - _eps) return false;
    if (ctx.waitingCount >= GameConfig.maxWaitingCustomers) {
      _blockedByCapacity = true;
      return false;
    }
    if (_blockedByCapacity) {
      final freed = ctx.lastSlotFreedAt;
      if (freed != null &&
          ctx.elapsed < freed + GameConfig.minDelayAfterSlotFrees - _eps) {
        return false;
      }
    }
    _blockedByCapacity = false;
    if (_initialLeft > 0) {
      _initialLeft--;
      if (_initialLeft > 0) return true; // rest of the opening group
    }
    final r = difficulty.spawnIntervalRange();
    _nextAt = ctx.elapsed + r.min + _rng.nextDouble() * (r.max - r.min);
    return true;
  }
}
