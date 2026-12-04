import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';

/// Best scores and the last chosen level, kept on the device.
class WordRainScoreStore {
  static const _bestKeyPrefix = 'word_rain.best.';
  static const _levelKey = 'word_rain.level';
  static const _soundKey = 'word_rain.sound';

  final SharedPreferences preferences;

  WordRainScoreStore({required this.preferences});

  int bestScore(WordRainLevel level) => preferences.getInt('$_bestKeyPrefix${level.name}') ?? 0;

  /// Saves [score] when it beats the best one. Returns true for a new best.
  Future<bool> submit(WordRainLevel level, int score) async {
    if (score <= 0 || score <= bestScore(level)) return false;
    await preferences.setInt('$_bestKeyPrefix${level.name}', score);
    return true;
  }

  /// Raises the best of [level] to [score] (a best from the backend) without
  /// counting it as a new best. Returns true when it changed.
  Future<bool> mergeBest(WordRainLevel level, int score) async {
    if (score <= bestScore(level)) return false;
    await preferences.setInt('$_bestKeyPrefix${level.name}', score);
    return true;
  }

  WordRainLevel lastLevel() => WordRainLevelX.parse(preferences.getString(_levelKey));

  Future<void> saveLevel(WordRainLevel level) => preferences.setString(_levelKey, level.name);

  bool isSoundOn() => preferences.getBool(_soundKey) ?? true;

  Future<void> setSoundOn(bool value) => preferences.setBool(_soundKey, value);
}
