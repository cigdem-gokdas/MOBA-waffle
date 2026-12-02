import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/game_config.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/customer_state.dart';
import 'package:moba_waffle/domain/models/player_progress.dart';
import 'package:moba_waffle/domain/models/run_stats.dart';
import 'package:moba_waffle/domain/services/economy_service.dart';
import 'package:moba_waffle/domain/session/game_session.dart';

enum Skill { weak, average, strong }

class _Profile {
  const _Profile(
    this.minDelay,
    this.maxDelay,
    this.wrongChance,
    this.idleChance,
  );
  final double minDelay, maxDelay, wrongChance, idleChance;
}

const _profiles = {
  Skill.weak: _Profile(2.5, 4.0, 0.4, 0.15),
  Skill.average: _Profile(1.2, 2.0, 0.1, 0.0),
  Skill.strong: _Profile(0.6, 1.0, 0.0, 0.0),
};

/// Plays a session using only the public commands, with human-like delays.
class _Bot {
  _Bot(this.session, this.skill, this.rng);
  final GameSession session;
  final Skill skill;
  final Random rng;

  double _nextAt = 0;
  int? _targetId;
  Set<String> _planExtras = {};
  String? _planDrink;
  bool _deliberateWrong = false;

  _Profile get _p => _profiles[skill]!;

  double _delay() {
    var d = _p.minDelay + rng.nextDouble() * (_p.maxDelay - _p.minDelay);
    if (rng.nextDouble() < _p.idleChance) d += 3 + rng.nextDouble() * 3;
    return d;
  }

  /// Tapping the next item of an order already being assembled is a quick
  /// motor action; the full reaction delay applies to decisions (picking a
  /// customer, starting the machine, restarting).
  static const double _tapFactor = 0.6;
  double _tapDelay() => _delay() * _tapFactor;

  void step() {
    final s = session;
    if (s.elapsed < _nextAt) return;
    if (s.phase == SessionPhase.prep) {
      // Fill every bin, then start the first waffle.
      for (final id in s.binIds) {
        if (!s.binFilled(id)) {
          s.fillBin(id);
          _nextAt = s.elapsed + 0.4;
          return;
        }
      }
      if (s.machineStatus == MachineStatus.empty && !s.board.hasWaffle) {
        s.tapMachine();
        _nextAt = s.elapsed + 0.4;
      }
      return;
    }
    if (s.phase != SessionPhase.service) return;
    // Open any closed order first (one quick tap each).
    for (final c in s.waitingCustomers) {
      if (!c.isOpen) {
        s.openOrder(c.id);
        _nextAt = s.elapsed + 0.4;
        return;
      }
    }
    final waiting = s.openCustomers;
    if (!s.board.hasWaffle) {
      // Cooking does not depend on customers (a human pre-cooks).
      switch (s.machineStatus) {
        case MachineStatus.empty:
        case MachineStatus.cooked:
          s.tapMachine();
          _nextAt = s.elapsed + _delay();
        case MachineStatus.cooking:
          _nextAt = s.elapsed + 0.2; // wait for the 4s cook
      }
      return;
    }
    if (s.machineStatus == MachineStatus.empty) {
      // Pre-cook the next waffle while this one is being topped.
      s.tapMachine();
      _nextAt = s.elapsed + _tapDelay();
      return;
    }
    if (waiting.isEmpty) {
      _nextAt = s.elapsed + 0.3;
      return;
    }
    // Waffle on board: pick/refresh the target customer.
    Customer? target;
    for (final c in waiting) {
      if (c.id == _targetId) target = c;
    }
    if (target == null) {
      // Earliest deadline among customers that can still be served in time;
      // if nobody is feasible, take the one with the most patience left.
      final meanDelay = (_p.minDelay + _p.maxDelay) / 2;
      double need(Customer c) =>
          meanDelay + (c.order.itemCount + 1) * meanDelay * _tapFactor;
      final feasible = [
        for (final c in waiting)
          if (c.remainingPatience(s.elapsed) > need(c)) c,
      ];
      int byLeft(Customer a, Customer b) => a
          .remainingPatience(s.elapsed)
          .compareTo(b.remainingPatience(s.elapsed));
      if (feasible.isNotEmpty) {
        feasible.sort(byLeft);
        target = feasible.first;
      } else {
        waiting.sort(byLeft);
        target = waiting.last;
      }
      _targetId = target.id;
      _planExtras = {...target.order.extras};
      _planDrink = target.order.drinkId;
      _deliberateWrong = rng.nextDouble() < _p.wrongChance;
      if (_deliberateWrong) {
        final others = [
          for (final i in IngredientCatalog.unlocked(s.unlockedIds))
            if (!i.isDrink && !_planExtras.contains(i.id)) i.id,
        ];
        if (others.isNotEmpty) {
          _planExtras.add(others[rng.nextInt(others.length)]);
        }
      }
      if (s.selectedCustomerId != target.id) {
        s.selectCustomer(target.id);
        _nextAt = s.elapsed + _delay();
        return;
      }
    }
    var quick = false;
    if (s.selectedCustomerId != target.id) {
      s.selectCustomer(target.id);
    } else if (s.board.extras.any((e) => !_planExtras.contains(e))) {
      s.trash();
      _targetId = null; // restart: needs a fresh waffle
    } else {
      final missing = _planExtras.where((e) => !s.board.extras.contains(e));
      if (missing.isNotEmpty) {
        s.tapIngredient(missing.first);
        quick = true;
      } else if (_planDrink != null && s.selectedDrink != _planDrink) {
        s.tapDrink(_planDrink!);
        quick = true;
      } else {
        s.serve();
        quick = true;
        _targetId = null;
      }
    }
    _nextAt = s.elapsed + (quick ? _tapDelay() : _delay());
  }
}

RunStats _playRun(Set<String> unlocked, Skill skill, Random rng) {
  final session = GameSession(
    unlockedIds: unlocked,
    random: Random(rng.nextInt(1 << 30)),
  );
  final bot = _Bot(session, skill, Random(rng.nextInt(1 << 30)));
  const dt = 0.05;
  while (session.phase != SessionPhase.ended) {
    session.tick(dt);
    bot.step();
  }
  return session.stats;
}

class _SimResult {
  final List<int> runCoins = [];
  int correct = 0, incorrect = 0, lost = 0, generated = 0;
  int? firstPurchaseRun; // 1-based run after which the first purchase happened
  int? allUnlockedRun;
  int purchases = 0;
  int minBalance = 1 << 30;
}

_SimResult _simulate(Skill skill, int seed, {int runs = 50}) {
  final rng = Random(seed);
  var progress = PlayerProgress.initial();
  const economy = EconomyService();
  final res = _SimResult();
  final locked = [
    for (final i in IngredientCatalog.all)
      if (!i.defaultUnlocked) i,
  ]..sort((a, b) => a.price.compareTo(b.price));

  for (var run = 1; run <= runs; run++) {
    final stats = _playRun(progress.unlockedIds, skill, rng);
    res.runCoins.add(stats.totalCoins);
    res.correct += stats.correct;
    res.incorrect += stats.incorrect;
    res.lost += stats.lost;
    res.generated += stats.generated;
    progress = progress.copyWith(coins: progress.coins + stats.totalCoins);
    // Buy the cheapest affordable locked item, repeatedly.
    var bought = true;
    while (bought) {
      bought = false;
      for (final item in locked) {
        if (progress.owns(item.id) || progress.coins < item.price) continue;
        final r = economy.purchase(progress, item.id);
        expect(r.isSuccess, isTrue);
        progress = r.progress;
        res.purchases++;
        res.firstPurchaseRun ??= run;
        bought = true;
        break;
      }
    }
    res.minBalance = min(res.minBalance, progress.coins);
    if (res.allUnlockedRun == null &&
        locked.every((i) => progress.owns(i.id))) {
      res.allUnlockedRun = run;
    }
  }
  return res;
}

void main() {
  late Map<Skill, _SimResult> results;

  setUpAll(() {
    results = {for (final skill in Skill.values) skill: _simulate(skill, 1234)};
    final b = StringBuffer('\nEconomy simulation (50 runs per skill)\n');
    b.writeln(
      'skill    coins/run  1st buy  all unlocked  buys  correct/lost/wrong per run',
    );
    for (final skill in Skill.values) {
      final r = results[skill]!;
      final avg = r.runCoins.reduce((a, c) => a + c) / r.runCoins.length;
      final n = r.runCoins.length;
      b.writeln(
        '${skill.name.padRight(8)} ${avg.toStringAsFixed(1).padLeft(9)}'
        '  ${'${r.firstPurchaseRun}'.padLeft(7)}'
        '  ${'${r.allUnlockedRun}'.padLeft(12)}'
        '  ${r.purchases.toString().padLeft(4)}'
        '  ${(r.correct / n).toStringAsFixed(1)}/'
        '${(r.lost / n).toStringAsFixed(1)}/${(r.incorrect / n).toStringAsFixed(1)}'
        ' of ${(r.generated / n).toStringAsFixed(1)} generated',
      );
    }
    // ignore: avoid_print
    print(b);
  });

  test('balance never negative', () {
    for (final r in results.values) {
      expect(r.minBalance, greaterThanOrEqualTo(0));
      expect(r.runCoins.every((c) => c >= 0), isTrue);
    }
  });

  test('average bot affords its first purchase within 2 runs', () {
    expect(results[Skill.average]!.firstPurchaseRun, lessThanOrEqualTo(2));
  });

  test('average bot unlocks everything in 10..30 runs', () {
    final n = results[Skill.average]!.allUnlockedRun;
    expect(n, isNotNull);
    expect(n, inInclusiveRange(10, 30));
  });

  test('weak bot still progresses within 6 runs', () {
    expect(results[Skill.weak]!.firstPurchaseRun, lessThanOrEqualTo(6));
  });

  test('strong bot does not unlock everything in under 5 runs', () {
    final n = results[Skill.strong]!.allUnlockedRun;
    expect(n == null || n >= 5, isTrue);
  });

  test('average bot result is stable across seeds', () {
    for (final seed in [11, 22, 33]) {
      final n = _simulate(Skill.average, seed).allUnlockedRun;
      expect(n, isNotNull, reason: 'seed $seed');
      expect(n, inInclusiveRange(10, 30), reason: 'seed $seed');
    }
  });

  test('simulation is deterministic for a seed', () {
    final a = _simulate(Skill.average, 7, runs: 3).runCoins;
    final b = _simulate(Skill.average, 7, runs: 3).runCoins;
    expect(a, b);
  });

  test('config sanity: price order', () {
    final p = GameConfig.prices;
    final maxFruit = ['kivi', 'yaban_mersini'].map((k) => p[k]!).reduce(max);
    expect(maxFruit, lessThanOrEqualTo(p.values.reduce(min) + 50));
    expect(p['antep_sos'], p.values.reduce(max));
  });
}
