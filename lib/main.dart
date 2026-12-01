import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/progress_store.dart';
import 'domain/models/player_progress.dart';
import 'l10n/strings_tr.dart';
import 'persistence/save_repository.dart';
import 'screens/main_menu_screen.dart';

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
  final ProgressStore store;
  if (_debugUnlockAll) {
    // Debug define: never read or overwrite the user's real save.
    store = ProgressStore(initial: PlayerProgress.all(coins: 5000));
  } else {
    final repo = await SaveRepository.open();
    final data = repo.load();
    late final ProgressStore created;
    created = ProgressStore(
      initial: data.progress,
      settings: data.settings,
      lastRunId: data.lastRunId,
      onChanged: (p) => repo.save(
        p,
        created.settings,
        lastRunId: created.lastRunId,
      ),
    );
    store = created;
  }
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
      home: MainMenuScreen(store: store),
    );
  }
}
