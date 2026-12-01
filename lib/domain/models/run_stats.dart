/// Per-run statistics (design §6.1). Coin fields freeze when the run ends.
class RunStats {
  int generated = 0;
  int correct = 0;
  int incorrect = 0;
  int lost = 0;
  int unfinished = 0;

  /// Sum of per-order rewards.
  int _orderCoins = 0;

  /// End-of-run bonus (0 until the session ends).
  int _runBonus = 0;
  bool _frozen = false;

  int get orderCoins => _orderCoins;
  int get runBonus => _runBonus;
  bool get isFrozen => _frozen;

  /// Order rewards plus run bonus; grows only until the run ends.
  int get totalCoins => _orderCoins + _runBonus;
  int get coinsEarned => totalCoins;

  /// Orders resolved (served correctly).
  int get completed => correct;

  /// Remaining patience (seconds) at each correct serve.
  final List<double> patienceAtServe = [];

  double get averagePatienceAtServe => patienceAtServe.isEmpty
      ? 0
      : patienceAtServe.reduce((a, b) => a + b) / patienceAtServe.length;

  /// Alias used by results screens.
  double get averageRemainingPatience => averagePatienceAtServe;

  /// Adds an order reward. Ignored (returns false) after [freeze] or if <= 0.
  bool addOrderCoins(int amount) {
    if (_frozen || amount <= 0) return false;
    _orderCoins += amount;
    return true;
  }

  /// Applies the run bonus once and locks all coin values.
  void freeze(int bonus) {
    if (_frozen) return;
    _runBonus = bonus < 0 ? 0 : bonus;
    _frozen = true;
  }
}
