import 'package:flutter_test/flutter_test.dart';
import 'package:new_jcvital/features/heart/domain/heart_waveform_quality.dart';

List<int> pulseWave({
  int cycles = 30,
  int perCycle = 100,
  int base = 2048,
  int amp = 300,
}) => [
  for (var c = 0; c < cycles; c++)
    for (var i = 0; i < perCycle; i++)
      (base +
              amp *
                  (0.5 -
                      0.5 *
                          _cosApproximation(
                            2 * 3.141592653589793 * i / perCycle,
                          )))
          .round(),
];

double _cosApproximation(double x) {
  var term = 1.0, sum = 1.0;
  for (var k = 1; k <= 12; k++) {
    term *= -x * x / ((2 * k - 1) * (2 * k));
    sum += term;
  }
  return sum;
}

void main() {
  test('valid pulse wave passes', () {
    expect(heartWaveformLooksValid(pulseWave()), isTrue);
  });

  test('flatline is rejected', () {
    expect(heartWaveformLooksValid(List<int>.filled(3000, 2048)), isFalse);
  });

  test('stuck value trace is rejected', () {
    final samples = List<int>.filled(3000, 2048);
    for (var i = 0; i < 60; i++) {
      samples[i * 50] = 2100;
    }
    expect(heartWaveformLooksValid(samples), isFalse);
  });

  test('no-contact zeros are rejected', () {
    final samples = pulseWave();
    for (var i = 0; i < samples.length; i++) {
      if (i % 10 < 7) samples[i] = 0;
    }
    expect(heartWaveformLooksValid(samples), isFalse);
  });

  test('short capture is rejected', () {
    expect(
      heartWaveformLooksValid(pulseWave(cycles: 1, perCycle: 100)),
      isFalse,
    );
  });

  test('slow but real pulse still passes', () {
    // 10 cycles over 3000 samples ≈ 20 bpm floor.
    expect(heartWaveformLooksValid(pulseWave(cycles: 10)), isTrue);
    // 8 cycles ≈ 16 bpm — no usable pulse.
    expect(heartWaveformLooksValid(pulseWave(cycles: 8)), isFalse);
  });

  test('a single motion artifact does not hide the pulse', () {
    final samples = pulseWave()..removeRange(1500, 1512);
    samples.insertAll(1500, List<int>.filled(12, 4095));
    expect(heartWaveformLooksValid(samples), isTrue);
  });

  test('a drifting PPG baseline does not hide intact pulses', () {
    final pulse = pulseWave(perCycle: 200, base: 1000000);
    final raw = [for (var i = 0; i < pulse.length; i++) pulse[i] + i * 4];
    expect(heartWaveformLooksValid(raw), isFalse);
    expect(heartWaveformLooksValid(raw, ppgSamplesPerSecond: 200), isTrue);
  });

  test('strong initial contact changes do not mask later PPG pulses', () {
    const rate = 256;
    final pulse = pulseWave(perCycle: rate, base: 0);
    final raw = [
      for (var i = 0; i < pulse.length; i++)
        1000000 + pulse[i] * (i < 5 * rate ? 40 : 1),
    ];
    expect(heartWaveformLooksValid(raw, ppgSamplesPerSecond: rate), isTrue);
  });

  test('an initial contact transient cannot stand in for a full reading', () {
    const rate = 256;
    final initial = pulseWave(cycles: 15, perCycle: rate ~/ 3, base: 1000000);
    final raw = [
      ...initial,
      ...List<int>.filled(30 * rate - initial.length, 1000000),
    ];
    expect(heartWaveformLooksValid(raw, ppgSamplesPerSecond: rate), isFalse);
  });

  test('drift, a contact step, and no-contact zeros alone have no pulses', () {
    final drift = [for (var i = 0; i < 6000; i++) 1000000 + i * 4];
    final step = [
      for (var i = 0; i < drift.length; i++) drift[i] + (i >= 3000 ? 50000 : 0),
    ];
    final noContact = [
      for (var i = 0; i < drift.length; i++) i < 4000 ? 0 : drift[i],
    ];
    for (final samples in [drift, step, noContact]) {
      expect(
        heartWaveformLooksValid(samples, ppgSamplesPerSecond: 200),
        isFalse,
      );
    }
  });
}
