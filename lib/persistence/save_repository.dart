import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/game_config.dart';
import '../data/ingredient_catalog.dart';
import '../domain/models/player_progress.dart';
import '../domain/models/settings_state.dart';

/// Everything stored in the save file.
class SaveData {
  SaveData({
    required this.progress,
    required this.settings,
    this.lastRunId,
  });

  factory SaveData.defaults() => SaveData(
    progress: PlayerProgress.initial(),
    settings: SettingsState(),
  );

  final PlayerProgress progress;
  final SettingsState settings;

  /// Last run whose coins were committed (idempotency across relaunches).
  final String? lastRunId;
}

/// SharedPreferences-backed save: one JSON string under [GameConfig.saveKey].
class SaveRepository {
  SaveRepository(this._prefs);

  final SharedPreferences _prefs;

  static Future<SaveRepository> open() async =>
      SaveRepository(await SharedPreferences.getInstance());

  /// Never throws; salvages valid fields, falls back to defaults.
  SaveData load() {
    try {
      final raw = _prefs.get(GameConfig.saveKey);
      if (raw is! String) return SaveData.defaults();
      final json = jsonDecode(raw);
      if (json is! Map) return SaveData.defaults();

      final coinsRaw = json['coins'];
      final coins = coinsRaw is num && coinsRaw.isFinite
          ? coinsRaw.toInt().clamp(0, 1 << 40)
          : 0;

      final known = {for (final i in IngredientCatalog.all) i.id};
      final idsRaw = json['unlockedIds'];
      final ids = idsRaw is List
          ? {
              for (final e in idsRaw)
                if (e is String && known.contains(e)) e,
            }
          : <String>{};

      double vol(Object? v) => v is num && v.isFinite ? v.toDouble() : 1.0;
      final runId = json['lastRunId'];

      return SaveData(
        progress: PlayerProgress(coins: coins, unlockedIds: ids),
        settings: SettingsState(
          sfxVolume: vol(json['sfxVolume']),
          musicVolume: vol(json['musicVolume']),
        ),
        lastRunId: runId is String && runId.isNotEmpty ? runId : null,
      );
    } catch (_) {
      return SaveData.defaults();
    }
  }

  Future<void> save(
    PlayerProgress progress,
    SettingsState settings, {
    String? lastRunId,
  }) async {
    final json = <String, Object?>{
      'version': GameConfig.saveVersion,
      'coins': progress.coins,
      'unlockedIds': progress.unlockedIds.toList()..sort(),
      'sfxVolume': settings.sfxVolume,
      'musicVolume': settings.musicVolume,
      'lastRunId': ?lastRunId,
    };
    try {
      await _prefs.setString(GameConfig.saveKey, jsonEncode(json));
    } catch (_) {
      // Storage failure must not crash the game.
    }
  }
}
