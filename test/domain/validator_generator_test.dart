import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/ingredient.dart';
import 'package:moba_waffle/domain/models/order.dart';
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
    test('never yields locked ids; no duplicates; <=2 sauces (2000 seeds)', () {
      final unlocked = IngredientCatalog.defaultUnlockedIds;
      for (var seed = 0; seed < 2000; seed++) {
        final g = OrderGenerator(Random(seed));
        final o = g.generate(
          id: seed,
          unlockedIds: unlocked,
          minExtras: 1,
          maxExtras: 4,
        );
        expect(unlocked.containsAll(o.extras), isTrue, reason: 'seed $seed');
        if (o.drinkId != null) expect(unlocked, contains(o.drinkId));
        expect(o.extras, isNotEmpty);
        final sauces = o.extras
            .where(
              (e) =>
                  IngredientCatalog.byId(e)!.category ==
                  IngredientCategory.sauce,
            )
            .length;
        expect(sauces, lessThanOrEqualTo(GameConfig.maxSaucesPerOrder));
      }
    });

    test('with everything unlocked: sauce cap, extras within range', () {
      final all = {for (final i in IngredientCatalog.all) i.id};
      for (var seed = 0; seed < 500; seed++) {
        final o = OrderGenerator(Random(seed))
            .generate(id: 1, unlockedIds: all, minExtras: 2, maxExtras: 4);
        expect(o.extras.length, inInclusiveRange(2, 4));
        final sauces = o.extras.where((e) => e.endsWith('_sos')).length;
        expect(sauces, lessThanOrEqualTo(2));
      }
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
