import 'dart:math';

import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';

/// A finished game waiting to be reported to the backend. Kept on the device
/// until it is sent, so games played offline still count.
class WordRainSessionUpload {
  /// Generated once per game: a retried upload is counted only once.
  final String clientSessionId;
  final WordRainLevel level;
  final int score;
  final int correct;
  final int mistakes;
  final int missed;
  final int bestCombo;
  final int elapsedSeconds;
  final List<String> reviewWords;

  const WordRainSessionUpload(
      {required this.clientSessionId,
      required this.level,
      required this.score,
      required this.correct,
      required this.mistakes,
      required this.missed,
      required this.bestCombo,
      required this.elapsedSeconds,
      required this.reviewWords});

  factory WordRainSessionUpload.fromResult(WordRainResult result, {Random? random}) =>
      WordRainSessionUpload(
          clientSessionId: newSessionId(random),
          level: result.level,
          score: result.score,
          correct: result.correct,
          mistakes: result.mistakes,
          missed: result.missed,
          bestCombo: result.bestCombo,
          elapsedSeconds: result.elapsedSeconds,
          reviewWords: result.reviewWords.map((word) => word.text).toList());

  factory WordRainSessionUpload.fromJson(Map<String, dynamic> json) => WordRainSessionUpload(
      clientSessionId: json['clientSessionId']?.toString() ?? '',
      level: WordRainLevelX.parse(json['level']?.toString()),
      score: _toInt(json['score']),
      correct: _toInt(json['correct']),
      mistakes: _toInt(json['mistakes']),
      missed: _toInt(json['missed']),
      bestCombo: _toInt(json['bestCombo']),
      elapsedSeconds: _toInt(json['elapsedSeconds']),
      reviewWords: (json['reviewWords'] as List<dynamic>? ?? []).map((word) => '$word').toList());

  Map<String, dynamic> toJson() => {
        'clientSessionId': clientSessionId,
        'level': level.name,
        'score': score,
        'correct': correct,
        'mistakes': mistakes,
        'missed': missed,
        'bestCombo': bestCombo,
        'elapsedSeconds': elapsedSeconds,
        'reviewWords': reviewWords,
      };

  /// A random (version 4) UUID, which is what the backend expects.
  static String newSessionId([Random? random]) {
    final source = random ?? Random.secure();
    final bytes = List<int>.generate(16, (_) => source.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}

/// Where a reported game stands right after the game.
enum WordRainReportStatus {
  /// The backend took it: [WordRainReport.submission] has the XP.
  sent,

  /// No connection: it waits on the device for the next upload.
  offline,

  /// The backend did not answer properly (not deployed yet, server error,
  /// signed out): it waits on the device and is sent later.
  later,

  /// The backend refused this game; it earns no XP.
  notCounted,
}

/// The outcome of reporting one game.
class WordRainReport {
  final WordRainReportStatus status;
  final WordRainSubmission? submission;

  const WordRainReport(this.status, [this.submission]);
}

/// What the backend gave for a reported game.
class WordRainSubmission {
  final int xpAwarded;
  final int bestScore;
  final bool isNewBest;
  final int dailyXpEarned;
  final int dailyXpCap;

  const WordRainSubmission(
      {required this.xpAwarded,
      required this.bestScore,
      required this.isNewBest,
      required this.dailyXpEarned,
      required this.dailyXpCap});

  /// No XP because today's Word Rain XP is used up.
  bool get reachedDailyCap => xpAwarded == 0 && dailyXpCap > 0 && dailyXpEarned >= dailyXpCap;

  factory WordRainSubmission.fromJson(Map<String, dynamic> json) {
    final daily = json['dailyXp'] as Map<String, dynamic>? ?? const {};
    return WordRainSubmission(
        xpAwarded: _toInt(json['xpAwarded']),
        bestScore: _toInt(json['bestScore']),
        isNewBest: json['isNewBest'] == true,
        dailyXpEarned: _toInt(daily['earned']),
        dailyXpCap: _toInt(daily['cap']));
  }
}

/// The student's Word Rain record on the backend, across all devices.
class WordRainServerStats {
  final Map<WordRainLevel, int> bests;
  final int gamesPlayed;

  const WordRainServerStats({required this.bests, required this.gamesPlayed});

  factory WordRainServerStats.fromJson(Map<String, dynamic> json) {
    final bests = json['bests'] as Map<String, dynamic>? ?? const {};
    return WordRainServerStats(bests: {
      for (final level in WordRainLevel.values)
        if (bests.containsKey(level.name)) level: _toInt(bests[level.name]),
    }, gamesPlayed: _toInt(json['gamesPlayed']));
  }
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? 0;
}
