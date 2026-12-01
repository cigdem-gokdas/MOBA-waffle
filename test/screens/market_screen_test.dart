import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/app/progress_store.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/domain/models/ingredient.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/player_progress.dart';
import 'package:moba_waffle/l10n/strings_tr.dart';
import 'package:moba_waffle/main.dart';
import 'package:moba_waffle/screens/market_screen.dart';

Future<void> _open(
  WidgetTester t,
  ProgressStore store, {
  Size size = const Size(844, 390),
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: MarketScreen(store: store)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('fruit tab lists only non-default items with prices', (t) async {
    await _open(t, ProgressStore(initial: PlayerProgress(coins: 1000)));
    expect(find.byKey(const Key('card_kivi')), findsOneWidget);
    expect(find.byKey(const Key('card_yaban_mersini')), findsOneWidget);
    expect(find.byKey(const Key('card_muz')), findsNothing);
    expect(find.text('${GameConfig.prices['kivi']}'), findsOneWidget);
    expect(find.text('1000 ${Tr.currencyName}'), findsOneWidget);
  });

  testWidgets('three states: purchased, affordable, not affordable', (t) async {
    // kivi owned, yaban_mersini (200) affordable, others cost more.
    final store = ProgressStore(
      initial: PlayerProgress(coins: 200, unlockedIds: {'kivi'}),
    );
    await _open(t, store);
    expect(find.byKey(const Key('owned_kivi')), findsOneWidget);
    expect(find.byKey(const Key('buy_kivi')), findsNothing);
    expect(find.text(Tr.purchased), findsOneWidget);
    expect(find.text(Tr.insufficientBalance), findsNothing);
    final buy = t.widget<FilledButton>(
      find.byKey(const Key('buy_yaban_mersini')),
    );
    expect(buy.onPressed, isNotNull);
    await t.tap(find.text(Tr.catToppings));
    await t.pumpAndSettle();
    final lotus = t.widget<FilledButton>(find.byKey(const Key('buy_bonibon')));
    expect(lotus.onPressed, isNull);
    expect(find.text(Tr.insufficientBalance), findsWidgets);
  });

  testWidgets('affordable enabled, unaffordable disabled with message', (
    t,
  ) async {
    final store = ProgressStore(initial: PlayerProgress(coins: 200));
    await _open(t, store);
    final cheap = t.widget<FilledButton>(
      find.byKey(const Key('buy_kivi')),
    ); // 150
    final dear = t.widget<FilledButton>(
      find.byKey(const Key('buy_yaban_mersini')),
    ); // 200 -> affordable
    expect(cheap.onPressed, isNotNull);
    expect(dear.onPressed, isNotNull);
    await t.tap(find.text(Tr.catToppings));
    await t.pumpAndSettle();
    final lotus = t.widget<FilledButton>(find.byKey(const Key('buy_bonibon')));
    expect(lotus.onPressed, isNull);
    expect(find.text(Tr.insufficientBalance), findsWidgets);
  });

  testWidgets('tapping a disabled buy button does nothing', (t) async {
    final store = ProgressStore(initial: PlayerProgress(coins: 10));
    await _open(t, store);
    await t.tap(find.byKey(const Key('buy_kivi')), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(store.coins, 10);
  });

  testWidgets('tab switching shows each category', (t) async {
    await _open(t, ProgressStore(initial: PlayerProgress(coins: 1000)));
    for (final (tab, id) in [
      (Tr.catToppings, 'bonibon'),
      (Tr.catSauces, 'karamel_sos'),
      (Tr.catDrinks, 'kahve'),
      (Tr.catFruits, 'kivi'),
    ]) {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
      expect(find.byKey(Key('card_$id')), findsOneWidget, reason: tab);
    }
  });

  testWidgets('every tab lists exactly its non-default catalog items', (
    t,
  ) async {
    await _open(
      t,
      ProgressStore(initial: PlayerProgress(coins: 1000)),
      size: const Size(1600, 1200),
    );
    for (final (tab, cat) in [
      (Tr.catFruits, IngredientCategory.fruit),
      (Tr.catToppings, IngredientCategory.topping),
      (Tr.catSauces, IngredientCategory.sauce),
      (Tr.catDrinks, IngredientCategory.drink),
    ]) {
      await t.tap(find.text(tab));
      await t.pumpAndSettle();
      final expected = IngredientCatalog.byCategory(cat)
          .where((i) => !i.defaultUnlocked)
          .map((i) => i.id);
      for (final id in expected) {
        expect(find.byKey(Key('card_$id')), findsOneWidget, reason: id);
      }
      final shown = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('card_'),
      );
      expect(shown, findsNWidgets(expected.length), reason: tab);
    }
  });

  testWidgets('confirm dialog then purchase deducts once + snackbar', (
    t,
  ) async {
    final store = ProgressStore(initial: PlayerProgress(coins: 1000));
    await _open(t, store);
    await t.tap(find.byKey(const Key('buy_kivi')));
    await t.pumpAndSettle();
    expect(find.text(Tr.purchaseConfirmFor('Kivi', 150)), findsOneWidget);
    // rapid double tap on the confirm button
    final confirm = find.byKey(const Key('confirm_buy'));
    await t.tap(confirm);
    await t.tap(confirm, warnIfMissed: false);
    await t.pumpAndSettle();
    expect(store.coins, 1000 - 150);
    expect(store.unlockedIds, contains('kivi'));
    expect(find.text(Tr.purchaseSuccess('Kivi')), findsOneWidget);
    expect(find.byKey(const Key('owned_kivi')), findsOneWidget);
    expect(find.text('850 ${Tr.currencyName}'), findsOneWidget);
    // still on the market screen (double tap did not pop the route)
    expect(find.text(Tr.market), findsOneWidget);
  });

  testWidgets('cancel keeps coins and item locked', (t) async {
    final store = ProgressStore(initial: PlayerProgress(coins: 1000));
    await _open(t, store);
    await t.tap(find.byKey(const Key('buy_kivi')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('confirm_cancel')));
    await t.pumpAndSettle();
    expect(store.coins, 1000);
    expect(store.unlockedIds, isNot(contains('kivi')));
  });

  testWidgets('no overflow on a short landscape phone, grid scrolls', (
    t,
  ) async {
    await _open(
      t,
      ProgressStore(initial: PlayerProgress(coins: 1000)),
      size: const Size(667, 375),
    );
    await t.tap(find.text(Tr.catToppings));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.drag(find.byType(GridView).first, const Offset(0, -400));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    // buttons keep a >= 48dp touch height
    final box = t.getSize(find.byKey(const Key('buy_antep_parca')));
    expect(box.height, greaterThanOrEqualTo(48));
  });

  testWidgets('home -> market -> back', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MobaWaffleApp(store: ProgressStore()));
    await t.tap(find.text(Tr.market));
    await t.pumpAndSettle();
    expect(find.byType(MarketScreen), findsOneWidget);
    await t.tap(find.text(Tr.back));
    await t.pumpAndSettle();
    expect(find.byType(MarketScreen), findsNothing);
    expect(find.text(Tr.appTitle), findsOneWidget);
  });
}
