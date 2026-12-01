import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/app/progress_store.dart';
import 'package:moba_waffle/audio/audio_service.dart';
import 'package:moba_waffle/domain/models/player_progress.dart';
import 'package:moba_waffle/domain/models/run_stats.dart';
import 'package:moba_waffle/domain/models/settings_state.dart';
import 'package:moba_waffle/game/waffle_game.dart';
import 'package:moba_waffle/l10n/strings_tr.dart';
import 'package:moba_waffle/persistence/save_repository.dart';
import 'package:moba_waffle/screens/game_screen.dart';
import 'package:moba_waffle/screens/main_menu_screen.dart';
import 'package:moba_waffle/screens/market_screen.dart';
import 'package:moba_waffle/screens/results_screen.dart';
import 'package:moba_waffle/screens/settings_panel.dart';
import 'package:moba_waffle/widgets/turkish_flag.dart';
import 'package:shared_preferences/shared_preferences.dart';

void size(WidgetTester t, double w, double h) {
  t.view.physicalSize = Size(w, h);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

RunStats makeStats() {
  final s = RunStats()
    ..generated = 12
    ..correct = 7
    ..incorrect = 2
    ..lost = 3
    ..unfinished = 1;
  s.addOrderCoins(120);
  s.freeze(15);
  return s;
}

WaffleGame gameOf(WidgetTester t) =>
    t.widget<GameWidget<WaffleGame>>(find.byType(GameWidget<WaffleGame>)).game!;

Future<void> pumpMenu(WidgetTester t, ProgressStore store) async {
  size(t, 844, 390);
  await t.pumpWidget(MaterialApp(home: MainMenuScreen(store: store)));
  await t.pump();
}

/// Menu -> Oyna; frames are pumped manually (the game loop never settles).
Future<WaffleGame> startGame(WidgetTester t, ProgressStore store) async {
  await pumpMenu(t, store);
  await t.tap(find.byKey(const Key('playButton')));
  await t.pump(const Duration(milliseconds: 500));
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  final g = gameOf(t);
  return g;
}

void main() {
  group('main menu', () {
    testWidgets('shows Oyna / Market / Ayarlar / coins', (t) async {
      await pumpMenu(t, ProgressStore(initial: PlayerProgress(coins: 321)));
      expect(find.text(Tr.appTitle), findsOneWidget);
      expect(find.text(Tr.play), findsOneWidget);
      expect(find.text(Tr.market), findsOneWidget);
      expect(find.text(Tr.settings), findsOneWidget);
      expect(find.text('321'), findsOneWidget);
      expect(find.byType(TurkishFlag), findsOneWidget);
      expect(find.byType(FlutterLogo), findsOneWidget);
    });

    testWidgets('Market button navigates and Back returns', (t) async {
      await pumpMenu(t, ProgressStore());
      await t.tap(find.text(Tr.market));
      await t.pumpAndSettle();
      expect(find.byType(MarketScreen), findsOneWidget);
      await t.tap(find.text(Tr.back));
      await t.pumpAndSettle();
      expect(find.byType(MainMenuScreen), findsOneWidget);
    });

    testWidgets('Ayarlar dialog: sliders change + persist, no Devam/Ana Menü', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final repo = (await t.runAsync(SaveRepository.open))!;
      late ProgressStore store;
      store = ProgressStore(onChanged: (p) => repo.save(p, store.settings));
      await pumpMenu(t, store);
      await t.tap(find.text(Tr.settings));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('sfxSlider')), findsOneWidget);
      expect(find.byKey(const Key('musicSlider')), findsOneWidget);
      expect(find.text(Tr.resume), findsNothing);
      expect(find.text(Tr.mainMenu), findsNothing);

      await t.tap(find.byKey(const Key('sfxSlider'))); // center -> ~0.5
      await t.pump();
      expect(store.settings.sfxVolume, closeTo(0.5, 0.05));
      await t.drag(find.byKey(const Key('musicSlider')), const Offset(-80, 0));
      await t.pump();
      expect(store.settings.musicVolume, lessThan(0.9));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      final saved = repo.load().settings;
      expect(saved.sfxVolume, closeTo(store.settings.sfxVolume, 1e-9));
      expect(saved.musicVolume, closeTo(store.settings.musicVolume, 1e-9));

      await t.tap(find.byKey(const Key('closeButton')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('sfxSlider')), findsNothing);
    });
  });

  group('results screen', () {
    Future<GlobalKey<NavigatorState>> pumpResults(
      WidgetTester t,
      ProgressStore store,
    ) async {
      size(t, 844, 390);
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(
        MaterialApp(navigatorKey: nav, home: const Text('HOME')),
      );
      nav.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => ResultsScreen(stats: makeStats(), store: store),
        ),
      );
      await t.pumpAndSettle();
      return nav;
    }

    testWidgets('shows every stat and the three buttons', (t) async {
      await pumpResults(t, ProgressStore(initial: PlayerProgress(coins: 500)));
      for (final s in [
        Tr.completedOrders,
        Tr.correctOrders,
        Tr.lostCustomers,
        Tr.incorrectServes,
        Tr.unfinished,
        Tr.earnedThisRun,
        Tr.totalBalance,
        Tr.playAgain,
        Tr.goToMarket,
        Tr.mainMenu,
      ]) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      String txt(String k) => t.widget<Text>(find.byKey(Key(k))).data!;
      expect(txt('stat_completed'), '7');
      expect(txt('stat_correct'), '7');
      expect(txt('stat_lost'), '3');
      expect(txt('stat_incorrect'), '2');
      expect(txt('stat_unfinished'), '1');
      expect(txt('earnedThisRun'), '135');
      expect(txt('totalBalance'), '500');
      expect(
        txt('earnedBreakdown'),
        '${Tr.orderCoins}: 120  +  ${Tr.runBonus}: 15',
      );
    });

    testWidgets('Ana Menü returns to the first route', (t) async {
      await pumpResults(t, ProgressStore());
      await t.tap(find.byKey(const Key('toMenuButton')));
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(find.byType(ResultsScreen), findsNothing);
    });

    testWidgets('Markete Git opens market; Back goes to the menu', (t) async {
      await pumpResults(t, ProgressStore());
      await t.tap(find.byKey(const Key('toMarketButton')));
      await t.pumpAndSettle();
      expect(find.byType(MarketScreen), findsOneWidget);
      await t.tap(find.text(Tr.back));
      await t.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(find.byType(ResultsScreen), findsNothing);
    });

    testWidgets('Tekrar Oyna starts a fresh session', (t) async {
      await pumpResults(t, ProgressStore());
      await t.tap(find.byKey(const Key('playAgainButton')));
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(ResultsScreen), findsNothing);
      final g = gameOf(t);
      expect(g.session.elapsed, lessThan(1));
      expect(g.session.stats.correct, 0);
    });
  });

  group('game screen: pause / lifecycle / end', () {
    testWidgets('pause button freezes the session; Devam resumes', (t) async {
      final store = ProgressStore();
      final g = await startGame(t, store);
      await t.pump(const Duration(milliseconds: 100));
      expect(g.session.elapsed, greaterThan(0));

      g.pauseGame(); // the button itself is covered in waffle_game_test
      await t.pump();
      expect(g.isPaused, isTrue);
      expect(find.text(Tr.resume), findsOneWidget);
      expect(find.text(Tr.mainMenu), findsOneWidget);
      final frozen = g.session.elapsed;
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(g.session.elapsed, frozen);

      await t.tap(find.byKey(const Key('resumeButton')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 100));
      expect(g.isPaused, isFalse);
      expect(find.text(Tr.resume), findsNothing);
      expect(g.session.elapsed, greaterThan(frozen));
    });

    testWidgets('app lifecycle pauses, never auto-resumes', (t) async {
      final g = await startGame(t, ProgressStore());
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      expect(g.isPaused, isTrue);
      expect(find.text(Tr.resume), findsOneWidget);
      final frozen = g.session.elapsed;
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(g.isPaused, isTrue);
      expect(find.text(Tr.resume), findsOneWidget);
      expect(g.session.elapsed, frozen);
    });

    testWidgets('Ana Menü from pause abandons the run: no coins', (t) async {
      final store = ProgressStore(initial: PlayerProgress(coins: 40));
      final g = await startGame(t, store);
      g.pauseGame();
      await t.pump();
      await t.tap(find.byKey(const Key('mainMenuButton')));
      await t.pumpAndSettle();
      expect(find.byType(MainMenuScreen), findsOneWidget);
      expect(find.byType(GameScreen), findsNothing);
      expect(store.coins, 40);
      expect(store.lastRunId, isNull);
    });

    testWidgets('180 s shows results, commits once, game stops', (t) async {
      final store = ProgressStore();
      final g = await startGame(t, store);
      for (var i = 0; i < 1900; i++) {
        g.update(0.1);
      }
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byType(ResultsScreen), findsOneWidget);
      expect(find.byType(GameWidget<WaffleGame>), findsNothing);
      expect(store.lastRunId, isNotNull);
      expect(g.paused, isTrue);
    });
  });

  group('no overflow', () {
    const sizes = [
      Size(667, 375),
      Size(844, 390),
      Size(932, 430),
      Size(1024, 768),
    ];
    for (final sz in sizes) {
      testWidgets('menu, settings, results, market at $sz', (t) async {
        size(t, sz.width, sz.height);
        final store = ProgressStore(initial: PlayerProgress(coins: 99999));
        await t.pumpWidget(MaterialApp(home: MainMenuScreen(store: store)));
        await t.pump();
        expect(t.takeException(), isNull);
        await t.tap(find.text(Tr.settings));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.tap(find.byKey(const Key('closeButton')));
        await t.pumpAndSettle();
        await t.pumpWidget(
          MaterialApp(
            home: ResultsScreen(stats: makeStats(), store: store),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.pumpWidget(MaterialApp(home: MarketScreen(store: store)));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PauseOverlay(
                store: store,
                onResume: () {},
                onMainMenu: () {},
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }
  });

  test('AudioService is a silent stub reading persisted volumes', () async {
    final store = ProgressStore(
      settings: SettingsState(sfxVolume: 0.3, musicVolume: 0.7),
    );
    final a = AudioService(store);
    expect(a.sfxVolume, 0.3);
    expect(a.musicVolume, 0.7);
    await a.playSfx('serve_ok');
    await store.updateSettings(store.settings.copyWith(sfxVolume: 0.1));
    expect(a.sfxVolume, 0.1);
  });

  test('flag: crescent tips and star match the Flag Law construction', () {
    expect(TurkishFlagPainter.tipX, closeTo(0.71125, 1e-6));
    // Star circle starts E = 1/3G from the inner circle's left edge
    // (0.5625G - 0.2G), so its left point is 0.0154G inside the tip line.
    expect(
      TurkishFlagPainter.starCx - TurkishFlagPainter.starR,
      closeTo(0.3625 + 1 / 3, 1e-3),
    );
    expect(TurkishFlagPainter.starCx + TurkishFlagPainter.starR, lessThan(1.5));
    expect(Random(1), isNotNull);
  });
}
