import 'dart:ui';
import 'dart:math';

import 'package:flame/components.dart' show Vector2;
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/session/game_session.dart';
import 'package:moba_waffle/domain/session/spawn_policy.dart';
import 'package:moba_waffle/game/components/customer_slot.dart';
import 'package:moba_waffle/game/components/drink_button.dart';
import 'package:moba_waffle/game/components/pause_button.dart';
import 'package:moba_waffle/game/components/prep_countdown.dart';
import 'package:moba_waffle/game/components/ingredient_bin.dart';
import 'package:moba_waffle/game/components/sauce_bottle.dart';
import 'package:moba_waffle/game/components/tap_target.dart';
import 'package:moba_waffle/game/components/trash_button.dart';
import 'package:moba_waffle/game/components/waffle_machine.dart';
import 'package:moba_waffle/game/layout.dart';
import 'package:moba_waffle/game/waffle_game.dart';

WaffleGame makeGame({Set<String>? unlocked}) =>
    WaffleGame(unlockedIds: unlocked, random: Random(3), loadSprites: false);

Future<void> run(WaffleGame g, double seconds) async {
  var left = seconds;
  while (left > 1e-9) {
    final d = left < 0.1 ? left : 0.1;
    g.update(d);
    left -= d;
  }
}

void tap(TapTarget t) => t.onTapDown(createTapDownEvents(game: t.game));

T one<T extends TapTarget>(WaffleGame g, bool Function(T) test) =>
    g.world.children.query<T>().firstWhere(test);

void main() {
  slotsTests();
  testWithGame<WaffleGame>(
    'camera: fixed height 900, wider screens add margins',
    makeGame,
    (game) async {
      await game.ready();
      for (final w in [1600.0, 1950.0]) {
        game.onGameResize(Vector2(w / 2, 450)); // zoom 0.5 -> height 900
        final v = game.visibleRect;
        expect(v.height, closeTo(900, 1e-6));
        expect(v.width, closeTo(w, 1e-6));
        expect(v.center.dx, closeTo(800, 1e-6));
      }
    },
  );
  testWithGame<WaffleGame>('locked ingredients have no components', makeGame, (
    game,
  ) async {
    await game.ready();
    final ids = <String>{
      ...game.world.children.query<IngredientBin>().map((b) => b.item.id),
      ...game.world.children.query<SauceBottle>().map((b) => b.item.id),
      ...game.world.children.query<DrinkButton>().map((b) => b.item.id),
    };
    expect(ids, {
      'muz', 'cilek', 'damla_cikolata', 'pasta_susu', //
      'cikolata_sos', 'beyaz_cikolata_sos',
      'limonata', 'su', 'cay',
    });
    expect(ids, isNot(contains('kivi')));
    expect(ids, isNot(contains('kahve')));
  });

  testWithGame<WaffleGame>(
    'unlocking an item creates its component (data driven)',
    () => makeGame(unlocked: {...IngredientCatalog.defaultUnlockedIds, 'kivi'}),
    (game) async {
      await game.ready();
      expect(
        game.world.children.query<IngredientBin>().map((b) => b.item.id),
        contains('kivi'),
      );
    },
  );

  testWithGame<WaffleGame>(
    'pause button pauses; time frozen; resume works',
    makeGame,
    (game) async {
      await game.ready();
      await run(game, 2);
      final button = game.world.children.query<PauseButton>().first;
      expect(button.size.x, greaterThanOrEqualTo(GameConfig.minTapTarget));
      expect(button.size.y, greaterThanOrEqualTo(GameConfig.minTapTarget));
      tap(button);
      expect(game.isPaused, isTrue);
      final t0 = game.session.elapsed;
      await run(game, 30);
      expect(game.session.elapsed, t0);
      game.resumeGame();
      await run(game, 1);
      expect(game.session.elapsed, closeTo(t0 + 1, 1e-6));
    },
  );

  testWithGame<WaffleGame>(
    'prep: bins start empty, tap fills, machine cooks, sauces ignored',
    makeGame,
    (game) async {
      await game.ready();
      game.render(Canvas(PictureRecorder())); // empty bins render
      final bins = game.world.children.query<IngredientBin>().toList();
      expect(bins.every((b) => !b.filled), isTrue);
      final muz = one<IngredientBin>(game, (b) => b.item.id == 'muz');
      tap(muz);
      expect(muz.filled, isTrue);
      expect(game.session.binFilled('cilek'), isFalse);
      game.render(Canvas(PictureRecorder()));
      tap(one<SauceBottle>(game, (b) => b.item.id == 'cikolata_sos'));
      tap(one<DrinkButton>(game, (b) => b.item.id == 'su'));
      expect(game.session.board.extras, isEmpty);
      expect(game.session.selectedDrink, isNull);
      tap(game.world.children.query<WaffleMachine>().first);
      expect(game.session.machineStatus, MachineStatus.cooking);
      await run(game, GameConfig.prepDuration + 0.1);
      expect(bins.every((b) => b.filled), isTrue); // auto-filled at 15
    },
  );

  testWithGame<WaffleGame>('machine tap then 4s shows cooked', makeGame, (
    game,
  ) async {
    await game.ready();
    await run(game, GameConfig.prepDuration);
    final machine = game.world.children.query<WaffleMachine>().first;
    tap(machine);
    expect(machine.status, MachineStatus.cooking);
    await run(game, 3.9);
    expect(machine.status, MachineStatus.cooking);
    await run(game, 0.1);
    expect(machine.status, MachineStatus.cooked);
  });

  testWithGame<WaffleGame>(
    'board tap-to-add adds overlay; trash clears',
    makeGame,
    (game) async {
      await game.ready();
      await run(game, GameConfig.prepDuration);
      final machine = game.world.children.query<WaffleMachine>().first;
      tap(machine);
      await run(game, GameConfig.cookDuration);
      tap(machine); // move to board
      expect(game.session.board.hasWaffle, isTrue);

      final muz = one<IngredientBin>(game, (b) => b.item.id == 'muz');
      tap(muz);
      expect(game.board.overlayIds, ['muz']);
      tap(muz); // duplicate ignored (shake)
      expect(game.board.overlayIds, ['muz']);
      tap(one<SauceBottle>(game, (b) => b.item.id == 'cikolata_sos'));
      expect(game.board.overlayIds, ['muz', 'cikolata_sos']);
      tap(one<DrinkButton>(game, (b) => b.item.id == 'su'));
      expect(game.session.selectedDrink, 'su');

      tap(game.world.children.query<TrashButton>().first);
      expect(game.board.overlayIds, isEmpty);
      expect(game.session.board.hasWaffle, isFalse);
      expect(game.session.selectedDrink, isNull);
    },
  );

  testWithGame<WaffleGame>(
    'session end triggers callback once',
    () => WaffleGame(
      random: Random(1),
      loadSprites: false,
      onSessionEnded: (s) => ended++,
    ),
    (game) async {
      await game.ready();
      ended = 0;
      await run(game, 181);
      expect(ended, 1);
    },
  );

  testWithGame<WaffleGame>('renders every state without throwing', makeGame, (
    game,
  ) async {
    await game.ready();
    void draw() => game.render(Canvas(PictureRecorder()));
    draw(); // prep banner
    await run(game, GameConfig.prepDuration + 0.2);
    final machine = game.world.children.query<WaffleMachine>().first;
    tap(machine);
    draw();
    await run(game, GameConfig.cookDuration);
    draw();
    tap(machine);
    for (final s in game.world.children.query<CustomerSlot>()) {
      tap(s.ticket!);
    }
    draw(); // opened tickets
    for (final id in ['muz', 'cilek', 'damla_cikolata', 'pasta_susu']) {
      tap(one<IngredientBin>(game, (b) => b.item.id == id));
    }
    for (final id in ['cikolata_sos', 'beyaz_cikolata_sos']) {
      tap(one<SauceBottle>(game, (b) => b.item.id == id));
    }
    tap(one<DrinkButton>(game, (b) => b.item.id == 'cay'));
    await run(game, 0.5);
    draw();
    await run(game, 10); // ticket urgent (<= 5s left)
    draw();
    await run(game, 170); // ended
    draw();
  });

  group('layout', () {
    test('default tap rects: no overlaps, all >= min size', () {
      final rects = Layout.tapRects(IngredientCatalog.defaultUnlockedIds);
      final e = rects.entries.toList();
      for (var i = 0; i < e.length; i++) {
        expect(
          e[i].value.width,
          greaterThanOrEqualTo(GameConfig.minTapTarget),
          reason: e[i].key,
        );
        expect(
          e[i].value.height,
          greaterThanOrEqualTo(GameConfig.minTapTarget),
          reason: e[i].key,
        );
        for (var j = i + 1; j < e.length; j++) {
          expect(
            e[i].value.overlaps(e[j].value),
            isFalse,
            reason: '${e[i].key} overlaps ${e[j].key}',
          );
        }
      }
    });

    test('3 ticket rects exist, are big and do not overlap anything', () {
      final rects = Layout.tapRects(IngredientCatalog.defaultUnlockedIds);
      for (var i = 0; i < 3; i++) {
        final r = rects['ticket$i']!;
        expect(r.width, greaterThanOrEqualTo(190));
        expect(r.height, greaterThanOrEqualTo(200));
        expect(r.shortestSide, greaterThanOrEqualTo(GameConfig.minTapTarget));
      }
      // customer sprite and ticket text/icon targets
      expect(Layout.customerHeight, greaterThanOrEqualTo(220));
      expect(Layout.ticketTextSize, greaterThanOrEqualTo(22));
      expect(Layout.ticketIconSize, greaterThanOrEqualTo(30));
      // a 5-row order (4 extras + drink) fits the ticket
      expect(
        Layout.ticketHeaderH + 5 * Layout.ticketRowPitch,
        lessThanOrEqualTo(Layout.ticketH),
      );
      // slots are side by side without overlap and inside the band
      for (var i = 0; i < 2; i++) {
        expect(Layout.slotRect(i).overlaps(Layout.slotRect(i + 1)), isFalse);
      }
      expect(
        Layout.ticketRect(0).left,
        greaterThan(
          rects['kahve'] == null
              ? Layout.cayStation.right
              : rects['kahve']!.right,
        ),
      );
      expect(Layout.ticketRect(2).right, lessThan(Layout.drinkRect(0).left));
      expect(Layout.ticketRect(0).top, greaterThanOrEqualTo(0));
      expect(Layout.ticketRect(0).bottom, lessThan(Layout.counterY));
      // the timer pill overlaps no tap target
      for (final e in rects.entries) {
        expect(Layout.timerHud.overlaps(e.value), isFalse, reason: e.key);
      }
    });

    test('prep panel is centered and holds title, number and label', () {
      final p = Layout.prepBanner;
      expect(p.center.dx, Layout.width / 2);
      // compact banner on the wall: never covers the counter (bins/machine)
      expect(p.bottom, lessThan(Layout.counterY));
      for (final e in Layout.tapRects(
        IngredientCatalog.defaultUnlockedIds,
      ).entries) {
        if (e.key.startsWith('ticket')) continue; // no customers in prep
        expect(p.overlaps(e.value), isFalse, reason: e.key);
      }
      for (final n in ['15', '9', '0']) {
        final rects = PrepCountdown.contentRects(p.width, p.height, n);
        final panel = Rect.fromLTWH(0, 0, p.width, p.height);
        for (final r in rects) {
          expect(panel.deflate(12).contains(r.topLeft), isTrue, reason: '$r');
          expect(
            panel.deflate(12).contains(r.bottomRight),
            isTrue,
            reason: '$r',
          );
          expect(r.center.dx, closeTo(p.width / 2, 1e-6));
        }
        for (var i = 0; i < 2; i++) {
          expect(rects[i].bottom, lessThanOrEqualTo(rects[i + 1].top));
        }
      }
    });

    test('everything fits in the 1600x900 frame', () {
      const frame = Rect.fromLTWH(0, 0, Layout.width, Layout.height);
      for (final e in Layout.tapRects(
        IngredientCatalog.defaultUnlockedIds,
      ).entries) {
        expect(
          frame.contains(e.value.topLeft) &&
              frame.contains(e.value.bottomRight),
          isTrue,
          reason: e.key,
        );
      }
    });
  });
}

class _Script implements SpawnPolicy {
  _Script(this.times);
  final List<double> times;
  int i = 0;
  @override
  bool shouldSpawn(SpawnContext ctx) {
    if (i < times.length && ctx.elapsed >= times[i] - 1e-6) {
      i++;
      return true;
    }
    return false;
  }
}

WaffleGame scriptedGame(List<double> times) => WaffleGame(
  loadSprites: false,
  session: GameSession(
    unlockedIds: IngredientCatalog.defaultUnlockedIds,
    random: Random(2),
    spawnPolicy: _Script(times),
  ),
);

void slotsTests() {
  testWithGame<WaffleGame>(
    'three slots show customers with their own tickets',
    () => scriptedGame([15, 16, 17, 60]),
    (game) async {
      await game.ready();
      await run(game, 17.5);
      final slots = game.world.children.query<CustomerSlot>();
      expect(slots, hasLength(3));
      for (final s in slots) {
        expect(s.shown, isNotNull);
        expect(s.shown!.slot, s.index);
      }
      await run(game, 0.1);
      final tickets = game.world.children
          .query<CustomerSlot>()
          .map((s) => s.ticket!)
          .toList();
      expect(tickets, hasLength(3));
      // closed orders cannot be selected; tapping a ticket opens it
      expect(tickets.every((t) => !t.customer.isOpen), isTrue);
      expect(game.session.selectedCustomerId, isNull);
      for (final t in tickets) {
        tap(t);
      }
      expect(tickets.every((t) => t.customer.isOpen), isTrue);
      // oldest (slot 0) is selected; tapping slot 2's ticket selects it
      expect(tickets[0].selected, isTrue);
      expect(tickets[2].selected, isFalse);
      tap(tickets[2]);
      expect(game.session.selectedCustomerId, tickets[2].customer.id);
      expect(tickets[2].selected, isTrue);
      expect(tickets[0].selected, isFalse);
      // ticket rects sit exactly on the layout rects
      for (var i = 0; i < 3; i++) {
        expect(tickets[i].absolutePosition.x, Layout.ticketRect(i).left);
        expect(tickets[i].size.x, Layout.ticketW);
      }
    },
  );

  testWithGame<WaffleGame>(
    'tapping the customer (not the ticket) opens the order',
    () => scriptedGame([15]),
    (game) async {
      await game.ready();
      await run(game, 15.5);
      final slot = game.world.children.query<CustomerSlot>().first;
      expect(slot.shown!.isOpen, isFalse);
      slot.onTapDown(createTapDownEvents(game: game));
      expect(slot.shown!.isOpen, isTrue);
      expect(game.session.selectedCustomerId, slot.shown!.id);
    },
  );

  testWithGame<WaffleGame>(
    'customers keep their slot; new one takes free slot',
    () => scriptedGame([15, 16, 17, 21.2]),
    (game) async {
      await game.ready();
      await run(game, 17.5);
      final slotComps = game.world.children.query<CustomerSlot>().toList();
      final ticket2 = slotComps[2].ticket;
      final cust2 = slotComps[2].shown;
      tap(slotComps[1].ticket!); // open slots 1 and 2 (slot 0 stays closed)
      tap(ticket2!);
      await run(game, 20.5 - game.session.elapsed); // slot 0 never opened
      expect(slotComps[0].shown, isNull);
      expect(slotComps[1].shown, isNotNull);
      expect(slotComps[2].ticket, same(ticket2));
      await run(game, 21.5 - game.session.elapsed); // new one arrived
      expect(slotComps[0].shown, isNotNull); // took the free slot
      expect(slotComps[0].shown!.id, 4);
      expect(slotComps[2].shown, same(cust2));
      expect(slotComps[2].ticket, same(ticket2));
    },
  );

  testWithGame<WaffleGame>(
    'all three tickets turn urgent at <= 5s',
    () => scriptedGame([15, 15.5, 16]),
    (game) async {
      await game.ready();
      await run(game, 16.1);
      final tickets = game.world.children
          .query<CustomerSlot>()
          .map((s) => s.ticket!)
          .toList();
      expect(tickets.every((t) => !t.urgent), isTrue); // closed: never urgent
      tickets.forEach(tap); // opened at 16.1
      await run(game, 10.5); // 4.6s of patience left
      expect(tickets.every((t) => t.urgent), isTrue);
      await run(game, 0.3);
      game.render(Canvas(PictureRecorder()));
      await run(game, 5.0); // all lost
      expect(game.session.stats.lost, 3);
    },
  );
}

int ended = 0;
