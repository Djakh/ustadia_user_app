import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_word.dart';

/// Loads the Word Rain word bank once and keeps it in memory.
///
/// The bank is shared with Word Forge: it already carries definitions,
/// clusters (words with the same meaning) and confusables, which is exactly
/// what is needed to build fair distractors.
class WordRainWordsSource {
  static const assetPath = 'assets/word_forge/content/words.json';

  final AssetBundle bundle;
  Future<List<WordRainWord>>? _cache;

  WordRainWordsSource({AssetBundle? bundle}) : bundle = bundle ?? rootBundle;

  Future<List<WordRainWord>> load() => _cache ??= _load().catchError((Object error) {
        _cache = null;
        throw error;
      });

  Future<List<WordRainWord>> _load() async {
    final raw = await bundle.loadString(assetPath);
    return parse(raw);
  }

  static List<WordRainWord> parse(String raw) {
    final decoded = jsonDecode(raw);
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
