import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/customer_state.dart';
import 'package:moba_waffle/domain/session/customer_spawner.dart';
import 'package:moba_waffle/domain/session/difficulty_controller.dart';
import 'package:moba_waffle/domain/session/game_session.dart';
import 'package:moba_waffle/domain/session/spawn_policy.dart';

import 'test_helpers.dart';

/// Spawns exactly at the given session times (test double).
class _ScriptedSpawns implements SpawnPolicy {
  _ScriptedSpawns(this.times);
  final List<double> times;
  int _i = 0;

  @override
  bool shouldSpawn(SpawnContext ctx) {
    if (_i < times.length && ctx.elapsed >= times[_i] - 1e-6) {
      _i++;
      return true;
    }
    return false;
  }
}

GameSession scripted(List<double> times, {int seed = 1}) => GameSession(
  unlockedIds: IngredientCatalog.defaultUnlockedIds,
  random: Random(seed),
  spawnPolicy: _ScriptedSpawns(times),
);

/// One bot decision. [doNothing]: chance to skip a tick. [wrong]: chance that
/// a serve is submitted without the right items.
void botAct(
  GameSession s,
  Random r, {
  required double doNothing,
  required double wrong,
}) {
  if (s.phase != SessionPhase.service) return;
  if (r.nextDouble() < doNothing) return;
  openAll(s);
  final waiting = s.openCustomers;
  if (waiting.isNotEmpty && r.nextDouble() < 0.1) {
    s.selectCustomer(waiting[r.nextInt(waiting.length)].id);
  }
  if (!s.board.hasWaffle) {
    s.tapMachine(); // start cooking, or collect a cooked waffle
    return;
  }
  final c = s.selectedCustomer;
  if (c == null) {
    s.trash();
    return;
  }
  if (r.nextDouble() >= wrong) {
    for (final e in c.order.extras) {
      s.tapIngredient(e);
    }
    if (c.order.drinkId != null) s.tapDrink(c.order.drinkId!);
  }
  s.serve();
}

const _dts = [0.016, 0.033, 0.1, 0.07, 0.05, 0.0123, 0.1, 0.02];

class RunLog {
  final spawnTimes = <double>[];
  double maxPerf = 0;
  double perfSum = 0;
  int ticks = 0;
  int maxWaiting = 0;
  int lostEvents = 0;
}

RunLog runBot(
  int seed, {
  required double doNothing,
  required double wrong,
  void Function(GameSession s)? check,
}) {
  final s = newSession(seed: seed);
  final bot = Random(seed * 7919 + 1);
  final log = RunLog();
  var i = seed % _dts.length;
  var known = 0;
  while (s.phase != SessionPhase.ended) {
    s.tick(_dts[i++ % _dts.length]);
    botAct(s, bot, doNothing: doNothing, wrong: wrong);
    for (final e in s.drainEvents()) {
      if (e is CustomerArrived) log.spawnTimes.add(s.elapsed);
      if (e is CustomerLost) log.lostEvents++;
    }
    known = s.stats.generated;
    log.ticks++;
    log.perfSum += s.difficulty.performance;
    if (s.difficulty.performance > log.maxPerf) {
      log.maxPerf = s.difficulty.performance;
    }
    if (s.waitingCustomers.length > log.maxWaiting) {
      log.maxWaiting = s.waitingCustomers.length;
    }
    check?.call(s);
  }
  expect(known, log.spawnTimes.length);
  return log;
}

double mean(Iterable<double> xs) => xs.reduce((a, b) => a + b) / xs.length;

/// Gaps between arrivals; the opening group of three (gap ~0) is skipped.
List<double> gaps(List<double> times) => [
  for (var i = 1; i < times.length; i++)
    if (times[i] - times[i - 1] > 0.5) times[i] - times[i - 1],
];

void main() {
  group('capacity', () {
    test('never more than 3 waiting; slots and looks unique (200 seeds)', () {
      var reachedCap = false;
      for (var seed = 1; seed <= 200; seed++) {
        final doNothing = [0.0, 0.5, 0.9][seed % 3];
        final log = runBot(
          seed,
          doNothing: doNothing,
          wrong: 0.3,
          check: (s) {
            expect(
              s.customers.length,
              lessThanOrEqualTo(3),
              reason: 'seed $seed',
            );
            expect(s.waitingCustomers.length, lessThanOrEqualTo(3));
            final slots = s.customers.map((c) => c.slot).toList();
            expect(slots.toSet().length, slots.length, reason: 'slot clash');
            expect(slots.every((x) => x >= 0 && x < 3), isTrue);
            final looks = s.customers.map((c) => c.characterIndex).toList();
            expect(
              looks.toSet().length,
              looks.length,
              reason: 'duplicate look',
            );
          },
        );
        expect(log.maxWaiting, lessThanOrEqualTo(3));
        if (log.maxWaiting == 3) reachedCap = true;
        // never before the first spawn time, never after the end
        expect(log.spawnTimes.first, greaterThanOrEqualTo(15.0 - 1e-6));
        expect(log.spawnTimes.last, lessThan(180.0));
      }
      expect(reachedCap, isTrue, reason: 'property test must hit the cap');
    });
  });

  group('first spawn', () {
    test('exactly at 15.0, none before (steps of 0.1 and 1/60)', () {
      for (final step in [0.1, 1 / 60, 0.05]) {
        final s = newSession(seed: 4);
        advance(s, 14.9, step: step);
        expect(s.customers, isEmpty, reason: 'step $step');
        expect(s.phase, SessionPhase.prep);
        advance(s, 0.2, step: step);
        expect(s.customers, hasLength(3), reason: 'step $step');
        expect(s.customers.first.orderPlacedAt, closeTo(15.0, step + 1e-6));
        expect(
          s.customers.first.orderPlacedAt,
          greaterThanOrEqualTo(15.0 - 1e-6),
        );
      }
    });

    test('with a 0.05s step the first customer is placed at exactly 15.0', () {
      final s = newSession();
      advance(s, 15.0, step: 0.05);
      expect(s.customers, hasLength(3));
      for (final c in s.customers) {
        expect(c.orderPlacedAt, closeTo(15.0, 1e-6));
      }
    });
  });

  group('spawn intervals', () {
    List<double> simulate(double perf, {int seeds = 40}) {
      final out = <double>[];
      for (var seed = 1; seed <= seeds; seed++) {
        final d = DifficultyController(initial: perf);
        final sp = CustomerSpawner(random: Random(seed), difficulty: d);
        double? last;
        for (var t = 15.0; t < 180; t += 0.01) {
          if (sp.shouldSpawn(
            SpawnContext(
              elapsed: t,
              waitingCount: 0,
              spawnedCount: 0,
              lastSlotFreedAt: null,
            ),
          )) {
            // the opening group of three is released back to back
            if (last != null && t - last > 0.5) out.add(t - last);
            last = t;
          }
        }
      }
      return out;
    }

    test('perf 0 -> [7, 11]; perf 1 -> [3, 5]', () {
      final easy = simulate(0.0);
      expect(easy.reduce(min), greaterThanOrEqualTo(7.0 - 0.011));
      expect(easy.reduce(max), lessThanOrEqualTo(11.0 + 0.011));
      final hard = simulate(1.0);
      expect(hard.reduce(min), greaterThanOrEqualTo(3.0 - 0.011));
      expect(hard.reduce(max), lessThanOrEqualTo(5.0 + 0.011));
      expect(mean(hard), lessThan(mean(easy)));
      expect(mean(easy), closeTo(9.0, 0.5));
      expect(mean(hard), closeTo(4.0, 0.3));
    });

    test('ranges are linear in performance and monotone', () {
      final d0 = DifficultyController(initial: 0);
      final d1 = DifficultyController(initial: 1);
      final dh = DifficultyController(initial: 0.5);
      expect(d0.spawnIntervalRange(), (min: 7.0, max: 11.0));
      expect(d1.spawnIntervalRange(), (min: 3.0, max: 5.0));
      expect(dh.spawnIntervalRange().min, closeTo(5.0, 1e-9));
      expect(dh.spawnIntervalRange().max, closeTo(8.0, 1e-9));
      var prev = double.infinity;
      for (var p = 0.0; p <= 1.0; p += 0.05) {
        final m = DifficultyController(initial: p).spawnIntervalRange().min;
        expect(m, lessThanOrEqualTo(prev));
        prev = m;
      }
    });

    test('complexity bands', () {
      expect(DifficultyController(initial: 0.1).complexityRange(), (
        min: 3,
        max: 3,
      ));
      expect(DifficultyController(initial: 0.5).complexityRange(), (
        min: 3,
        max: 4,
      ));
      expect(DifficultyController(initial: 0.9).complexityRange(), (
        min: 4,
        max: 5,
      ));
    });

    test('EMA scores and clamping', () {
      final d = DifficultyController();
      expect(d.performance, GameConfig.perfInitial);
      d.recordCorrect(GameConfig.patienceDuration); // score 1.0
      expect(d.performance, closeTo(0.3 * 1.0 + 0.7 * 0.3, 1e-9));
      d.recordLost(); // score 0
      expect(d.performance, closeTo(0.7 * (0.3 + 0.7 * 0.3), 1e-9));
      final e = DifficultyController(initial: 0.5)..recordCorrect(0);
      expect(e.performance, closeTo(0.3 * 0.5 + 0.7 * 0.5, 1e-9));
      final f = DifficultyController(initial: 0.5)..recordIncorrect();
      expect(f.performance, closeTo(0.3 * 0.2 + 0.7 * 0.5, 1e-9));
      for (var i = 0; i < 100; i++) {
        d.recordCorrect(100);
      }
      expect(d.performance, lessThanOrEqualTo(1.0));
      for (var i = 0; i < 100; i++) {
        d.recordLost();
      }
      expect(d.performance, greaterThanOrEqualTo(0.0));
    });

    test(
      'capacity wait: spawns >= 1s after a slot frees, not before schedule',
      () {
        final d = DifficultyController(initial: 0);
        final sp = CustomerSpawner(random: Random(2), difficulty: d);
        SpawnContext ctx(double t, int waiting, double? freed) => SpawnContext(
          elapsed: t,
          waitingCount: waiting,
          spawnedCount: 1,
          lastSlotFreedAt: freed,
        );
        for (var i = 0; i < 3; i++) {
          expect(sp.shouldSpawn(ctx(15.0, i, null)), isTrue);
        }
        final due = sp.nextScheduledAt; // >= 22
        expect(due, greaterThanOrEqualTo(22.0));
        // full when the schedule arrives -> waits
        for (var t = due; t < due + 6; t += 0.05) {
          expect(sp.shouldSpawn(ctx(t, 3, null)), isFalse);
        }
        final freedAt = due + 6;
        var spawnedAt = -1.0;
        for (var t = freedAt; t < freedAt + 3; t += 0.01) {
          if (sp.shouldSpawn(ctx(t, 2, freedAt))) {
            spawnedAt = t;
            break;
          }
        }
        expect(spawnedAt, greaterThanOrEqualTo(freedAt + 1.0 - 1e-6));
        expect(spawnedAt, lessThan(freedAt + 1.0 + 0.02));
      },
    );

    test('slot freeing before the schedule does not delay or speed it up', () {
      final d = DifficultyController(initial: 0);
      final sp = CustomerSpawner(random: Random(2), difficulty: d);
      for (var i = 0; i < 3; i++) {
        expect(
          sp.shouldSpawn(
            SpawnContext(
              elapsed: 15.0,
              waitingCount: i,
              spawnedCount: i,
              lastSlotFreedAt: null,
            ),
          ),
          isTrue,
        );
      }
      final due = sp.nextScheduledAt;
      expect(
        sp.shouldSpawn(
          SpawnContext(
            elapsed: due - 0.5,
            waitingCount: 0,
            spawnedCount: 1,
            lastSlotFreedAt: due - 0.5,
          ),
        ),
        isFalse,
      );
      expect(
        sp.shouldSpawn(
          SpawnContext(
            elapsed: due,
            waitingCount: 2,
            spawnedCount: 1,
            lastSlotFreedAt: due - 0.5,
          ),
        ),
        isTrue,
      );
    });

    test(
      'good bot gets shorter intervals than a bad one; bad never below easy',
      () {
        final goodGaps = <double>[];
        final badGaps = <double>[];
        final goodPerf = <double>[];
        final badPerf = <double>[];
        var badMaxPerf = 0.0;
        for (var seed = 1; seed <= 40; seed++) {
          final good = runBot(seed, doNothing: 0.0, wrong: 0.0);
          final bad = runBot(seed, doNothing: 1.0, wrong: 0.0);
          goodGaps.addAll(gaps(good.spawnTimes));
          badGaps.addAll(gaps(bad.spawnTimes));
          goodPerf.add(good.perfSum / good.ticks);
          badPerf.add(bad.perfSum / bad.ticks);
          if (bad.maxPerf > badMaxPerf) badMaxPerf = bad.maxPerf;
        }
        expect(mean(goodPerf), greaterThan(mean(badPerf)));
        expect(mean(goodGaps), lessThan(mean(badGaps)));
        // A player who never serves can only get easier than the start.
        expect(badMaxPerf, lessThanOrEqualTo(GameConfig.perfInitial + 1e-9));
        final easyMinAtStart =
            GameConfig.spawnIntervalEasyMin +
            (GameConfig.spawnIntervalHardMin -
                    GameConfig.spawnIntervalEasyMin) *
                GameConfig.perfInitial;
        expect(
          badGaps.reduce(min),
          greaterThanOrEqualTo(easyMinAtStart - 1e-6),
        );
        // The good bot stays within the hard bounds.
        expect(
          goodGaps.reduce(min),
          greaterThanOrEqualTo(GameConfig.spawnIntervalHardMin - 0.1),
        );
      },
    );
  });

  group('difficulty never touches patience or cooking', () {
    test('at perf 1 and perf 0 patience is 15s and cooking 4s', () {
      expect(GameConfig.patienceDuration, 15.0);
      expect(GameConfig.orderOpenWindow, 5.0);
      expect(GameConfig.cookDuration, 4.0);
      for (final perf in [0.0, 1.0]) {
        final s = GameSession(
          unlockedIds: IngredientCatalog.defaultUnlockedIds,
          random: Random(5),
          difficulty: DifficultyController(initial: perf),
        );
        toService(s);
        final c = s.customers.first;
        expect(c.remainingPatience(c.orderPlacedAt), 15.0);
        s.tapMachine();
        advance(s, 3.99);
        expect(s.machineStatus, MachineStatus.cooking);
        advance(s, 0.01);
        expect(s.machineStatus, MachineStatus.cooked);
        // The customer leaves exactly 15s after opening, at any perf.
        advance(s, c.orderOpenedAt! + 15.0 - s.elapsed - 0.05);
        expect(c.status, CustomerStatus.waiting);
        advance(s, 0.1);
        expect(c.status, CustomerStatus.lost);
      }
    });

    test('bot runs: unopened customers are lost after the open window', () {
      for (var seed = 1; seed <= 20; seed++) {
        final s = newSession(seed: seed);
        final placed = <int, double>{};
        var i = 0;
        while (s.phase != SessionPhase.ended) {
          s.tick(_dts[i++ % _dts.length]);
          for (final c in s.customers) {
            placed[c.id] = c.orderPlacedAt;
          }
          for (final e in s.drainEvents()) {
            if (e is CustomerLost) {
              final waited = s.elapsed - placed[e.customerId]!;
              expect(waited, greaterThanOrEqualTo(5.0 - 1e-6));
              expect(waited, lessThan(5.0 + 0.11));
            }
          }
        }
      }
    });
  });

  group('selection', () {
    GameSession threeWaiting() {
      final s = scripted([15, 16, 17]);
      advance(s, 17.5);
      expect(s.customers, hasLength(3));
      return s;
    }

    test('oldest is auto-selected; slots fill left to right', () {
      final s = threeWaiting();
      expect(s.selectedCustomerId, s.customers.first.id);
      expect(s.customers.map((c) => c.slot), [0, 1, 2]);
    });

    test('tapping a ticket selects that customer; unknown id is ignored', () {
      final s = threeWaiting();
      final third = s.customers[2];
      expect(s.selectCustomer(third.id), CommandResult.accepted);
      expect(s.selectedCustomerId, third.id);
      expect(s.selectCustomer(999), CommandResult.noSuchCustomer);
      expect(s.selectedCustomerId, third.id);
    });

    test(
      'selection moves to the oldest waiting when the selected one is served',
      () {
        final s = threeWaiting();
        final first = s.customers[0],
            second = s.customers[1],
            third = s.customers[2];
        s.selectCustomer(second.id);
        prepareCorrectOrder(s);
        // preparing takes 4s; customer 1 (placed 15) still waiting
        expect(s.serve(), CommandResult.servedCorrect);
        expect(second.status, CustomerStatus.served);
        expect(s.selectedCustomerId, first.id);
        expect(s.customers.map((c) => c.id), [first.id, third.id]);
        // third keeps slot 2, second's slot 1 is free
        expect(third.slot, 2);
      },
    );

    test('selection moves to the oldest when the selected one times out', () {
      final s = scripted([15, 16, 17]);
      advance(s, 17.5);
      final second = s.customers[1], third = s.customers[2];
      s.selectCustomer(third.id);
      advance(s, 30.0 - s.elapsed + 0.05); // first customer lost at 30
      expect(s.selectedCustomerId, third.id); // explicit choice kept
      advance(s, 31.0 - s.elapsed + 0.05); // second lost at 31
      advance(s, 32.0 - s.elapsed + 0.05); // third (selected) lost at 32
      expect(s.customers, isEmpty);
      expect(s.selectedCustomerId, isNull);
      expect(second.status, CustomerStatus.lost);
    });

    test('selected leaves -> auto-select oldest remaining', () {
      final s = scripted([15, 16, 17]);
      advance(s, 17.5);
      final first = s.customers[0], second = s.customers[1];
      expect(s.selectedCustomerId, first.id);
      advance(s, 30.1 - s.elapsed);
      expect(first.status, CustomerStatus.lost);
      expect(s.selectedCustomerId, second.id);
    });

    test('a new customer takes the freed slot; others do not move', () {
      final s = scripted([15, 16, 17, 31.5]);
      advance(s, 31.4); // first and second are gone (30, 31)
      final third = s.customers.single;
      expect(third.slot, 2);
      advance(s, 0.3);
      final fourth = s.customers.last;
      expect(fourth.id, 4);
      expect(fourth.slot, 0);
      expect(third.slot, 2);
    });
  });

  group('lost / unfinished accounting', () {
    test('3 concurrent customers: lost counted exactly once each', () {
      final s = scripted([15, 15.5, 16]);
      advance(s, 60);
      expect(s.stats.generated, 3);
      expect(s.stats.lost, 3);
      expect(s.stats.unfinished, 0);
      final all = <GameEvent>[];
      // events accumulated since start (nobody drained)
      all.addAll(s.drainEvents());
      final lostIds = all
          .whereType<CustomerLost>()
          .map((e) => e.customerId)
          .toList();
      expect(lostIds.toSet(), hasLength(3));
      expect(lostIds, hasLength(3));
      expect(s.difficulty.performance, lessThan(GameConfig.perfInitial));
    });

    test(
      '3 waiting at 180 are unfinished, not lost; nothing counted twice',
      () {
        final s = scripted([166, 167, 168]);
        advance(s, 200);
        expect(s.phase, SessionPhase.ended);
        expect(s.stats.generated, 3);
        expect(s.stats.unfinished, 3);
        expect(s.stats.lost, 0);
        expect(
          s.customers.every((c) => c.status == CustomerStatus.unfinished),
          isTrue,
        );
        expect(s.tapMachine(), CommandResult.notInService);
        final before = [s.stats.unfinished, s.stats.lost, s.stats.generated];
        s.tick(0.1);
        expect([s.stats.unfinished, s.stats.lost, s.stats.generated], before);
      },
    );

    test('customers already timed out are not also unfinished', () {
      final s = scripted([150, 151, 170]);
      advance(s, 200);
      expect(s.stats.lost, 2);
      expect(s.stats.unfinished, 1);
      expect(s.stats.lost + s.stats.unfinished, s.stats.generated);
    });
  });

  group('difficulty feeds from session events', () {
    test('correct serve raises, incorrect and lost lower performance', () {
      final s = scripted([15, 16]);
      advance(s, 16.5);
      final p0 = s.difficulty.performance;
      prepareCorrectOrder(s);
      s.serve();
      final p1 = s.difficulty.performance;
      expect(p1, greaterThan(p0));
      putWaffleOnBoard(s);
      s.serve(); // wrong: no extras
      expect(s.difficulty.performance, lessThan(p1));
      final p2 = s.difficulty.performance;
      advance(s, 25);
      expect(s.stats.lost, 1);
      expect(s.difficulty.performance, lessThan(p2));
    });

    test('orders follow the complexity band of the current performance', () {
      final high = GameSession(
        unlockedIds: IngredientCatalog.defaultUnlockedIds,
        random: Random(3),
        difficulty: DifficultyController(initial: 0.95),
      );
      toService(high);
      expect(high.customers.first.order.extras.length, greaterThanOrEqualTo(4));
      final low = GameSession(
        unlockedIds: IngredientCatalog.defaultUnlockedIds,
        random: Random(3),
        difficulty: DifficultyController(initial: 0.0),
      );
      toService(low);
      expect(low.customers.first.order.extras.length, inInclusiveRange(3, 3));
    });
  });
}
