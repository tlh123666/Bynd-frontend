import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/design_system/navigation/root_exit_guard.dart';

void main() {
  test('exit requires two distinct root gestures within the time window', () {
    final gate = RootExitController();
    final start = DateTime(2026);
    expect(gate.attempt(start), RootBackAttempt.first);
    expect(
      gate.attempt(start.add(const Duration(milliseconds: 20))),
      RootBackAttempt.duplicate,
    );
    expect(
      gate.attempt(start.add(const Duration(milliseconds: 700))),
      RootBackAttempt.exit,
    );
    expect(
      gate.attempt(start.add(const Duration(seconds: 4))),
      RootBackAttempt.first,
    );
    expect(
      gate.attempt(start.add(const Duration(seconds: 7))),
      RootBackAttempt.first,
    );
  });
  test('route navigation and inline overlay dismissal reset exit sequence', () {
    final gate = RootExitController();
    final start = DateTime(2026);
    expect(gate.attempt(start), RootBackAttempt.first);
    gate.didPush(
      MaterialPageRoute<void>(builder: (_) => const SizedBox()),
      null,
    );
    expect(
      gate.attempt(start.add(const Duration(milliseconds: 700))),
      RootBackAttempt.first,
    );
    gate.block();
    expect(
      gate.attempt(start.add(const Duration(seconds: 1))),
      RootBackAttempt.duplicate,
    );
    gate.unblock();
    expect(
      gate.attempt(start.add(const Duration(milliseconds: 1500))),
      RootBackAttempt.first,
    );
  });
}
