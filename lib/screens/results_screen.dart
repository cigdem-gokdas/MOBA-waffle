import 'package:flutter/material.dart';

import '../app/progress_store.dart';
import '../domain/models/run_stats.dart';
import '../l10n/strings_tr.dart';
import '../widgets/coin_icon.dart';
import 'game_screen.dart';
import 'market_screen.dart';

/// End-of-run summary (design §7). Coins were already committed by the game
/// screen (once, idempotent) before this is shown.
///
/// Navigation: Tekrar Oyna -> fresh [GameScreen]; Markete Git -> [MarketScreen]
/// and Back from it returns to the main menu (the results route is dropped);
/// Ana Menü -> first route.
class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key, required this.stats, required this.store});
  final RunStats stats;
  final ProgressStore store;

  static const _ink = Color(0xFF3B2412);

  Widget _row(String key, String label, int value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 20, color: _ink)),
        ),
        Text(
          '$value',
          key: Key(key),
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: _ink,
          ),
        ),
      ],
    ),
  );

  Widget _earnings() => ListenableBuilder(
    listenable: store,
    builder: (_, _) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Text(
          Tr.earnedThisRun,
          style: TextStyle(fontSize: 20, color: _ink),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 32),
            const SizedBox(width: 8),
            Text(
              '${stats.totalCoins}',
              key: const Key('earnedThisRun'),
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: _ink,
              ),
            ),
          ],
        ),
        Text(
          '${Tr.orderCoins}: ${stats.orderCoins}  +  ${Tr.runBonus}: ${stats.runBonus}',
          key: const Key('earnedBreakdown'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 10),
        const Text(
          Tr.totalBalance,
          style: TextStyle(fontSize: 18, color: _ink),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 24),
            const SizedBox(width: 6),
            Text(
              '${store.coins}',
              key: const Key('totalBalance'),
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: _ink,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _btn(Key key, String text, VoidCallback onTap, {bool main = false}) {
    const style = TextStyle(fontSize: 20, fontWeight: FontWeight.bold);
    const size = Size(150, 52);
    return main
        ? FilledButton(
            key: key,
            style: FilledButton.styleFrom(minimumSize: size),
            onPressed: onTap,
            child: Text(text, style: style),
          )
        : FilledButton.tonal(
            key: key,
            style: FilledButton.styleFrom(minimumSize: size),
            onPressed: onTap,
            child: Text(text, style: style),
          );
  }

  @override
  Widget build(BuildContext context) {
    final nav = Navigator.of(context);
    final stats = this.stats;
    return Scaffold(
      backgroundColor: const Color(0xFFFFE9C2),
      body: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Center(
          // Designed at 720 logical px wide and scaled down to fit (never
          // clipped, no scrolling needed down to 667x375).
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 720,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    Tr.sessionOver,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _row(
                                  'stat_completed',
                                  Tr.completedOrders,
                                  stats.completed,
                                ),
                                _row(
                                  'stat_correct',
                                  Tr.correctOrders,
                                  stats.correct,
                                ),
                                _row('stat_lost', Tr.lostCustomers, stats.lost),
                                _row(
                                  'stat_incorrect',
                                  Tr.incorrectServes,
                                  stats.incorrect,
                                ),
                                _row(
                                  'stat_unfinished',
                                  Tr.unfinished,
                                  stats.unfinished,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: _earnings(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _btn(
                        const Key('playAgainButton'),
                        Tr.playAgain,
                        () => nav.pushAndRemoveUntil(
                          MaterialPageRoute<void>(
                            builder: (_) => GameScreen(store: store),
                          ),
                          (r) => r.isFirst,
                        ),
                        main: true,
                      ),
                      _btn(
                        const Key('toMarketButton'),
                        Tr.goToMarket,
                        // Back from this market returns to the main menu.
                        () => nav.pushAndRemoveUntil(
                          MaterialPageRoute<void>(
                            builder: (_) => MarketScreen(store: store),
                          ),
                          (r) => r.isFirst,
                        ),
                      ),
                      _btn(
                        const Key('toMenuButton'),
                        Tr.mainMenu,
                        () => nav.popUntil((r) => r.isFirst),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
