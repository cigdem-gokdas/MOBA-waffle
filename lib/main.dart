import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/progress_store.dart';
import 'domain/models/player_progress.dart';
import 'l10n/strings_tr.dart';
import 'screens/game_screen.dart';
import 'screens/market_screen.dart';

/// Debug-only: `--dart-define=DEBUG_UNLOCK_ALL=true` starts with every item
/// unlocked and 5000 coins.
const bool _debugUnlockAll = bool.fromEnvironment('DEBUG_UNLOCK_ALL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final store = ProgressStore(
    initial: _debugUnlockAll ? PlayerProgress.all(coins: 5000) : null,
  );
  runApp(MobaWaffleApp(store: store));
}

class MobaWaffleApp extends StatelessWidget {
  const MobaWaffleApp({super.key, required this.store});
  final ProgressStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Tr.appTitle,
      debugShowCheckedModeBanner: false,
      home: _PlaceholderScreen(store: store),
    );
  }
}

/// Temporary home; the real main menu arrives in M5.
class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({required this.store});
  final ProgressStore store;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(Tr.appTitle, style: TextStyle(fontSize: 48)),
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GameScreen(store: store),
                    ),
                  ),
                  child: const Text(Tr.play, style: TextStyle(fontSize: 28)),
                ),
                const SizedBox(width: 16),
                FilledButton.tonal(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MarketScreen(store: store),
                    ),
                  ),
                  child: const Text(Tr.market, style: TextStyle(fontSize: 28)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
