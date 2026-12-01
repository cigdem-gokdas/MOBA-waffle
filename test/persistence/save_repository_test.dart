import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/app/progress_store.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/player_progress.dart';
import 'package:moba_waffle/domain/models/settings_state.dart';
import 'package:moba_waffle/persistence/save_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SaveRepository> _repo([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return SaveRepository(await SharedPreferences.getInstance());
}

Future<SaveRepository> _repoWithRaw(String raw) =>
    _repo({GameConfig.saveKey: raw});

void main() {
  test('missing key -> defaults', () async {
    final d = (await _repo()).load();
    expect(d.progress.coins, 0);
    expect(d.progress.unlockedIds, IngredientCatalog.defaultUnlockedIds);
    expect(d.settings.sfxVolume, 1.0);
    expect(d.settings.musicVolume, 1.0);
    expect(d.lastRunId, isNull);
  });

  test('round trip', () async {
    final repo = await _repo();
    await repo.save(
      PlayerProgress(coins: 321, unlockedIds: {'kivi', 'matcha'}),
      SettingsState(sfxVolume: 0.25, musicVolume: 0.5),
      lastRunId: 'run-1',
    );
    final d = repo.load();
    expect(d.progress.coins, 321);
    expect(d.progress.owns('kivi'), isTrue);
    expect(d.progress.owns('matcha'), isTrue);
    expect(d.progress.owns('oreo'), isFalse);
    expect(d.settings.sfxVolume, 0.25);
    expect(d.settings.musicVolume, 0.5);
    expect(d.lastRunId, 'run-1');
    final raw = jsonDecode(
      (await SharedPreferences.getInstance()).getString(GameConfig.saveKey)!,
    ) as Map;
    expect(raw['version'], GameConfig.saveVersion);
  });

  test(
    'corrupt JSON and wrong top-level types -> defaults, no throw',
    () async {
      for (final raw in ['{not json', '[]', '"x"', '123', 'null', '']) {
        final d = (await _repoWithRaw(raw)).load();
        expect(d.progress.coins, 0, reason: raw);
        expect(d.progress.unlockedIds, IngredientCatalog.defaultUnlockedIds);
      }
    },
  );

  test('non-string stored value does not throw', () async {
    final d = (await _repo({GameConfig.saveKey: 5})).load();
    expect(d.progress.coins, 0);
  });

  test('unknown ids filtered, defaults always unlocked', () async {
    final d = (await _repoWithRaw(
      jsonEncode({
        'version': 1,
        'coins': 10,
        'unlockedIds': ['kivi', 'nonexistent', 42, null],
      }),
    )).load();
    expect(d.progress.owns('kivi'), isTrue);
    expect(d.progress.owns('nonexistent'), isFalse);
    expect(
      d.progress.unlockedIds.containsAll(IngredientCatalog.defaultUnlockedIds),
      isTrue,
    );
    expect(
      d.progress.unlockedIds.length,
      IngredientCatalog.defaultUnlockedIds.length + 1,
    );
  });

  test('negative / invalid coins clamped; volumes clamped', () async {
    var d = (await _repoWithRaw(
      jsonEncode({'coins': -50, 'sfxVolume': 7, 'musicVolume': -1}),
    )).load();
    expect(d.progress.coins, 0);
    expect(d.settings.sfxVolume, 1.0);
    expect(d.settings.musicVolume, 0.0);
    d = (await _repoWithRaw(
      jsonEncode({'coins': 'many', 'unlockedIds': 'kivi', 'sfxVolume': 'loud'}),
    )).load();
    expect(d.progress.coins, 0);
    expect(d.progress.unlockedIds, IngredientCatalog.defaultUnlockedIds);
    expect(d.settings.sfxVolume, 1.0);
  });

  test('older and newer versions salvage valid fields', () async {
    for (final v in [0, 2, 99, 'x', null]) {
      final d = (await _repoWithRaw(
        jsonEncode({
          'version': v,
          'coins': 77,
          'unlockedIds': ['oreo'],
        }),
      )).load();
      expect(d.progress.coins, 77, reason: '$v');
      expect(d.progress.owns('oreo'), isTrue, reason: '$v');
    }
  });

  group('store persistence', () {
    ProgressStore storeFor(SaveRepository repo) {
      final d = repo.load();
      late final ProgressStore s;
      s = ProgressStore(
        initial: d.progress,
        settings: d.settings,
        lastRunId: d.lastRunId,
        onChanged: (p) => repo.save(p, s.settings, lastRunId: s.lastRunId),
      );
      return s;
    }

    test('purchase persists across a new store', () async {
      final repo = await _repo();
      final a = storeFor(repo);
      await a.commitRun('r1', 1000);
      expect(await a.purchase('kivi'), isNotNull);
      final b = storeFor(SaveRepository(await SharedPreferences.getInstance()));
      expect(b.coins, 1000 - GameConfig.prices['kivi']!);
      expect(b.progress.owns('kivi'), isTrue);
    });

    test('commitRun is idempotent, also across a relaunch', () async {
      final repo = await _repo();
      final a = storeFor(repo);
      expect(await a.commitRun('run-A', 120), isTrue);
      expect(await a.commitRun('run-A', 120), isFalse);
      expect(a.coins, 120);

      final prefs = await SharedPreferences.getInstance();
      final b = storeFor(SaveRepository(prefs)); // simulated relaunch
      expect(b.coins, 120);
      expect(await b.commitRun('run-A', 120), isFalse);
      expect(b.coins, 120);
      expect(await b.commitRun('run-B', 30), isTrue);
      expect(b.coins, 150);
      expect(storeFor(SaveRepository(prefs)).coins, 150);
    });

    test('commitRun ignores empty id and clamps negative coins', () async {
      final store = ProgressStore(initial: PlayerProgress(coins: 5));
      expect(await store.commitRun('', 10), isFalse);
      expect(await store.commitRun('x', -10), isTrue);
      expect(store.coins, 5);
    });

    test('settings persist', () async {
      final repo = await _repo();
      final a = storeFor(repo);
      await a.updateSettings(SettingsState(sfxVolume: 0.3, musicVolume: 0.6));
      final b = storeFor(SaveRepository(await SharedPreferences.getInstance()));
      expect(b.settings.sfxVolume, 0.3);
      expect(b.settings.musicVolume, 0.6);
    });
  });
}
