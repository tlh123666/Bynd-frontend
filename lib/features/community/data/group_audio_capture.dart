import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

class RecordedGroupAudio {
  const RecordedGroupAudio(this.bytes, this.durationMs);
  final Uint8List bytes;
  final int durationMs;
}

abstract interface class GroupAudioCapture {
  Future<void> start();
  Future<RecordedGroupAudio?> stop();
  Future<void> cancel();
  Future<void> dispose();
}

class DeviceGroupAudioCapture implements GroupAudioCapture {
  final _recorder = AudioRecorder();
  final _clock = Stopwatch();
  String? _path;
  @override
  Future<void> start() async {
    if (!await _recorder.hasPermission()) {
      throw StateError('Permita o microfone para gravar uma mensagem.');
    }
    final directory = kIsWeb ? '' : (await getTemporaryDirectory()).path;
    _path =
        '$directory/bynd-voice-${DateTime.now().microsecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 64000,
        sampleRate: 44100,
        numChannels: 1,
      ),
      path: _path!,
    );
    _clock
      ..reset()
      ..start();
  }

  @override
  Future<RecordedGroupAudio?> stop() async {
    final path = await _recorder.stop();
    _clock.stop();
    if (path == null) return null;
    try {
      return RecordedGroupAudio(
        await XFile(path).readAsBytes(),
        _clock.elapsedMilliseconds.clamp(0, 120000),
      );
    } finally {
      await _cleanFile();
    }
  }

  Future<void> _cleanFile() async {
    final path = _path;
    _path = null;
    if (!kIsWeb && path != null) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> cancel() async {
    await _recorder.cancel();
    _clock.stop();
    await _cleanFile();
  }

  @override
  Future<void> dispose() async {
    await _recorder.dispose();
    await _cleanFile();
  }
}
