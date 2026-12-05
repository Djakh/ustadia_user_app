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

  Future<_Flush> _lastFlush = Future.value(const _Flush());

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

  /// Queues [result] and sends it with any earlier games. Says whether the
  /// backend took it (with the XP), or why it waits or earns nothing.
  Future<WordRainReport> report(WordRainResult result) async {
    final upload = WordRainSessionUpload.fromResult(result);
    await _savePending([...pending(), upload]);
    final flushed = await _flush();
    final id = upload.clientSessionId;
    final submission = flushed.sent[id];
    if (submission != null) return WordRainReport(WordRainReportStatus.sent, submission);
    if (flushed.rejected.contains(id)) return const WordRainReport(WordRainReportStatus.notCounted);
    return WordRainReport(flushed.stoppedBy ?? WordRainReportStatus.later);
  }

  /// Sends queued games oldest first, one flush at a time. Returns what the
  /// backend gave for each game it took.
  Future<Map<String, WordRainSubmission>> flush() async => (await _flush()).sent;

  Future<_Flush> _flush() {
    final next = _lastFlush.then((_) => _flushNow(), onError: (_) => _flushNow());
    _lastFlush = next.catchError((_) => const _Flush());
    return next;
  }

  /// Stops at the first failure that may pass (no connection, server error);
  /// a game the backend refuses is dropped, as resending cannot change the answer.
  Future<_Flush> _flushNow() async {
    final sent = <String, WordRainSubmission>{};
    final rejected = <String>{};
    if (!isSignedIn()) return const _Flush(stoppedBy: WordRainReportStatus.later);
    for (final upload in pending()) {
      try {
        sent[upload.clientSessionId] = await remote.submitSession(upload);
        await _remove(upload.clientSessionId);
      } on DioException catch (error) {
        if (!_isRejected(error.response?.statusCode)) {
          return _Flush(sent: sent, rejected: rejected, stoppedBy: _waitReason(error));
        }
        rejected.add(upload.clientSessionId);
        await _remove(upload.clientSessionId);
      } catch (error) {
        return _Flush(sent: sent, rejected: rejected, stoppedBy: _waitReason(error));
      }
    }
    return _Flush(sent: sent, rejected: rejected);
  }

  /// No answer at all means no connection; any answer means the device is
  /// online and the backend is the one to wait for.
  static WordRainReportStatus _waitReason(Object error) {
    if (error is DioException && error.response == null) {
      switch (error.type) {
        case DioExceptionType.connectionError:
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return WordRainReportStatus.offline;
        default:
          break;
      }
    }
    return WordRainReportStatus.later;
  }

  /// 4xx answers mean the game itself was refused, except auth, a missing
  /// route (a backend without Word Rain yet), timeout and rate limit.
  static bool _isRejected(int? status) =>
      status != null &&
      status >= 400 &&
      status < 500 &&
      status != 401 &&
      status != 403 &&
      status != 404 &&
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

/// One pass over the queue.
class _Flush {
  final Map<String, WordRainSubmission> sent;
  final Set<String> rejected;

  /// Why the pass stopped before the end of the queue, if it did.
  final WordRainReportStatus? stoppedBy;

  const _Flush({this.sent = const {}, this.rejected = const {}, this.stoppedBy});
}
