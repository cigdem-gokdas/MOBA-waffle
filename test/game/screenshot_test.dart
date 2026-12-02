// Headless renderer for the Flame scene with the real image assets and a real
// font. Opt-in (writes PNGs into docs/screenshots/):
//
//   MOBA_SCREENSHOTS=1 flutter test test/game/screenshot_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/customer_state.dart';
import 'package:moba_waffle/domain/models/order.dart';
import 'package:moba_waffle/domain/session/game_session.dart';
import 'package:moba_waffle/domain/session/spawn_policy.dart';
import 'package:moba_waffle/game/waffle_game.dart';

import 'test_fonts.dart';

class _Never implements SpawnPolicy {
  @override
  bool shouldSpawn(SpawnContext ctx) => false;
}

class _Opening implements SpawnPolicy {
  int n = 0;
  @override
  bool shouldSpawn(SpawnContext ctx) => n < 3 && ctx.elapsed >= 15 && ++n > 0;
}

void _run(WaffleGame g, double seconds) {
  var left = seconds;
  while (left > 1e-9) {
    final d = min(0.05, left);
    g.update(d);
    left -= d;
  }
}

Future<WaffleGame> _make({
  Set<String>? unlocked,
  SpawnPolicy? policy,
  double width = 1600,
}) async {
  final game = WaffleGame(
    session: GameSession(
      unlockedIds: unlocked ?? IngredientCatalog.defaultUnlockedIds,
      random: Random(4),
      spawnPolicy: policy ?? _Never(),
    ),
  );
  game.onGameResize(Vector2(width, 900));
  // ignore: invalid_use_of_internal_member
  await game.load();
  // ignore: invalid_use_of_internal_member
  game.mount();
  game.update(0);
  await Future<void>.delayed(const Duration(milliseconds: 400));
  game.update(0);
  return game;
}

Future<void> _settle(WaffleGame g) async {
  g.update(0);
  await Future<void>.delayed(const Duration(milliseconds: 400));
  g.update(0.01);
  await Future<void>.delayed(const Duration(milliseconds: 200));
  g.update(0.01);
}

Future<void> _shot(
  WaffleGame g,
  String name, {
  ui.Rect? crop,
  double scale = 1.5,
}) async {
  final w = (g.size.x * scale).round(), h = (g.size.y * scale).round();
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  c.scale(scale);
  g.render(c);
  final img = await rec.endRecording().toImage(w, h);
  var out = img;
  if (crop != null) {
    // crop in world units (zoom 1 -> world == screen when width is 1600)
    final r2 = ui.PictureRecorder();
    final cc = ui.Canvas(r2);
    final k = 2.0;
    final src = ui.Rect.fromLTWH(
      (crop.left - g.visibleRect.left) * scale,
      (crop.top - g.visibleRect.top) * scale,
      crop.width * scale,
      crop.height * scale,
    );
    cc.drawImageRect(
      img,
      src,
      ui.Rect.fromLTWH(0, 0, crop.width * k, crop.height * k),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    out = await r2.endRecording().toImage(
      (crop.width * k).round(),
      (crop.height * k).round(),
    );
  }
  final bytes = (await out.toByteData(format: ui.ImageByteFormat.png))!;
  final f = File('docs/screenshots/$name.png')..createSync(recursive: true);
  f.writeAsBytesSync(Uint8List.view(bytes.buffer));
}

Customer _cust(
  GameSession s,
  int slot,
  int look,
  List<String> extras,
  String? drink,
) {
  final c = Customer(
    id: 100 + slot,
    characterIndex: look,
    order: Order(id: 100 + slot, extras: extras.toSet(), drinkId: drink),
    orderPlacedAt: s.elapsed,
    slot: slot,
  );
  s.customers.add(c);
  return c;
}

void main() {
  final enabled = Platform.environment['MOBA_SCREENSHOTS'] == '1';
  final all = {for (final i in IngredientCatalog.all) i.id};

  testWidgets('screenshots', (tester) async {
    await tester.runAsync(() async {
      await loadTestFont();

      // 1. default prep: a couple of bins filled, machine cooking
      var g = await _make();
      g.session.fillBin('muz');
      g.session.fillBin('cilek');
      g.session.tapMachine();
      _run(g, 2.5);
      await _settle(g);
      await _shot(g, 'v2_default_prep');

      // 2. default service, 3 open orders
      g = await _make(policy: _Opening());
      _run(g, 15.2);
      for (final c in [...g.session.customers]) {
        g.session.openOrder(c.id);
      }
      _run(g, 1.0);
      await _settle(g);
      await _shot(g, 'v2_default_service_open_orders');
      // closed state
      g = await _make(policy: _Opening());
      _run(g, 17.0);
      await _settle(g);
      await _shot(g, 'v2_default_service_closed_orders');

      // 3. all unlocked, 3 longest orders
      g = await _make(unlocked: all);
      _run(g, 15.2);
      final s = g.session;
      _cust(s, 0, 0, [
        'beyaz_cikolata_sos',
        'bitter_sos',
        'hindistan_cevizi',
        'damla_cikolata',
        'yaban_mersini',
      ], 'cilekli_limonata');
      _cust(s, 1, 4, [
        'bitter_sos',
        'antep_sos',
        'yaban_mersini',
        'antep_parca',
        'muz',
      ], 'limonata');
      _cust(s, 2, 8, [
        'beyaz_cikolata_sos',
        'karamel_sos',
        'cakil_tasi',
        'pasta_susu',
        'kivi',
      ], 'cilekli_limonata');
      for (final c in [...s.customers]) {
        s.openOrder(c.id);
      }
      s.tapMachine();
      _run(g, 4.2); // cooked, waiting in the machine
      await _settle(g);
      await _shot(g, 'v2_all_unlocked_service_longest_orders');

      // 4. waffle with 3 toppings + 2 sauces + drink on the board
      s.tapMachine(); // move to board
      for (final id in ['muz', 'kivi', 'oreo', 'cikolata_sos', 'karamel_sos']) {
        s.tapIngredient(id);
      }
      s.tapDrink('cilekli_limonata');
      s.tapMachine(); // cook another, to show the cooking state with a full board
      _run(g, 2.0);
      await _settle(g);
      await _shot(g, 'v2_board_full');
      await _shot(
        g,
        'v2_board_closeup',
        crop: const ui.Rect.fromLTWH(1060, 380, 540, 480),
      );

      // 5. wide phone-like screen
      g = await _make(unlocked: all, policy: _Opening(), width: 1950);
      _run(g, 15.2);
      for (final c in [...g.session.customers]) {
        g.session.openOrder(c.id);
      }
      _run(g, 1);
      await _settle(g);
      await _shot(g, 'v2_wide_service', scale: 1.2);
    });
  }, skip: !enabled);
}
