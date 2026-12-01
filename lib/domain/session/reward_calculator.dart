import '../../data/game_config.dart';

/// Pure, deterministic reward formulas (all constants live in [GameConfig]).
abstract final class RewardCalculator {
  /// Reward for one correctly served order:
  /// `base + perItem * itemCount + round(speedMax * remaining / patience)`.
  /// [itemCount] = extras + drink. Never negative.
  static int orderReward({
    required int itemCount,
    required double remainingPatience,
  }) {
    final items = itemCount < 0 ? 0 : itemCount;
    final ratio = (remainingPatience / GameConfig.patienceDuration).clamp(
      0.0,
      1.0,
    );
    final speed = (GameConfig.rewardSpeedMax * ratio).round();
    final total =
        GameConfig.rewardBase + GameConfig.rewardPerItem * items + speed;
    return total < 0 ? 0 : total;
  }

  /// End-of-run bonus: `max(0, bonusPerCorrect * correct - penaltyPerLost * lost)`.
  static int runBonus({required int correct, required int lost}) {
    final v =
        GameConfig.runBonusPerCorrect * correct -
        GameConfig.runPenaltyPerLost * lost;
    return v < 0 ? 0 : v;
  }
}
