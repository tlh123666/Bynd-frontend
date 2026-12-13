import 'dart:typed_data';

/// Signal-quality gate for band waveform recordings.
///
/// Runs on the completed capture BEFORE anything is saved: a rejected
/// waveform never reaches the server, so it can never feed blood-pressure
/// estimates or ATLAS. Deliberately conservative — only clearly bad signals
/// (flatline, stuck value, no-contact zeros, or no pulse oscillation) are
/// rejected; borderline recordings pass so valid readings are not lost.
bool heartWaveformLooksValid(
  List<int> samples, {
  int minCycles = 10,
  int? ppgSamplesPerSecond,
}) {
  // Require enough raw data before estimating the baseline or counting pulses.
  if (samples.length < 250) return false;
  final sorted = [...samples]..sort();
  if (sorted.first == sorted.last) return false;

  final median = sorted[sorted.length ~/ 2];
  // Stuck-value trace: >90% of samples share the median value.
  var stuck = 0, zeros = 0;
  for (final s in samples) {
    if (s == median) stuck++;
    if (s == 0) zeros++;
  }
  if (stuck / samples.length > 0.9) return false;
  // Sensor off-contact: the vendor streams zeros without skin contact.
  if (zeros / samples.length > 0.6) return false;

  // The V8 sends raw optical levels. A shift in level can dwarf the pulse
  // amplitude. Use a filtered copy for quality only and keep the raw capture.
  if (ppgSamplesPerSecond != null) {
    final pulse = _removePpgBaseline(samples, ppgSamplesPerSecond);
    final range = _typicalPpgRange(pulse, ppgSamplesPerSecond);
    return _hasPulseCycles(pulse, range, minCycles);
  }
  return _hasPulseCycles(samples, _percentileRange(sorted), minCycles);
}

num _percentileRange(List<num> sorted) {
  final lo = sorted[(sorted.length * 0.02).floor()];
  final hiIndex = (sorted.length * 0.98).floor().clamp(0, sorted.length - 1);
  return sorted[hiIndex] - lo;
}

num _typicalPpgRange(Float64List pulse, int samplesPerSecond) {
  // A contact transient at the start can occupy several percent of the whole
  // recording even after detrending. Estimate a typical range across
  // five-second windows so a short transient cannot set the threshold.
  final window = samplesPerSecond.clamp(1, pulse.length) * 5;
  final ranges = <num>[];
  for (var start = 0; start + window <= pulse.length; start += window) {
    final segment = pulse.sublist(start, start + window)..sort();
    ranges.add(_percentileRange(segment));
  }
  if (ranges.length < 3) return _percentileRange(pulse.toList()..sort());
  ranges.sort();
  return ranges[(ranges.length - 1) ~/ 2];
}

bool _hasPulseCycles(List<num> samples, num range, int minCycles) {
  if (range < 1) return false;
  final threshold = range * 0.35;
  var extreme = samples.first;
  var inPeak = false;
  var cycles = 0;
  for (var i = 1; i < samples.length; i++) {
    final s = samples[i];
    if (!inPeak) {
      if (s < extreme) extreme = s;
      if (s - extreme >= threshold) {
        extreme = s;
        inPeak = true;
      }
    } else {
      if (s > extreme) extreme = s;
      if (extreme - s >= threshold) {
        cycles++;
        extreme = s;
        inPeak = false;
      }
    }
  }
  // 10 full cycles in ~30s ≈ a 20 bpm floor; anything slower-looking
  // or dominated by baseline drift is unsuitable for this quality check.
  return cycles >= minCycles;
}

Float64List _removePpgBaseline(List<int> samples, int samplesPerSecond) {
  // Use a centered average so slow drift is removed without shifting peaks.
  // There is no full window at either boundary, so omit those points.
  final radius = samplesPerSecond.clamp(1, (samples.length - 1) ~/ 2);
  final smoothing = radius ~/ 40;
  final sum = Float64List(samples.length + 1);
  for (var i = 0; i < samples.length; i++) {
    sum[i + 1] = sum[i] + samples[i];
  }
  final pulse = Float64List(samples.length - radius * 2);
  for (var i = 0; i < pulse.length; i++) {
    final center = i + radius;
    final localMean =
        (sum[center + smoothing + 1] - sum[center - smoothing]) /
        (smoothing * 2 + 1);
    final baseline = (sum[center + radius + 1] - sum[i]) / (radius * 2 + 1);
    pulse[i] = localMean - baseline;
  }
  return pulse;
}
