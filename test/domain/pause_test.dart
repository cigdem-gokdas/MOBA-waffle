import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/domain/session/game_session.dart';

import 'test_helpers.dart';

void main() {
  test('no ticks while paused; resumes from the same instant', () {
    final s = newSession();
    toService(s);
    final t0 = s.elapsed;
    s.paused = true;
    for (var i = 0; i < 600; i++) {
      s.tick(0.1);
    }
    expect(s.elapsed, t0);
    expect(s.phase, SessionPhase.service);
    s.paused = false;
    s.tick(0.1);
    expect(s.elapsed, closeTo(t0 + 0.1, 1e-9));
  });

  test('commands are ignored while paused', () {
    final s = newSession();
    toService(s);
    s.paused = true;
    expect(s.tapMachine(), CommandResult.notInService);
    expect(s.machineStatus, MachineStatus.empty);
    s.paused = false;
    expect(s.tapMachine(), CommandResult.accepted);
  });
}
