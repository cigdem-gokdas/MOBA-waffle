import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/strings_tr.dart';
import 'screens/game_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const MobaWaffleApp());
}

class MobaWaffleApp extends StatelessWidget {
  const MobaWaffleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Tr.appTitle,
      debugShowCheckedModeBanner: false,
      home: const _PlaceholderScreen(),
    );
  }
}

/// Temporary home; the real main menu arrives in M5.
class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(Tr.appTitle, style: TextStyle(fontSize: 48)),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const GameScreen()),
              ),
              child: const Text(Tr.play, style: TextStyle(fontSize: 28)),
            ),
          ],
        ),
      ),
    );
  }
}
