import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/domain/models/run_stats.dart';
import 'package:moba_waffle/domain/session/game_session.dart';
import 'package:moba_waffle/domain/session/reward_calculator.dart';

import 'test_helpers.dart';

void main() {
  group('RewardCalculator.orderReward', () {
    test('formula examples', () {
      // base 10 + 2/item + round(10 * remaining / 15)
      expect(
        RewardCalculator.orderReward(itemCount: 0, remainingPatience: 0),
        10,
      );
      expect(
        RewardCalculator.orderReward(itemCount: 1, remainingPatience: 15),
        22,
      );
      expect(
        RewardCalculator.orderReward(itemCount: 3, remainingPatience: 7.5),
        21,
      );
      // 10 * 5.625 / 15 = 3.75 -> 4
      expect(
        RewardCalculator.orderReward(itemCount: 2, remainingPatience: 5.625),
        18,
      );
      // max: 4 extras + drink, full patience
      expect(
        RewardCalculator.orderReward(itemCount: 5, remainingPatience: 15),
        30,
      );
    });

    test('speed bonus rounds half up and is monotonic', () {
      // 10 * 0.75 / 15 = 0.5 -> 1
      expect(
        RewardCalculator.orderReward(itemCount: 0, remainingPatience: 0.75),
        11,
      );
      var prev = -1;
      for (var t = 0.0; t <= GameConfig.patienceDuration; t += 0.25) {
        final r = RewardCalculator.orderReward(
          itemCount: 2,
          remainingPatience: t,
        );
        expect(r, greaterThanOrEqualTo(prev));
        prev = r;
      }
    });

    test('out-of-range inputs never go negative or exceed max', () {
      expect(
        RewardCalculator.orderReward(itemCount: -3, remainingPatience: -5),
        10,
      );
      expect(
        RewardCalculator.orderReward(itemCount: 5, remainingPatience: 999),
        30,
      );
    });
  });

  group('RewardCalculator.runBonus', () {
    test('formula and floor at zero', () {
      expect(RewardCalculator.runBonus(correct: 10, lost: 0), 50);
      expect(RewardCalculator.runBonus(correct: 10, lost: 2), 34);
      expect(RewardCalculator.runBonus(correct: 1, lost: 5), 0);
      expect(RewardCalculator.runBonus(correct: 0, lost: 100), 0);
    });
  });

  group('session rewards', () {
    test('correct serve pays once; stats expose order coins', () {
      final s = newSession();
      toService(s);
      final order = s.selectedCustomer!.order;
      prepareCorrectOrder(s);
      final remaining = s.selectedCustomer!.remainingPatience(s.elapsed);
      expect(s.serve().name, 'servedCorrect');
      final expected = RewardCalculator.orderReward(
        itemCount: order.itemCount,
        remainingPatience: remaining,
      );
      expect(s.stats.orderCoins, expected);
      expect(s.stats.coinsEarned, expected);
      expect(order.rewarded, isTrue);
      // A second serve attempt cannot pay again.
      expect(s.serve().name, isNot('servedCorrect'));
      expect(s.stats.orderCoins, expected);
      final ev = s.drainEvents().whereType<CustomerServed>().single;
      expect(ev.reward, expected);
    });

    test('incorrect serve awards nothing', () {
      final s = newSession();
      toService(s);
      putWaffleOnBoard(s);
      // an extra that is certainly not in the order
      final order = s.selectedCustomer!.order;
      final wrong = [
        'muz',
        'cilek',
        'damla_cikolata',
        'pasta_susu',
      ].firstWhere((e) => !order.extras.contains(e));
      s.tapIngredient(wrong);
      expect(s.serve().name, 'servedIncorrect');
      expect(s.stats.orderCoins, 0);
      expect(s.stats.incorrect, 1);
    });

    test('lost and unfinished orders award nothing; bonus never negative', () {
      final s = newSession();
      advance(s, 15 + 25); // first customer times out, nothing served
      expect(s.stats.lost, greaterThan(0));
      expect(s.stats.orderCoins, 0);
      advance(s, 200);
      expect(s.phase, SessionPhase.ended);
      expect(s.stats.runBonus, 0);
      expect(s.stats.totalCoins, 0);
      expect(s.stats.isFrozen, isTrue);
    });

    test('run bonus applied once at end; stats frozen afterwards', () {
      final s = newSession();
      toService(s);
      prepareCorrectOrder(s);
      s.serve();
      final order = s.stats.orderCoins;
      advance(s, 200);
      expect(s.phase, SessionPhase.ended);
      expect(
        s.stats.runBonus,
        RewardCalculator.runBonus(correct: s.stats.correct, lost: s.stats.lost),
      );
      final total = s.stats.totalCoins;
      expect(total, order + s.stats.runBonus);
      // Late commands and ticks cannot change anything.
      s.tick(1);
      expect(s.tapMachine().name, 'notInService');
      expect(s.serve().name, 'notInService');
      expect(s.stats.totalCoins, total);
      expect(s.stats.addOrderCoins(50), isFalse);
      s.stats.freeze(999);
      expect(s.stats.totalCoins, total);
      expect(s.drainEvents().whereType<SessionEnded>().length, 1);
    });

    test('stats expose all section 6.1 values', () {
      final s = newSession();
      toService(s);
      prepareCorrectOrder(s);
      s.serve();
      final RunStats st = s.stats;
      expect(st.generated, greaterThan(0));
      expect(st.correct, 1);
      expect(st.averageRemainingPatience, greaterThan(0));
      expect(st.incorrect, 0);
      expect(st.lost, 0);
      expect(st.unfinished, 0);
    });
  });
}
