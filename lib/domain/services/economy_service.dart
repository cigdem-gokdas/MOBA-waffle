import '../../data/ingredient_catalog.dart';
import '../models/player_progress.dart';

enum PurchaseOutcome { success, alreadyOwned, notForSale, insufficientFunds }

class PurchaseResult {
  const PurchaseResult(this.outcome, this.progress);
  final PurchaseOutcome outcome;

  /// New progress on success; the unchanged input otherwise.
  final PlayerProgress progress;

  bool get isSuccess => outcome == PurchaseOutcome.success;
}

/// Pure purchase rules (no I/O, no state).
class EconomyService {
  const EconomyService();

  PurchaseResult purchase(PlayerProgress progress, String id) {
    final item = IngredientCatalog.byId(id);
    if (item == null || item.defaultUnlocked) {
      return PurchaseResult(PurchaseOutcome.notForSale, progress);
    }
    if (progress.owns(id)) {
      return PurchaseResult(PurchaseOutcome.alreadyOwned, progress);
    }
    if (progress.coins < item.price) {
      return PurchaseResult(PurchaseOutcome.insufficientFunds, progress);
    }
    return PurchaseResult(
      PurchaseOutcome.success,
      PlayerProgress(
        coins: progress.coins - item.price,
        unlockedIds: {...progress.unlockedIds, id},
      ),
    );
  }
}
