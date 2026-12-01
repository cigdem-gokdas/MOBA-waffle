import '../../data/game_config.dart';

/// Smoothed player performance (EMA) -> spawn interval and order complexity.
///
/// Deterministic: no randomness here. It never touches patience or cooking
/// duration; it only exposes ranges that the spawner / generator sample from.
class DifficultyController {
  DifficultyController({double? initial})
    : _performance = (initial ?? GameConfig.perfInitial).clamp(0.0, 1.0);

  double _performance;

  /// Current smoothed performance in [0, 1].
  double get performance => _performance;

  void _record(double score) {
    _performance =
        (GameConfig.perfEmaAlpha * score +
                (1 - GameConfig.perfEmaAlpha) * _performance)
            .clamp(0.0, 1.0)
            .toDouble();
  }

  /// Correct serve: 0.5 + 0.5 * remainingPatience / patienceDuration.
  void recordCorrect(double remainingPatience) {
    final k = (remainingPatience / GameConfig.patienceDuration).clamp(0.0, 1.0);
    _record(0.5 + 0.5 * k);
  }

  void recordIncorrect() => _record(GameConfig.perfScoreIncorrect);

  void recordLost() => _record(GameConfig.perfScoreLost);

  /// Spawn interval range, linear between easy (perf 0) and hard (perf 1).
  ({double min, double max}) spawnIntervalRange() {
    final p = _performance;
    double lerp(double a, double b) => a + (b - a) * p;
    return (
      min: lerp(
        GameConfig.spawnIntervalEasyMin,
        GameConfig.spawnIntervalHardMin,
      ),
      max: lerp(
        GameConfig.spawnIntervalEasyMax,
        GameConfig.spawnIntervalHardMax,
      ),
    );
  }

  /// Number of extras (fruit/topping/sauce) an order may have.
  ({int min, int max}) complexityRange() {
    final p = _performance;
    if (p < GameConfig.complexityBand1Max) {
      return (
        min: GameConfig.complexityBand1Min,
        max: GameConfig.complexityBand1MaxExtras,
      );
    }
    if (p < GameConfig.complexityBand2Max) {
      return (
        min: GameConfig.complexityBand2Min,
        max: GameConfig.complexityBand2MaxExtras,
      );
    }
    return (
      min: GameConfig.complexityBand3Min,
      max: GameConfig.complexityBand3MaxExtras,
    );
  }
}
