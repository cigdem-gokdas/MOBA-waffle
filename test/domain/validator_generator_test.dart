import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/ingredient.dart';
import 'package:moba_waffle/domain/models/order.dart';
import 'package:moba_waffle/domain/session/difficulty_controller.dart';
import 'package:moba_waffle/domain/session/order_generator.dart';
import 'package:moba_waffle/domain/session/order_validator.dart';

void main() {
  group('catalog', () {
    test('has 26 items with unique ids and config prices', () {
      expect(IngredientCatalog.all, hasLength(26));
      expect(IngredientCatalog.all.map((i) => i.id).toSet(), hasLength(26));
      expect(IngredientCatalog.byId('kivi')!.price, GameConfig.prices['kivi']);
      expect(IngredientCatalog.byId('muz')!.price, 0);
      expect(
        IngredientCatalog.byId('muz')!.assetPath,
        'assets/images/fruits/muz.png',
      );
      expect(IngredientCatalog.defaultUnlockedIds, hasLength(9));
    });

    test('unlocked() ignores unknown ids', () {
      final r = IngredientCatalog.unlocked({'muz', 'ghost'});
      expect(r.map((i) => i.id), ['muz']);
      expect(IngredientCatalog.byId('ghost'), isNull);
    });
  });

  group('validator', () {
    final order = Order(id: 1, extras: {'muz', 'cilek'}, drinkId: 'su');
    ValidationResult check(Set<String> extras, String? drink) =>
        OrderValidator.validate(
          order: order,
          boardExtras: extras,
          drinkId: drink,
        );

    test('exact match is correct', () {
      expect(check({'cilek', 'muz'}, 'su').isCorrect, isTrue);
    });
    test('missing extra', () {
      final r = check({'muz'}, 'su');
      expect(r.reasons, {ValidationReason.missing});
      expect(r.missing, {'cilek'});
    });
    test('unrequested extra', () {
      final r = check({'muz', 'cilek', 'pasta_susu'}, 'su');
      expect(r.reasons, {ValidationReason.extra});
    });
    test('wrong drink / missing drink', () {
      expect(check({'muz', 'cilek'}, 'limonata').reasons, {
        ValidationReason.wrongDrink,
      });
      expect(check({'muz', 'cilek'}, null).reasons, {
        ValidationReason.wrongDrink,
      });
    });
    test('unrequested drink is wrong; null == null ok', () {
      final noDrink = Order(id: 2, extras: {'muz'});
      expect(
        OrderValidator.validate(
          order: noDrink,
          boardExtras: {'muz'},
          drinkId: 'su',
        ).reasons,
        {ValidationReason.wrongDrink},
      );
      expect(
        OrderValidator.validate(
          order: noDrink,
          boardExtras: {'muz'},
          drinkId: null,
        ).isCorrect,
        isTrue,
      );
    });
  });

  group('generator', () {
    final all = {for (final i in IngredientCatalog.all) i.id};
    IngredientCategory cat(String id) => IngredientCatalog.byId(id)!.category;
    int count(Order o, IngredientCategory c) =>
        o.extras.where((e) => cat(e) == c).length;

    // (perf, band min, band max) as served by the DifficultyController
    final bands = [
      for (final p in [0.1, 0.5, 0.9])
        (
          p,
          DifficultyController(initial: p).complexityRange().min,
          DifficultyController(initial: p).complexityRange().max,
        ),
    ];

    for (final entry in {
      'default unlocks': IngredientCatalog.defaultUnlockedIds,
      'all unlocked': all,
    }.entries) {
      test('${entry.key}: >=1 fruit/sauce/topping, <=2 each, unique, in band '
          '(3000 seeds per band)', () {
        final unlocked = entry.value;
        for (final (perf, lo, hi) in bands) {
          for (var seed = 0; seed < 3000; seed++) {
            final o = OrderGenerator(Random(seed)).generate(
              id: seed,
              unlockedIds: unlocked,
              minExtras: lo,
              maxExtras: hi,
            );
            final why = 'perf $perf seed $seed ${o.extras}';
            expect(unlocked.containsAll(o.extras), isTrue, reason: why);
            if (o.drinkId != null) {
              expect(unlocked, contains(o.drinkId), reason: why);
              expect(cat(o.drinkId!), IngredientCategory.drink);
            }
            for (final c in [
              IngredientCategory.fruit,
              IngredientCategory.topping,
              IngredientCategory.sauce,
            ]) {
              expect(count(o, c), inInclusiveRange(1, 2), reason: why);
            }
            expect(
              count(o, IngredientCategory.fruit),
              lessThanOrEqualTo(GameConfig.maxFruitsPerOrder),
            );
            expect(
              count(o, IngredientCategory.topping),
              lessThanOrEqualTo(GameConfig.maxToppingsPerOrder),
            );
            expect(
              count(o, IngredientCategory.sauce),
              lessThanOrEqualTo(GameConfig.maxSaucesPerOrder),
            );
            expect(o.extras.length, inInclusiveRange(lo, hi), reason: why);
          }
        }
      });
    }

    test('every band size is actually reachable', () {
      for (final (_, lo, hi) in bands) {
        final seen = <int>{};
        for (var seed = 0; seed < 500; seed++) {
          seen.add(
            OrderGenerator(Random(seed))
                .generate(id: 1, unlockedIds: all, minExtras: lo, maxExtras: hi)
                .extras
                .length,
          );
        }
        expect(seen, {for (var n = lo; n <= hi; n++) n});
      }
    });

    test('drink frequency over 5000 orders is 82-88% (one drink max)', () {
      final rng = Random(2024);
      final g = OrderGenerator(rng);
      var drinks = 0;
      for (var n = 0; n < 5000; n++) {
        final o = g.generate(
          id: n,
          unlockedIds: all,
          minExtras: 3,
          maxExtras: 5,
        );
        if (o.drinkId != null) drinks++;
      }
      final rate = drinks / 5000;
      // ignore: avoid_print
      print('measured drink rate over 5000 orders: $rate');
      expect(rate, inInclusiveRange(0.82, 0.88));
    });

    test('missing categories are skipped, not thrown on', () {
      // only a fruit + a sauce unlocked: no topping minimum
      final o = OrderGenerator(Random(1)).generate(
        id: 1,
        unlockedIds: {'muz', 'cikolata_sos', 'su'},
        minExtras: 3,
        maxExtras: 5,
      );
      expect(o.extras, {'muz', 'cikolata_sos'});
    });

    test('clamps extras to availability; drink rate roughly drinkChance', () {
      final few = {'muz', 'su'};
      var drinks = 0;
      for (var seed = 0; seed < 1000; seed++) {
        final o = OrderGenerator(Random(seed))
            .generate(id: 1, unlockedIds: few, minExtras: 3, maxExtras: 4);
        expect(o.extras, {'muz'});
        if (o.drinkId != null) {
          expect(o.drinkId, 'su');
          drinks++;
        }
      }
      expect(drinks / 1000, closeTo(GameConfig.drinkChance, 0.06));
    });

    test('no drinks unlocked -> no drink', () {
      final o = OrderGenerator(Random(1))
          .generate(id: 1, unlockedIds: {'muz'}, minExtras: 1, maxExtras: 2);
      expect(o.drinkId, isNull);
    });
  });
}
