/// What a spawn policy may look at.
class SpawnContext {
  const SpawnContext({
    required this.elapsed,
    required this.waitingCount,
    required this.spawnedCount,
    required this.lastSlotFreedAt,
  });
  final double elapsed;
  final int waitingCount;
  final int spawnedCount;

  /// Session time when a customer last left (null if none has).
  final double? lastSlotFreedAt;
}

abstract interface class SpawnPolicy {
  bool shouldSpawn(SpawnContext ctx);
}
