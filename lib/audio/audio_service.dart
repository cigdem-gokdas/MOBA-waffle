import '../app/progress_store.dart';

/// Audio facade. There are no audio files yet (see the missing-assets list in
/// `assets/ASSET_MANIFEST.md`), so [playSfx] is a documented no-op. The volume
/// getters already read the persisted settings, so the sliders are meaningful
/// as soon as files + a player package are added.
class AudioService {
  AudioService(this._store);
  final ProgressStore _store;

  /// Effect volume 0..1 (from the persisted settings).
  double get sfxVolume => _store.settings.sfxVolume;

  /// Music volume 0..1 (from the persisted settings).
  double get musicVolume => _store.settings.musicVolume;

  /// Plays the effect [id] at [sfxVolume]. No-op until audio files exist.
  Future<void> playSfx(String id) async {}
}
