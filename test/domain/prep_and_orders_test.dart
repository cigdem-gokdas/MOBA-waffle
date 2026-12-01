import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/domain/models/customer_state.dart';
import 'package:moba_waffle/domain/session/game_session.dart';

import 'test_helpers.dart';

void main() {
  group('config', () {
    test('order open window 5s, patience 15s', () {
      expect(GameConfig.orderOpenWindow, 5.0);
      expect(GameConfig.patienceDuration, 15.0);
    });
  });

  group('prep bins', () {
    test('start empty; only unlocked bins exist', () {
      final s = newSession();
      expect(s.binIds.toSet(), {
        'muz',
        'cilek',
        'damla_cikolata',
        'pasta_susu',
      });
      expect(s.binIds.every((id) => !s.binFilled(id)), isTrue);
      expect(s.binFilled('kivi'), isFalse);
    });

    test('one tap fills a bin, once; it never empties again', () {
      final s = newSession();
      expect(s.fillBin('muz'), CommandResult.accepted);
      expect(s.binFilled('muz'), isTrue);
      expect(s.binFilled('cilek'), isFalse);
      expect(s.fillBin('muz'), CommandResult.alreadyFilled);
      expect(s.fillBin('kivi'), CommandResult.locked);
      expect(s.fillBin('nope'), CommandResult.unknownIngredient);
      expect(s.fillBin('cikolata_sos'), CommandResult.wrongCategory);
      expect(s.fillBin('su'), CommandResult.wrongCategory);
      advance(s, 60);
      expect(s.binFilled('muz'), isTrue);
    });

    test('still-empty bins auto-fill at exactly 15.0, not before', () {
      for (final step in [0.1, 1 / 60]) {
        final s = newSession();
        s.fillBin('muz');
        advance(s, 14.9, step: step);
        expect(s.binFilled('cilek'), isFalse, reason: 'step $step');
        advance(s, 0.2, step: step);
        expect(s.binIds.every(s.binFilled), isTrue, reason: 'step $step');
      }
    });

    test('filling is impossible after prep', () {
      final s = newSession();
      toService(s);
      expect(s.fillBin('muz'), CommandResult.notInPrep);
    });

    test('cooking and moving to board work in prep; nothing else does', () {
      final s = newSession();
      s.fillBin('muz');
      expect(s.tapMachine(), CommandResult.accepted);
      advance(s, 4.0);
      expect(s.machineStatus, MachineStatus.cooked);
      expect(s.tapMachine(), CommandResult.accepted);
      expect(s.board.hasWaffle, isTrue);
      expect(s.phase, SessionPhase.prep);
      expect(s.tapIngredient('muz'), CommandResult.notInService);
      expect(s.tapIngredient('cikolata_sos'), CommandResult.notInService);
      expect(s.tapDrink('su'), CommandResult.notInService);
      expect(s.trash(), CommandResult.notInService);
      expect(s.serve(), CommandResult.notInService);
      expect(s.board.extras, isEmpty);
      // the waffle waits on the board into service
      advance(s, 11.0);
      expect(s.phase, SessionPhase.service);
      expect(s.board.hasWaffle, isTrue);
      expect(s.tapIngredient('muz'), CommandResult.accepted);
    });

    test('after prep every bin is filled and ingredients can be added', () {
      final s = newSession();
      toService(s);
      putWaffleOnBoard(s);
      for (final id in s.binIds) {
        expect(s.binFilled(id), isTrue);
        expect(s.tapIngredient(id), CommandResult.accepted);
      }
    });
  });

  group('opening group', () {
    test('three customers enter together at exactly 15.0', () {
      for (final step in [0.1, 1 / 60, 0.05]) {
        final s = newSession(seed: 9);
        advance(s, 14.9, step: step, autoOpen: false);
        expect(s.customers, isEmpty, reason: 'step $step');
        advance(s, 0.2, step: step, autoOpen: false);
        expect(s.customers, hasLength(3), reason: 'step $step');
        for (final c in s.customers) {
          expect(c.orderPlacedAt, closeTo(15.0, step + 1e-6));
          expect(c.isOpen, isFalse);
        }
        expect(s.customers.map((c) => c.slot), [0, 1, 2]);
        expect(s.stats.generated, 3);
      }
    });

    test('later arrivals never exceed the cap of 3', () {
      final s = newSession(seed: 4);
      var i = 0;
      while (s.phase != SessionPhase.ended) {
        s.tick(0.033);
        if (i++ % 40 == 0) openAll(s);
        expect(s.customers.length, lessThanOrEqualTo(3));
      }
    });
  });

  group('order opening', () {
    test('unopened customer leaves at arrival + 5s and counts lost once', () {
      final s = newSession();
      advance(s, 15.0, autoOpen: false);
      final c = s.customers.first;
      final arrived = c.orderPlacedAt;
      advance(s, 4.9, autoOpen: false);
      expect(c.status, CustomerStatus.waiting);
      expect(c.remainingOpenWindow(s.elapsed), greaterThan(0));
      advance(s, 0.2, autoOpen: false);
      expect(c.status, CustomerStatus.lost);
      expect(s.elapsed - arrived, greaterThanOrEqualTo(5.0 - 1e-6));
      expect(s.stats.lost, 3);
      advance(s, 3, autoOpen: false);
      expect(s.stats.lost, 3); // not counted again
      final events = s.drainEvents().whereType<CustomerLost>();
      expect(events.where((e) => e.customerId == c.id), hasLength(1));
      expect(s.openOrder(c.id), CommandResult.noSuchCustomer);
    });

    test('opening starts patience at that moment: 15s from opening', () {
      final s = newSession();
      advance(s, 15.0, autoOpen: false);
      final c = s.customers.first;
      advance(s, 3.0, autoOpen: false);
      expect(s.openOrder(c.id), CommandResult.accepted);
      final openedAt = c.orderOpenedAt!;
      expect(openedAt, closeTo(18.0, 0.02));
      expect(c.remainingPatience(s.elapsed), closeTo(15.0, 1e-9));
      // later taps do not restart it
      advance(s, 5.0, autoOpen: false);
      expect(s.openOrder(c.id), CommandResult.accepted);
      expect(c.orderOpenedAt, openedAt);
      advance(s, 9.8, autoOpen: false); // 14.8s after opening
      expect(c.status, CustomerStatus.waiting);
      advance(s, 0.4, autoOpen: false);
      expect(c.status, CustomerStatus.lost);
      expect(s.elapsed - openedAt, greaterThanOrEqualTo(15.0 - 1e-6));
      // the other two (unopened) were lost at 20 already, plus later arrivals
      expect(s.stats.lost, greaterThanOrEqualTo(3));
    });

    test('opening is only possible in service', () {
      final s = newSession();
      expect(s.openOrder(1), CommandResult.notInService);
    });

    test('serving an unopened order is impossible', () {
      final s = newSession();
      advance(s, 15.0, autoOpen: false);
      final c = s.customers.first;
      expect(s.selectCustomer(c.id), CommandResult.orderNotOpen);
      expect(s.selectedCustomerId, isNull);
      expect(s.selectedCustomer, isNull);
      s.tapMachine();
      advance(s, 4.0, autoOpen: false); // 19.0: still within the 5s window
      s.tapMachine();
      expect(s.board.hasWaffle, isTrue);
      expect(s.serve(), CommandResult.noCustomerSelected);
      expect(s.stats.incorrect, 0);
      expect(s.board.hasWaffle, isTrue);
    });

    test('selection skips unopened customers; oldest opened is picked', () {
      final s = newSession();
      advance(s, 15.0, autoOpen: false);
      expect(s.selectedCustomerId, isNull);
      final [first, second, third] = s.customers;
      s.openOrder(third.id);
      expect(s.selectedCustomerId, third.id);
      s.openOrder(first.id); // explicit/current choice is kept
      expect(s.selectedCustomerId, third.id);
      expect(s.openCustomers.map((c) => c.id), [first.id, third.id]);
      expect(second.isOpen, isFalse);
      // when the selected one leaves, the oldest opened is picked, never the
      // unopened second customer
      advance(s, 2.0, autoOpen: false); // 17: second unopened still waiting
      s.trash();
      prepareCorrectOrder(s);
      expect(s.serve(), CommandResult.servedCorrect);
      expect(s.selectedCustomerId, first.id);
    });

    test('speed bonus and difficulty use the 15s patience', () {
      final s = newSession();
      toService(s);
      final c = s.customers.first;
      var reward = 0;
      prepareCorrectOrder(s); // 4s pass
      expect(c.remainingPatience(s.elapsed), closeTo(11.0, 0.05));
      expect(s.serve(), CommandResult.servedCorrect);
      for (final e in s.drainEvents().whereType<CustomerServed>()) {
        reward = e.reward;
      }
      // base 10 + 2/item + round(10 * ~11/15 = ~7.3) = +7
      expect(reward, 10 + 2 * c.order.itemCount + 7);
    });
  });
}
