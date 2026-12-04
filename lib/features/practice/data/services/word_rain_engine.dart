import 'dart:math' as math;

import 'package:ustadia_user_app/features/practice/data/models/word_rain_word.dart';

/// Which words can be the answer. Distractors may come from any level.
enum WordRainLevel { a1, a2, b1, mixed }

extension WordRainLevelX on WordRainLevel {
  String get label => switch (this) {
        WordRainLevel.a1 => 'A1',
        WordRainLevel.a2 => 'A2',
        WordRainLevel.b1 => 'B1',
        WordRainLevel.mixed => 'Mix',
      };

  bool includes(WordRainWord word) => this == WordRainLevel.mixed || word.cefr == label;

  static WordRainLevel parse(String? value) => WordRainLevel.values
      .firstWhere((level) => level.name == value, orElse: () => WordRainLevel.a1);
}

/// ready: countdown before the first round. resolving: a short pause after a
/// round ends so the student sees what happened.
enum WordRainPhase { ready, playing, resolving, gameOver }

enum WordRainDropState { falling, correct, wrong, missed, faded }

enum WordRainTapOutcome { ignored, correct, wrong }

class WordRainConfig {
  final int lanes;
  final int lives;

  /// Fall speed in play-area heights per second.
  final double baseSpeed;
  final double speedPerStage;
  final double maxSpeed;

  /// Correct answers needed to reach the next stage (faster rain).
  final int correctPerStage;
  final double readyDuration;
  final double correctDelay;
  final double missDelay;

  /// A target is not repeated within this many rounds (when the pool allows).
  final int recentWindow;

  const WordRainConfig(
      {this.lanes = 3,
      this.lives = 3,
      this.baseSpeed = 0.13,
      this.speedPerStage = 0.02,
      this.maxSpeed = 0.32,
      this.correctPerStage = 5,
      this.readyDuration = 3,
      this.correctDelay = 0.7,
      this.missDelay = 1.6,
      this.recentWindow = 15});
}

class WordRainDrop {
  final int id;
  final WordRainWord word;
  final int lane;
  final bool isTarget;

  /// 0 is the top of the play area, 1 is the ground. Negative is above it.
  double y;
  WordRainDropState state;

  WordRainDrop(
      {required this.id,
      required this.word,
      required this.lane,
      required this.isTarget,
      required this.y,
      this.state = WordRainDropState.falling});

  bool get isFalling => state == WordRainDropState.falling;
}

class WordRainResult {
  final WordRainLevel level;
  final int score;
  final int correct;
  final int mistakes;
  final int missed;
  final int bestCombo;
  final int stage;
  final int elapsedSeconds;
  final List<WordRainWord> reviewWords;

  const WordRainResult(
      {required this.level,
      required this.score,
      required this.correct,
      required this.mistakes,
      required this.missed,
      required this.bestCombo,
      required this.stage,
      required this.elapsedSeconds,
      required this.reviewWords});

  int get attempts => correct + mistakes + missed;

  double get accuracy => attempts == 0 ? 0 : correct / attempts;
}

/// Word Rain rules, free of Flutter so they can be tested tick by tick.
///
/// Each round one definition is shown and [WordRainConfig.lanes] words fall:
/// the matching word and distractors that never share its meaning. Tapping the
/// match scores (more when it is still high up); tapping a distractor or
/// letting the match reach the ground costs a life.
class WordRainEngine {
  final List<WordRainWord> bank;
  final List<WordRainWord> targets;
  final WordRainLevel level;
  final WordRainConfig config;
  final math.Random random;

  WordRainPhase phase = WordRainPhase.ready;
  bool paused = false;
  double readyLeft;
  double resolveLeft = 0;
  double elapsed = 0;

  int score = 0;
  int lives;
  int combo = 0;
  int bestCombo = 0;
  int correct = 0;
  int mistakes = 0;
  int missed = 0;
  int round = 0;

  /// Points of the last correct answer, for the floating "+N".
  int lastPoints = 0;

  WordRainWord? target;
  final List<WordRainDrop> drops = [];
  final List<WordRainWord> reviewWords = [];
  final List<String> _recentTargets = [];
  int _nextDropId = 0;

  WordRainEngine(
      {required List<WordRainWord> bank,
      required this.level,
      this.config = const WordRainConfig(),
      math.Random? random})
      : bank = List.unmodifiable(bank),
        targets = List.unmodifiable(bank.where(level.includes)),
        random = random ?? math.Random(),
        lives = config.lives,
        readyLeft = config.readyDuration {
    if (this.bank.length < 2 || targets.isEmpty) {
      throw ArgumentError('Word Rain needs at least two words and one word for ${level.label}.');
    }
  }

  int get stage => 1 + correct ~/ config.correctPerStage;

  double get speed =>
      math.min(config.maxSpeed, config.baseSpeed + (stage - 1) * config.speedPerStage);

  int get readyCountdown => readyLeft <= 0 ? 0 : readyLeft.ceil();

  bool get isGameOver => phase == WordRainPhase.gameOver;

  WordRainDrop? get targetDrop {
    for (final drop in drops) {
      if (drop.isTarget) return drop;
    }
    return null;
  }

  WordRainResult get result => WordRainResult(
      level: level,
      score: score,
      correct: correct,
      mistakes: mistakes,
      missed: missed,
      bestCombo: bestCombo,
      stage: stage,
      elapsedSeconds: elapsed.round(),
      reviewWords: List.unmodifiable(reviewWords));

  /// Advances the game by [dt] seconds.
  void tick(double dt) {
    if (paused || dt <= 0) return;
    switch (phase) {
      case WordRainPhase.ready:
        readyLeft -= dt;
        if (readyLeft <= 0) {
          readyLeft = 0;
          _startRound();
        }
      case WordRainPhase.playing:
        elapsed += dt;
        _fall(dt);
      case WordRainPhase.resolving:
        elapsed += dt;
        resolveLeft -= dt;
        if (resolveLeft > 0) return;
        if (lives <= 0) {
          phase = WordRainPhase.gameOver;
        } else {
          _startRound();
        }
      case WordRainPhase.gameOver:
        return;
    }
  }

  WordRainTapOutcome tap(int dropId) {
    if (paused || phase != WordRainPhase.playing) return WordRainTapOutcome.ignored;
    WordRainDrop? drop;
    for (final item in drops) {
      if (item.id == dropId) drop = item;
    }
    if (drop == null || !drop.isFalling) return WordRainTapOutcome.ignored;

    if (drop.isTarget) {
      final stageBefore = stage;
      correct++;
      combo++;
      bestCombo = math.max(bestCombo, combo);
      final heightBonus = ((1 - drop.y.clamp(0.0, 1.0)) * 10).round();
      final comboBonus = math.min(combo - 1, 10) * 2;
      lastPoints = 10 + (stageBefore - 1) * 5 + heightBonus + comboBonus;
      score += lastPoints;
      drop.state = WordRainDropState.correct;
      _fadeOthers(drop);
      _resolve(config.correctDelay);
      return WordRainTapOutcome.correct;
    }

    mistakes++;
    combo = 0;
    lives = math.max(0, lives - 1);
    drop.state = WordRainDropState.wrong;
    _addReview(target);
    if (lives <= 0) _revealTarget();
    return WordRainTapOutcome.wrong;
  }

  void _fall(double dt) {
    final step = speed * dt;
    for (final drop in drops) {
      if (!drop.isFalling) continue;
      drop.y += step;
      if (drop.y < 1) continue;
      drop.y = 1;
      if (drop.isTarget) {
        missed++;
        combo = 0;
        lives = math.max(0, lives - 1);
        _addReview(drop.word);
        _revealTarget();
        return;
      }
      drop.state = WordRainDropState.faded;
    }
  }

  void _revealTarget() {
    final drop = targetDrop;
    if (drop != null) {
      drop.state = WordRainDropState.missed;
      _fadeOthers(drop);
    }
    _resolve(config.missDelay);
  }

  void _fadeOthers(WordRainDrop keep) {
    for (final drop in drops) {
      if (drop != keep && drop.isFalling) drop.state = WordRainDropState.faded;
    }
  }

  void _resolve(double delay) {
    phase = WordRainPhase.resolving;
    resolveLeft = delay;
  }

  void _addReview(WordRainWord? word) {
    if (word != null && !reviewWords.contains(word)) reviewWords.add(word);
  }

  void _startRound() {
    round++;
    drops.clear();
    final nextTarget = _pickTarget();
    target = nextTarget;
    final words = [nextTarget, ...pickDistractors(nextTarget, config.lanes - 1)];
    final lanes = List<int>.generate(config.lanes, (index) => index)..shuffle(random);
    // Staggered starts, so the words do not land at the same moment.
    final offsets = List<double>.generate(words.length, (index) => index * 0.14)..shuffle(random);
    for (var index = 0; index < words.length; index++) {
      drops.add(WordRainDrop(
          id: _nextDropId++,
          word: words[index],
          lane: lanes[index],
          isTarget: index == 0,
          y: -0.12 - offsets[index]));
    }
    phase = WordRainPhase.playing;
  }

  WordRainWord _pickTarget() {
    final fresh = targets.where((word) => !_recentTargets.contains(word.normalized)).toList();
    final pool = fresh.isEmpty ? targets : fresh;
    final picked = pool[random.nextInt(pool.length)];
    _recentTargets.add(picked.normalized);
    final window = math.min(config.recentWindow, targets.length - 1);
    while (_recentTargets.length > window) {
      _recentTargets.removeAt(0);
    }
    return picked;
  }

  /// Words that can never be a right answer for [target]: other meaning
  /// (cluster), not a synonym either way, not the same definition. Look-alike
  /// words come first, then the same part of speech and topic.
  List<WordRainWord> pickDistractors(WordRainWord target, int count) {
    final targetDefinition = WordRainWord.normalize(target.definition);
    final safe = bank
        .where((word) =>
            word.normalized != target.normalized &&
            word.cluster != target.cluster &&
            !target.normalizedSynonyms.contains(word.normalized) &&
            !word.normalizedSynonyms.contains(target.normalized) &&
            WordRainWord.normalize(word.definition) != targetDefinition)
        .toList();
    final tiers = [
      safe.where((word) =>
          target.normalizedConfusables.contains(word.normalized) ||
          word.normalizedConfusables.contains(target.normalized)),
      safe.where(
          (word) => word.partOfSpeech == target.partOfSpeech && word.domain == target.domain),
      safe.where((word) => word.partOfSpeech == target.partOfSpeech),
      safe,
    ];
    final picked = <WordRainWord>[];
    for (final tier in tiers) {
      final shuffled = tier.toList()..shuffle(random);
      for (final word in shuffled) {
        if (picked.length >= count) return picked;
        if (!picked.contains(word)) picked.add(word);
      }
    }
    return picked;
  }
}
