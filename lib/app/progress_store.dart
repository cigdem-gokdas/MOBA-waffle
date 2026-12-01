import 'package:flutter/foundation.dart';

import '../domain/models/player_progress.dart';
import '../domain/services/economy_service.dart';

/// Holds the current [PlayerProgress] (in memory; M4 adds persistence through
/// [onChanged]).
class ProgressStore extends ChangeNotifier {
  ProgressStore({PlayerProgress? initial, this.onChanged})
    : _progress = initial ?? PlayerProgress.initial();

  final EconomyService _economy = const EconomyService();
  PlayerProgress _progress;
  bool _purchasing = false;

  /// Called after every successful change (save hook for M4).
  Future<void> Function(PlayerProgress)? onChanged;

  PlayerProgress get progress => _progress;
  int get coins => _progress.coins;
  Set<String> get unlockedIds => _progress.unlockedIds;

  /// Buys [id]. Re-entrant calls while a purchase is in flight are rejected
  /// (reported as [PurchaseOutcome.alreadyOwned] when the item is owned by
  /// then, otherwise as insufficient/not-for-sale per the rules).
  Future<PurchaseOutcome> purchase(String id) async {
    if (_purchasing) {
      return _progress.owns(id)
          ? PurchaseOutcome.alreadyOwned
          : _economy.purchase(_progress, id).outcome;
    }
    _purchasing = true;
    try {
      final result = _economy.purchase(_progress, id);
      if (!result.isSuccess) return result.outcome;
      _progress = result.progress;
      notifyListeners();
      final hook = onChanged;
      if (hook != null) await hook(_progress);
      return result.outcome;
    } finally {
      _purchasing = false;
    }
  }
}
