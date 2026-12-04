import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_word.dart';

/// Loads the Word Rain word bank and keeps it in memory.
///
/// Admins edit the bank on the teacher site; [refresh] downloads it and keeps
/// a copy on the device. Until a download has worked (first run, offline) the
/// bank shipped with the app is used: the Word Forge words, which already
/// carry definitions, clusters (words with the same meaning) and confusables.
class WordRainWordsSource {
  static const assetPath = 'assets/word_forge/content/words.json';
  static const cacheKey = 'word_rain.words';
  static const versionKey = 'word_rain.words_version';

  /// The game needs a target and two distractors in every round.
  static const minWords = 3;

  final AssetBundle bundle;
  final SharedPreferences? preferences;

  /// `GET /students/word-rain/words`: `{version, words}`.
  final Future<Map<String, dynamic>> Function()? fetchRemote;

  Future<List<WordRainWord>>? _cache;

  WordRainWordsSource({AssetBundle? bundle, this.preferences, this.fetchRemote})
      : bundle = bundle ?? rootBundle;

  Future<List<WordRainWord>> load() => _cache ??= _load().catchError((Object error) {
        _cache = null;
        throw error;
      });

  Future<List<WordRainWord>> _load() async {
    final downloaded = _downloaded();
    if (downloaded != null) return downloaded;
    return parse(await bundle.loadString(assetPath));
  }

  /// The last downloaded bank, when there is a usable one.
  List<WordRainWord>? _downloaded() {
    final raw = preferences?.getString(cacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final words = parse(raw);
      return words.length >= minWords ? words : null;
    } catch (_) {
      return null;
    }
  }

  /// Downloads the bank. Returns true when [load] now gives a different list.
  /// Failures keep the current list: the game also works offline.
  Future<bool> refresh() async {
    final fetch = fetchRemote;
    final prefs = preferences;
    if (fetch == null || prefs == null) return false;
    try {
      final json = await fetch();
      final version = json['version']?.toString() ?? '';
      if (version.isNotEmpty && version == prefs.getString(versionKey) && _downloaded() != null) {
        return false;
      }
      final words = parseDecoded(json);
      // An almost empty bank (an admin hid everything) would make the game unplayable.
      if (words.length < minWords) return false;
      await prefs.setString(cacheKey, jsonEncode({'words': json['words']}));
      await prefs.setString(versionKey, version);
      _cache = Future.value(words);
      return true;
    } catch (_) {
      return false;
    }
  }

  static List<WordRainWord> parse(String raw) => parseDecoded(jsonDecode(raw));

  static List<WordRainWord> parseDecoded(dynamic decoded) {
    final items = decoded is Map<String, dynamic> ? decoded['words'] : decoded;
    if (items is! List) return const [];
    final seen = <String>{};
    final words = <WordRainWord>[];
    for (final item in items.whereType<Map<String, dynamic>>()) {
      final word = WordRainWord.fromJson(item);
      if (!word.isValid || !seen.add(word.normalized)) continue;
      words.add(word);
    }
    return words;
  }
}
