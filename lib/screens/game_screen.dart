import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../app/progress_store.dart';
import '../domain/models/run_stats.dart';
import '../game/waffle_game.dart';
import '../l10n/strings_tr.dart';

/// Hosts the Flame game. The real results screen arrives in M5.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.store});

  /// Unlocked ids are read once, at run start.
  final ProgressStore store;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final WaffleGame _game;
  RunStats? _stats;

  /// Unique per run; makes the coin commit idempotent.
  late final String _runId =
      '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 32)}';
  bool _committed = false;

  @override
  void initState() {
    super.initState();
    _game = WaffleGame(
      unlockedIds: widget.store.unlockedIds,
      onSessionEnded: _onEnded,
    );
  }

  void _onEnded(RunStats s) {
    if (!_committed) {
      _committed = true;
      widget.store.commitRun(_runId, s.totalCoins);
    }
    if (mounted) setState(() => _stats = s);
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats;
    return Scaffold(
      backgroundColor: const Color(0xFF2B1A0E),
      body: SafeArea(
        child: Stack(
          children: [
            GameWidget(game: _game),
            if (stats != null) _TempResults(stats: stats, store: widget.store),
          ],
        ),
      ),
    );
  }
}

class _TempResults extends StatelessWidget {
  const _TempResults({required this.stats, required this.store});
  final RunStats stats;
  final ProgressStore store;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 22);
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                Tr.sessionOver,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text('${Tr.completedOrders}: ${stats.correct}', style: style),
              Text('${Tr.correctOrders}: ${stats.correct}', style: style),
              Text('${Tr.incorrectServes}: ${stats.incorrect}', style: style),
              Text('${Tr.lostCustomers}: ${stats.lost}', style: style),
              Text('${Tr.unfinished}: ${stats.unfinished}', style: style),
              const SizedBox(height: 8),
              Text(
                '${Tr.earnedThisRun}: ${stats.totalCoins}',
                key: const Key('earnedThisRun'),
                style: style,
              ),
              ListenableBuilder(
                listenable: store,
                builder: (_, _) => Text(
                  '${Tr.totalBalance}: ${store.coins}',
                  key: const Key('totalBalance'),
                  style: style,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(Tr.mainMenu),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
