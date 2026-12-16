import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Asks the questions of Speaking mock aloud.
abstract class SpeakingMockExaminer {
  /// Completes when the question has been asked, or was stopped.
  Future<void> ask({String? audioUrl, required String text});
  Future<void> stop();
  Future<void> dispose();
}

/// Records one answer of Speaking mock.
abstract class SpeakingMockRecorder {
  /// False when the student did not allow the microphone.
  Future<bool> start();

  /// Path of the recording; null when nothing was recorded.
  Future<String?> stop();
  Future<void> delete(String path);
  Future<void> dispose();
}

class DeviceSpeakingMockExaminer implements SpeakingMockExaminer {
  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();

  /// The question being asked; [stop] ends it early.
  Completer<void>? _asking;

  @override
  Future<void> ask({String? audioUrl, required String text}) async {
    await stop();
    final asking = _asking = Completer<void>();
    var isPlayed = false;
    if (audioUrl != null && audioUrl.isNotEmpty) {
      isPlayed = await _playClip(audioUrl, asking);
    }
    if (!isPlayed && !asking.isCompleted) await _read(text, asking);
  }

  /// False when the clip cannot be played.
  Future<bool> _playClip(String url, Completer<void> asking) async {
    final finished = _player.onPlayerComplete.first..ignore();
    try {
      await _player.setSource(UrlSource(url)).timeout(const Duration(seconds: 8));
      // Stopped while it was loading.
      if (asking.isCompleted) return true;
      await _player.resume();
      await Future.any([finished, asking.future]);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _read(String text, Completer<void> asking) async {
    try {
      await _tts.setLanguage('en-GB');
      await _tts.setSpeechRate(0.45);
      await _tts.awaitSpeakCompletion(true);
      // Some engines never report the end: go on after a generous reading time.
      final longest = Duration(seconds: 3 + text.split(' ').length);
      await Future.any([_tts.speak(text), asking.future, Future<void>.delayed(longest)]);
    } catch (_) {
      // No voice on this phone: the question is on the screen.
    }
  }

  @override
  Future<void> stop() async {
    final asking = _asking;
    _asking = null;
    if (asking == null) return;
    if (!asking.isCompleted) asking.complete();
    await _player.stop();
    await _tts.stop();
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _player.dispose();
  }
}

class DeviceSpeakingMockRecorder implements SpeakingMockRecorder {
  final AudioRecorder _recorder = AudioRecorder();

  /// Speech is clear at this rate, and two minutes stay under a megabyte.
  static const _config =
      RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 44100, numChannels: 1);

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final directory = await getTemporaryDirectory();
    final name = 'speaking_mock_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(_config, path: '${directory.path}/$name');
    return true;
  }

  @override
  Future<String?> stop() => _recorder.stop();

  @override
  Future<void> delete(String path) async {
    try {
      await File(path).delete();
    } catch (_) {
      // The system clears temporary files anyway.
    }
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}
