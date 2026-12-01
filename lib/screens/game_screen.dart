import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../app/progress_store.dart';
import '../domain/models/run_stats.dart';
import '../game/waffle_game.dart';
import 'results_screen.dart';
import 'settings_panel.dart';

/// Hosts the Flame game for one 180 s run.
///
/// * End of run: coins are committed once (idempotent run id), the engine is
///   paused and this route is replaced by [ResultsScreen].
/// * Pause (button, or the app going inactive/hidden/paused) freezes the
///   session and shows the pause panel; only "Devam" resumes.
/// * "Ana Menü" from the pause panel ABANDONS the run: nothing is committed
///   (no coins for an unfinished run) and the stack pops back to the menu.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.store,
    this.random,
    this.loadSprites = true,
  });

  /// Unlocked ids are read once, at run start.
  final ProgressStore store;

  /// Tests inject a seeded [Random] / skip sprite loading.
  final Random? random;
  final bool loadSprites;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final WaffleGame _game;
  late final AppLifecycleListener _lifecycle;

  /// Unique per run; makes the coin commit idempotent.
  late final String _runId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 32)}';
  bool _committed = false;
  bool _showedResults = false;

  @override
  void initState() {
    super.initState();
    _game = WaffleGame(
      unlockedIds: widget.store.unlockedIds,
      random: widget.random,
      loadSprites: widget.loadSprites,
      onSessionEnded: _onEnded,
    );
    // Never auto-resume: coming back to the app leaves the pause panel up.
    _lifecycle = AppLifecycleListener(
      onInactive: _game.pauseGame,
      onHide: _game.pauseGame,
      onPause: _game.pauseGame,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onEnded(RunStats s) {
    if (_showedResults) return;
    _showedResults = true;
    if (!_committed) {
      _committed = true;
      widget.store.commitRun(_runId, s.totalCoins);
    }
    _game.pauseEngine(); // nothing keeps running behind the results
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => ResultsScreen(stats: s, store: widget.store),
      ),
    );
  }

  void _abandon() {
    // Abandoned run: no commit.
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    // Full-bleed: the scene (wall / counter) extends under notches so there
    // are no bars; the HUD is moved clear of the safe-area insets by the game.
    _game.safeInsets = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: const Color(0xFF2B1A0E),
      body: GameWidget<WaffleGame>(
        game: _game,
        overlayBuilderMap: {
          WaffleGame.pauseOverlay: (ctx, g) => PauseOverlay(
            store: widget.store,
            onResume: g.resumeGame,
            onMainMenu: _abandon,
          ),
        },
      ),
    );
  }
}
