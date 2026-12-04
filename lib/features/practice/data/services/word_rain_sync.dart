import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_session.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_score_store.dart';

/// Reports finished Word Rain games to the backend (XP, leaderboard, best
/// scores across devices). The game itself stays offline: a game that cannot
/// be sent waits on the device and goes with the next upload.
class WordRainSync {
  static const pendingKey = 'word_rain.pending';

  /// Oldest games are dropped beyond this, so the queue cannot grow forever.
  static const maxPending = 50;

  final WordRainRemoteDataSource remote;
  final SharedPreferences preferences;
  final bool Function() isSignedIn;

  Future<Map<String, WordRainSubmission>> _lastFlush = Future.value(const {});

  WordRainSync({required this.remote, required this.preferences, required this.isSignedIn});

  List<WordRainSessionUpload> pending() {
    final raw = preferences.getString(pendingKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(WordRainSessionUpload.fromJson)
          .where((upload) => upload.clientSessionId.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _savePending(List<WordRainSessionUpload> uploads) {
    final kept = uploads.length > maxPending ? uploads.sublist(uploads.length - maxPending) : uploads;
    return preferences.setString(pendingKey, jsonEncode(kept.map((upload) => upload.toJson()).toList()));
  }

  Future<void> _remove(String clientSessionId) => _savePending(
      pending().where((upload) => upload.clientSessionId != clientSessionId).toList());

  /// Queues [result] and sends it with any earlier games. Returns what the
  /// backend gave for this game, or null when it could not be sent yet.
  Future<WordRainSubmission?> report(WordRainResult result) async {
    final upload = WordRainSessionUpload.fromResult(result);
    await _savePending([...pending(), upload]);
    final sent = await flush();
    return sent[upload.clientSessionId];
  }

  /// Sends queued games oldest first, one flush at a time. Stops at the first
  /// network failure; a game the backend rejects is dropped, as resending
  /// cannot change the answer.
  Future<Map<String, WordRainSubmission>> flush() {
    final next = _lastFlush.then((_) => _flushNow(), onError: (_) => _flushNow());
    _lastFlush = next.catchError((_) => const <String, WordRainSubmission>{});
    return next;
  }

  Future<Map<String, WordRainSubmission>> _flushNow() async {
    final sent = <String, WordRainSubmission>{};
    if (!isSignedIn()) return sent;
    for (final upload in pending()) {
      try {
        sent[upload.clientSessionId] = await remote.submitSession(upload);
        await _remove(upload.clientSessionId);
      } on DioException catch (error) {
        if (!_isRejected(error.response?.statusCode)) break;
        await _remove(upload.clientSessionId);
      } catch (_) {
        break;
      }
    }
    return sent;
  }

  /// 4xx answers other than auth, timeout and rate limit mean the game itself was refused.
  static bool _isRejected(int? status) =>
      status != null &&
      status >= 400 &&
      status < 500 &&
      status != 401 &&
      status != 403 &&
      status != 408 &&
      status != 429;

  /// Raises the bests in [store] to the backend's, e.g. a best set on another
  /// phone. Returns true when one changed.
  Future<bool> syncBests(WordRainScoreStore store) async {
    if (!isSignedIn()) return false;
    try {
      final stats = await remote.fetchStats();
      var changed = false;
      for (final entry in stats.bests.entries) {
        if (await store.mergeBest(entry.key, entry.value)) changed = true;
      }
      return changed;
    } catch (_) {
      return false;
    }
  }
}
