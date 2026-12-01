import 'package:flutter/material.dart';

import '../app/progress_store.dart';
import '../l10n/strings_tr.dart';

/// Volume sliders plus optional buttons. The same panel is used as the
/// in-game pause menu (Devam + Ana Menü) and, from the main menu, as a dialog
/// (Kapat only). Volumes are persisted through [ProgressStore.updateSettings].
class SettingsPanel extends StatelessWidget {
  const SettingsPanel({
    super.key,
    required this.store,
    this.title = Tr.settings,
    this.onResume,
    this.onMainMenu,
    this.onClose,
  });

  final ProgressStore store;
  final String title;
  final VoidCallback? onResume;
  final VoidCallback? onMainMenu;
  final VoidCallback? onClose;

  static const _ink = Color(0xFF3B2412);

  Widget _slider(Key key, String label, double value, ValueChanged<double> on) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label  ${(value * 100).round()}%',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: _ink,
          ),
        ),
        SizedBox(
          height: 48,
          child: Slider(key: key, value: value, onChanged: on),
        ),
      ],
    );
  }

  Widget _button(Key key, String text, VoidCallback onTap, {bool main = true}) {
    final style = const TextStyle(fontSize: 20, fontWeight: FontWeight.bold);
    final size = const Size(120, 52);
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
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Card(
        color: const Color(0xFFFFF3DC),
        margin: EdgeInsets.zero,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 16),
          child: ListenableBuilder(
            listenable: store,
            builder: (_, _) {
              final s = store.settings;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _slider(
                    const Key('sfxSlider'),
                    Tr.sfx,
                    s.sfxVolume,
                    (v) => store.updateSettings(s.copyWith(sfxVolume: v)),
                  ),
                  _slider(
                    const Key('musicSlider'),
                    Tr.music,
                    s.musicVolume,
                    (v) => store.updateSettings(s.copyWith(musicVolume: v)),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      if (onResume != null)
                        _button(
                          const Key('resumeButton'),
                          Tr.resume,
                          onResume!,
                        ),
                      if (onMainMenu != null)
                        _button(
                          const Key('mainMenuButton'),
                          Tr.mainMenu,
                          onMainMenu!,
                          main: false,
                        ),
                      if (onClose != null)
                        _button(const Key('closeButton'), Tr.close, onClose!),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Settings from the main menu: no Devam / Ana Menü, just Kapat.
Future<void> showSettingsDialog(BuildContext context, ProgressStore store) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: SettingsPanel(
        store: store,
        onClose: () => Navigator.of(ctx).pop(),
      ),
    ),
  );
}

/// Full-screen scrim + centered panel used as the Flame pause overlay.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({
    super.key,
    required this.store,
    required this.onResume,
    required this.onMainMenu,
  });
  final ProgressStore store;
  final VoidCallback onResume;
  final VoidCallback onMainMenu;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black54,
      child: SafeArea(
        minimum: const EdgeInsets.all(8),
        child: Center(
          child: SettingsPanel(
            store: store,
            title: Tr.paused,
            onResume: onResume,
            onMainMenu: onMainMenu,
          ),
        ),
      ),
    );
  }
}
