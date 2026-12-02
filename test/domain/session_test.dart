import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/domain/models/customer_state.dart';
import 'package:moba_waffle/domain/session/game_session.dart';

import 'test_helpers.dart';

void main() {
  group('time and phases', () {
    test('ends exactly at 180 with 1/60 steps', () {
      final s = newSession();
      var ticks = 0;
      while (s.phase != SessionPhase.ended) {
        s.tick(1 / 60);
        ticks++;
        expect(ticks, lessThan(10900));
      }
      expect(s.elapsed, 180.0);
      expect(ticks, inInclusiveRange(10799, 10801));
    });

    test('ends exactly at 180 with uneven steps', () {
      final s = newSession();
      final steps = [0.016, 0.033, 0.1, 0.07, 0.05, 0.0123];
      var i = 0;
      while (s.phase != SessionPhase.ended) {
        s.tick(steps[i++ % steps.length]);
      }
      expect(s.elapsed, 180.0);
    });

    test('dt is clamped to maxFrameDt', () {
      final s = newSession()..tick(5.0);
      expect(s.elapsed, GameConfig.maxFrameDt);
    });

    test('prep until 15, no customer before 15', () {
      final s = newSession();
      advance(s, 14.9);
      expect(s.phase, SessionPhase.prep);
      expect(s.customers, isEmpty);
      advance(s, 0.1);
      expect(s.phase, SessionPhase.service);
      expect(s.customers, hasLength(3));
      expect(s.customers.first.orderPlacedAt, closeTo(15.0, 0.02));
    });

    test('no state change after the end; unfinished counted once', () {
      final s = newSession();
      toService(s);
      advance(s, 165); // customer is lost at 35, then respawns, etc.
      expect(s.phase, SessionPhase.ended);
      final stats = s.stats;
      final snapshot = [stats.generated, stats.lost, stats.unfinished];
      final events = s.drainEvents().whereType<SessionEnded>();
      expect(events, hasLength(1));
      s.tick(0.1);
      s.tick(0.1);
      expect([stats.generated, stats.lost, stats.unfinished], snapshot);
      expect(s.drainEvents(), isEmpty);
      expect(s.elapsed, 180.0);
      expect(s.tapMachine(), CommandResult.notInService);
    });

    test('waiting customers at 180 are unfinished, not lost', () {
      final s = newSession();
      toService(s);
      advance(s, 20); // first lost at 35, new one spawns at 36
      advance(s, 145 - 0.0); // runs to the end
      expect(s.phase, SessionPhase.ended);
      expect(s.stats.unfinished + s.stats.lost, s.stats.generated);
      for (final c in s.customers) {
        expect(c.status, CustomerStatus.unfinished);
      }
    });
  });

  group('patience', () {
    test('starts at order opening and is lost at exactly 15s, once', () {
      final s = newSession();
      toService(s);
      final c = s.customers.first;
      final placed = c.orderOpenedAt!;
      advance(s, 14.9);
      expect(s.customers, contains(c));
      expect(c.remainingPatience(s.elapsed), greaterThan(0));
      advance(s, 0.2);
      expect(s.stats.lost, 3); // the whole opening group, once each
      expect(c.status, CustomerStatus.lost);
      expect(s.customers, isNot(contains(c)));
      expect(s.elapsed - placed, greaterThanOrEqualTo(15.0 - 1e-6));
      s.tick(0.05);
      expect(s.stats.lost, 3);
      final lostEvents = s.drainEvents().whereType<CustomerLost>();
      expect(lostEvents.where((e) => e.customerId == c.id), hasLength(1));
    });

    test('after the opening group the next customer waits for a free slot', () {
      final s = newSession();
      toService(s);
      expect(s.customers, hasLength(3));
      expect(s.customers.map((c) => c.slot), [0, 1, 2]);
      advance(s, 14.9); // 29.9: schedule is long due but all slots are taken
      expect(s.customers, hasLength(3));
      expect(s.stats.generated, 3);
      advance(s, 0.2); // opening group leaves at 30.0
      expect(s.customers, isEmpty);
      advance(s, 0.7); // 30.8: still within the 1s delay
      expect(s.customers, isEmpty);
      advance(s, 0.3); // 31.1
      expect(s.customers, hasLength(1));
      expect(s.customers.single.id, 4);
      expect(s.customers.single.slot, 0);
    });
  });

  group('machine', () {
    test('cooks exactly 4.0s', () {
      final s = newSession();
      toService(s);
      expect(s.tapMachine(), CommandResult.accepted);
      advance(s, 3.99);
      expect(s.machineStatus, MachineStatus.cooking);
      expect(s.tapMachine(), CommandResult.machineBusy);
      advance(s, 0.01);
      expect(s.machineStatus, MachineStatus.cooked);
    });

    test('cooking can start while the board holds a waffle', () {
      final s = newSession();
      toService(s);
      putWaffleOnBoard(s);
      s.tapIngredient('muz');
      expect(s.tapMachine(), CommandResult.accepted);
      advance(s, 3.99);
      expect(s.machineStatus, MachineStatus.cooking);
      advance(s, 0.01);
      expect(s.machineStatus, MachineStatus.cooked);
      expect(s.board.hasWaffle, isTrue);
      expect(s.board.extras, {'muz'});
    });

    test('cooked machine + busy board: rejected, nothing changes', () {
      final s = newSession();
      toService(s);
      putWaffleOnBoard(s);
      s.tapIngredient('muz');
      s.tapMachine();
      advance(s, 4.0);
      expect(s.tapMachine(), CommandResult.boardOccupied);
      expect(s.machineStatus, MachineStatus.cooked);
      expect(s.board.extras, {'muz'});
      advance(s, 30);
      expect(s.machineStatus, MachineStatus.cooked);
    });

    for (final how in ['serve correct', 'serve incorrect', 'trash']) {
      test('waiting waffle moves to board after $how', () {
        final s = newSession();
        toService(s);
        s.selectCustomer(s.customers.first.id);
        if (how == 'serve correct') {
          prepareCorrectOrder(s);
        } else {
          putWaffleOnBoard(s);
          if (how == 'serve incorrect') s.tapIngredient('muz');
        }
        s.tapMachine();
        advance(s, 4.0);
        expect(s.machineStatus, MachineStatus.cooked);
        if (how == 'trash') {
          s.trash();
        } else {
          s.serve();
        }
        expect(s.board.hasWaffle, isFalse);
        expect(s.machineStatus, MachineStatus.cooked); // untouched
        expect(s.tapMachine(), CommandResult.accepted);
        expect(s.board.hasWaffle, isTrue);
        expect(s.board.extras, isEmpty);
        expect(s.machineStatus, MachineStatus.empty);
      });
    }

    test('machine works during prep; cooked waffle can be moved to board', () {
      final s = newSession();
      expect(s.tapMachine(), CommandResult.accepted);
      advance(s, 4.0);
      expect(s.machineStatus, MachineStatus.cooked);
      expect(s.tapMachine(), CommandResult.accepted);
      expect(s.board.hasWaffle, isTrue);
      expect(s.phase, SessionPhase.prep);
    });
  });

  group('ingredients and drinks', () {
    test('rejected before waffle on board', () {
      final s = newSession();
      toService(s);
      expect(s.tapIngredient('muz'), CommandResult.noWaffleOnBoard);
      expect(s.board.extras, isEmpty);
    });

    test('rejected during prep and after end', () {
      final s = newSession();
      expect(s.tapIngredient('muz'), CommandResult.notInService);
      expect(s.tapDrink('su'), CommandResult.notInService);
      expect(s.trash(), CommandResult.notInService);
      expect(s.serve(), CommandResult.notInService);
      advance(s, 180);
      expect(s.tapIngredient('muz'), CommandResult.notInService);
      expect(s.tapDrink('su'), CommandResult.notInService);
    });

    test(
      'duplicate rejected; locked, unknown and drink-as-ingredient rejected',
      () {
        final s = newSession();
        toService(s);
        putWaffleOnBoard(s);
        expect(s.tapIngredient('muz'), CommandResult.accepted);
        expect(s.tapIngredient('muz'), CommandResult.alreadyAdded);
        expect(s.board.extras, {'muz'});
        expect(s.tapIngredient('kivi'), CommandResult.locked);
        expect(s.tapIngredient('nope'), CommandResult.unknownIngredient);
        expect(s.tapIngredient('su'), CommandResult.wrongCategory);
        expect(s.tapDrink('kahve'), CommandResult.locked);
        expect(s.tapDrink('muz'), CommandResult.wrongCategory);
      },
    );

    test('tapping another drink replaces the drink', () {
      final s = newSession();
      toService(s);
      s.tapDrink('su');
      s.tapDrink('limonata');
      expect(s.selectedDrink, 'limonata');
    });

    test('trash clears board and drink, keeps machine and counters', () {
      final s = newSession();
      toService(s);
      putWaffleOnBoard(s);
      s.tapIngredient('muz');
      s.tapDrink('su');
      s.tapMachine(); // cooks the next waffle
      expect(s.trash(), CommandResult.accepted);
      expect(s.board.hasWaffle, isFalse);
      expect(s.board.extras, isEmpty);
      expect(s.selectedDrink, isNull);
      expect(s.stats.incorrect, 0);
      expect(s.trash(), CommandResult.nothingToClear);
      expect(s.machineStatus, MachineStatus.cooking); // machine untouched
    });
  });

  group('serving', () {
    test('serve with no waffle is a no-op', () {
      final s = newSession();
      toService(s);
      expect(s.serve(), CommandResult.noWaffleOnBoard);
      expect(s.stats.incorrect, 0);
      expect(s.stats.correct, 0);
    });

    test('incorrect serve keeps customer, clears board, keeps patience', () {
      final s = newSession();
      toService(s);
      final c = s.customers.first;
      advance(s, 6);
      final before = c.remainingPatience(s.elapsed);
      putWaffleOnBoard(s); // 4s pass
      final beforeServe = c.remainingPatience(s.elapsed);
      expect(beforeServe, lessThan(before));
      // Add something certainly wrong: a drink the order does not want.
      s.tapDrink(c.order.drinkId == 'su' ? 'limonata' : 'su');
      expect(s.serve(), CommandResult.servedIncorrect);
      expect(s.stats.incorrect, 1);
      expect(s.stats.correct, 0);
      expect(s.customers, contains(c));
      expect(c.status, CustomerStatus.waiting);
      expect(c.remainingPatience(s.elapsed), closeTo(beforeServe, 1e-9));
      expect(s.board.hasWaffle, isFalse);
      expect(s.selectedDrink, isNull);
      expect(s.drainEvents().whereType<IncorrectServe>(), hasLength(1));
    });

    test('correct serve removes customer immediately; no double reward', () {
      var completed = 0;
      final hooked = GameSession(
        unlockedIds: IngredientCatalog.defaultUnlockedIds,
        random: Random(7),
        onOrderCompleted: (c, r) => completed++,
      );
      toService(hooked);
      final c = hooked.customers.first;
      prepareCorrectOrder(hooked);
      expect(hooked.serve(), CommandResult.servedCorrect);
      expect(hooked.customers, isNot(contains(c)));
      expect(c.status, CustomerStatus.served);
      expect(hooked.stats.correct, 1);
      expect(hooked.stats.patienceAtServe, hasLength(1));
      expect(c.order.rewarded, isTrue);
      expect(c.order.markRewarded(), isFalse);
      expect(hooked.serve(), CommandResult.noWaffleOnBoard);
      expect(hooked.selectCustomer(c.id), CommandResult.noSuchCustomer);
      expect(hooked.stats.correct, 1);
      expect(completed, 1);
      final served = hooked.drainEvents().whereType<CustomerServed>();
      expect(served, hasLength(1));
    });
  });
}
