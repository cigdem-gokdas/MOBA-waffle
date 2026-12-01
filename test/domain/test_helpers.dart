import 'dart:math';

import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/session/game_session.dart';

GameSession newSession({int seed = 1}) => GameSession(
      unlockedIds: IngredientCatalog.defaultUnlockedIds,
      random: Random(seed),
    );

/// Ticks [seconds] of session time in [step] increments (default 1/60).
void advance(GameSession s, double seconds, {double step = 1 / 60}) {
  var left = seconds;
  while (left > 1e-9 && s.phase != SessionPhase.ended) {
    final d = left < step ? left : step;
    s.tick(d);
    left -= d;
  }
}

/// Advances to the first customer's arrival (15.0s).
void toService(GameSession s) => advance(s, 15.0);

/// Cooks a waffle and moves it to the board.
void putWaffleOnBoard(GameSession s) {
  s.tapMachine();
  advance(s, 4.0);
  s.tapMachine();
}

/// Prepares exactly the selected customer's order on the board.
void prepareCorrectOrder(GameSession s) {
  final order = s.selectedCustomer!.order;
  putWaffleOnBoard(s);
  for (final e in order.extras) {
    s.tapIngredient(e);
  }
  if (order.drinkId != null) s.tapDrink(order.drinkId!);
}
