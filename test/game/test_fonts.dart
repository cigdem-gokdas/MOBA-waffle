import 'dart:io';

import 'package:flutter/services.dart';
import 'package:moba_waffle/game/paint_utils.dart';

/// Loads a real (Arial) font into the test engine so text metrics are
/// realistic (the default test font is Ahem, a box font). Returns false when
/// the font files are not on this machine; callers then skip metric asserts.
Future<bool> loadTestFont() async {
  const dir = '/System/Library/Fonts/Supplemental';
  final regular = File('$dir/Arial.ttf');
  final bold = File('$dir/Arial Bold.ttf');
  if (!regular.existsSync() || !bold.existsSync()) return false;
  final loader = FontLoader('TestArial')
    ..addFont(
      Future.value(
        ByteData.sublistView(Uint8List.fromList(regular.readAsBytesSync())),
      ),
    )
    ..addFont(
      Future.value(
        ByteData.sublistView(Uint8List.fromList(bold.readAsBytesSync())),
      ),
    );
  await loader.load();
  gameFontFamily = 'TestArial';
  return true;
}
