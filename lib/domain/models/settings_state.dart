/// User settings (volumes 0..1). Stored in M4, used by audio in M5.
class SettingsState {
  SettingsState({double sfxVolume = 1.0, double musicVolume = 1.0})
    : sfxVolume = _clamp(sfxVolume),
      musicVolume = _clamp(musicVolume);

  final double sfxVolume;
  final double musicVolume;

  static double _clamp(double v) =>
      v.isNaN ? 1.0 : v.clamp(0.0, 1.0).toDouble();

  SettingsState copyWith({double? sfxVolume, double? musicVolume}) =>
      SettingsState(
        sfxVolume: sfxVolume ?? this.sfxVolume,
        musicVolume: musicVolume ?? this.musicVolume,
      );
}
