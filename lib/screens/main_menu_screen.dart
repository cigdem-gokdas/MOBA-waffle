import 'package:flutter/material.dart';

import '../app/progress_store.dart';
import '../l10n/strings_tr.dart';
import '../widgets/coin_icon.dart';
import '../widgets/turkish_flag.dart';
import 'game_screen.dart';
import 'market_screen.dart';
import 'settings_panel.dart';

/// Main menu (design §9.1): title, Oyna, Market, Ayarlar, coin balance and the
/// three small logos from `art_source/ref_main_menu.jpeg`.
///
/// TODO(assets): the template asks for customers eating waffles in a crescent
/// with chocolate stains; that art does not exist yet (see "MISSING assets" in
/// assets/ASSET_MANIFEST.md). The background art already shows the team
/// eating; no art is fabricated here.
class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key, required this.store});
  final ProgressStore store;

  static const _outline = Color(0xFF3B2412);

  static List<Shadow> get _titleShadows => [
    for (final o in const [
      Offset(-3, -3),
      Offset(3, -3),
      Offset(-3, 3),
      Offset(3, 3),
      Offset(0, -4),
      Offset(0, 4),
      Offset(-4, 0),
      Offset(4, 0),
    ])
      Shadow(color: _outline, offset: o),
    const Shadow(color: Colors.black54, offset: Offset(0, 6), blurRadius: 8),
  ];

  void _push(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  Widget _logoBox(Widget child) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Colors.white70,
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF2B1A0E),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/menu/menu_background.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xFF6BB36B)),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x22000000), Color(0x77000000)],
              ),
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.all(8),
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: ListenableBuilder(
                    listenable: store,
                    builder: (_, _) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC3B2412),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CoinIcon(size: 28),
                          const SizedBox(width: 8),
                          Text(
                            '${store.coins}',
                            key: const Key('homeCoins'),
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFFFE08A),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          Tr.appTitle,
                          style: TextStyle(
                            fontSize: 56,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFFFFE08A),
                            letterSpacing: 2,
                            shadows: _titleShadows,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: 308,
                          height: 68,
                          child: FilledButton(
                            key: const Key('playButton'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF2E9E4F),
                              textStyle: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onPressed: () =>
                                _push(context, GameScreen(store: store)),
                            child: const Text(Tr.play),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 150,
                              height: 54,
                              child: FilledButton(
                                key: const Key('marketButton'),
                                style: FilledButton.styleFrom(
                                  textStyle: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: () =>
                                    _push(context, MarketScreen(store: store)),
                                child: const FittedBox(child: Text(Tr.market)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 150,
                              height: 54,
                              child: FilledButton.tonal(
                                key: const Key('settingsButton'),
                                style: FilledButton.styleFrom(
                                  textStyle: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                onPressed: () =>
                                    showSettingsDialog(context, store),
                                child: const FittedBox(
                                  child: Text(Tr.settings),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _logoBox(
                              Image.asset(
                                'assets/images/ui/mobilab_logo.png',
                                width: 40,
                                height: 40,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox(width: 40, height: 40),
                              ),
                            ),
                            const SizedBox(width: 10),
                            _logoBox(const TurkishFlag(height: 40)),
                            const SizedBox(width: 10),
                            _logoBox(const FlutterLogo(size: 40)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
