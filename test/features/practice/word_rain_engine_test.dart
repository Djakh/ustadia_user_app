import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_words_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_word.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';

List<WordRainWord> shippedWords() =>
    WordRainWordsSource.parse(File(WordRainWordsSource.assetPath).readAsStringSync());

WordRainEngine playingEngine(
    {WordRainLevel level = WordRainLevel.mixed, int seed = 1, WordRainConfig? config}) {
  final engine = WordRainEngine(
      bank: shippedWords(),
      level: level,
      random: Random(seed),
      config: config ?? const WordRainConfig());
  engine.tick(engine.config.readyDuration);
  return engine;
}

WordRainDrop target(WordRainEngine engine) => engine.drops.firstWhere((drop) => drop.isTarget);

WordRainDrop distractor(WordRainEngine engine) =>
    engine.drops.firstWhere((drop) => !drop.isTarget && drop.isFalling);

/// Lets the target fall to the ground.
void letTargetLand(WordRainEngine engine) {
  var guard = 0;
  while (engine.phase == WordRainPhase.playing && guard++ < 10000) {
    engine.tick(0.05);
  }
}

void main() {
  group('word bank', () {
    test('shipped bank parses into unique, complete words', () {
      final words = shippedWords();
      expect(words.length, greaterThan(150));
      expect(words.map((word) => word.normalized).toSet().length, words.length);
      expect(words.every((word) => word.isValid), isTrue);
      for (final level in [WordRainLevel.a1, WordRainLevel.a2, WordRainLevel.b1]) {
        expect(words.where(level.includes), isNotEmpty, reason: level.label);
      }
    });

    test('parse skips broken and duplicate entries', () {
      final words = WordRainWordsSource.parse('''
        {"words": [
          {"text": "big", "definition": "large in size"},
          {"text": "Big", "definition": "duplicate"},
          {"text": "", "definition": "no text"},
          {"text": "small"},
          "not a map"
        ]}''');
      expect(words.map((word) => word.text), ['big']);
    });
  });

  group('distractors', () {
    test('every word gets enough distractors and none of them is also correct', () {
      final words = shippedWords();
      final engine = WordRainEngine(bank: words, level: WordRainLevel.mixed, random: Random(7));
      for (final word in words) {
        final picked = engine.pickDistractors(word, 2);
        expect(picked.length, 2, reason: word.text);
        expect(picked.toSet().length, 2, reason: word.text);
        for (final other in picked) {
          expect(other.normalized, isNot(word.normalized));
          expect(other.cluster, isNot(word.cluster), reason: '${word.text} / ${other.text}');
          expect(word.normalizedSynonyms.contains(other.normalized), isFalse,
              reason: '${word.text} / ${other.text}');
          expect(other.normalizedSynonyms.contains(word.normalized), isFalse,
              reason: '${word.text} / ${other.text}');
          expect(WordRainWord.normalize(other.definition),
              isNot(WordRainWord.normalize(word.definition)));
        }
      }
    });

    test('look-alike words are preferred', () {
      final big = WordRainWord(
          text: 'loose', definition: 'not tight', partOfSpeech: 'adjective', confusables: ['lose']);
      final bank = [
        big,
        WordRainWord(text: 'lose', definition: 'to stop having something', partOfSpeech: 'verb'),
        WordRainWord(text: 'red', definition: 'the colour of blood', partOfSpeech: 'adjective'),
        WordRainWord(text: 'tall', definition: 'high', partOfSpeech: 'adjective'),
      ];
      final engine = WordRainEngine(bank: bank, level: WordRainLevel.mixed, random: Random(3));
      expect(engine.pickDistractors(big, 1).single.text, 'lose');
    });
  });

  group('rounds', () {
    test('needs a word for the chosen level', () {
      final bank = [
        WordRainWord(text: 'big', definition: 'large', cefr: 'A1'),
        WordRainWord(text: 'small', definition: 'little', cefr: 'A1'),
      ];
      expect(() => WordRainEngine(bank: bank, level: WordRainLevel.b1), throwsArgumentError);
    });

    test('counts down, then drops one target and distractors in separate lanes', () {
      final engine =
          WordRainEngine(bank: shippedWords(), level: WordRainLevel.a1, random: Random(2));
      expect(engine.phase, WordRainPhase.ready);
      expect(engine.readyCountdown, 3);
      engine.tick(1.2);
      expect(engine.readyCountdown, 2);
      expect(engine.tap(0), WordRainTapOutcome.ignored);
      engine.tick(2);

      expect(engine.phase, WordRainPhase.playing);
      expect(engine.drops.length, 3);
      expect(engine.drops.where((drop) => drop.isTarget).length, 1);
      expect(engine.drops.map((drop) => drop.lane).toSet(), {0, 1, 2});
      expect(engine.drops.every((drop) => drop.y < 0), isTrue);
      expect(target(engine).word, engine.target);
      expect(engine.target!.cefr, 'A1');
    });

    test('a correct tap scores, builds a combo and starts the next round', () {
      final engine = playingEngine();
      final firstTarget = engine.target;
      expect(engine.tap(target(engine).id), WordRainTapOutcome.correct);

      expect(engine.correct, 1);
      expect(engine.combo, 1);
      expect(engine.score, engine.lastPoints);
      expect(engine.score, greaterThanOrEqualTo(10));
      expect(target(engine).state, WordRainDropState.correct);
      expect(
          engine.drops
              .where((drop) => !drop.isTarget)
              .every((drop) => drop.state == WordRainDropState.faded),
          isTrue);
      expect(engine.phase, WordRainPhase.resolving);
      expect(engine.tap(target(engine).id), WordRainTapOutcome.ignored);

      engine.tick(engine.config.correctDelay);
      expect(engine.phase, WordRainPhase.playing);
      expect(engine.round, 2);
      expect(engine.target, isNot(firstTarget));

      engine.tap(target(engine).id);
      expect(engine.combo, 2);
      expect(engine.bestCombo, 2);
    });

    test('answering higher up is worth more', () {
      final early = playingEngine(seed: 5);
      final late = playingEngine(seed: 5);
      while (target(late).y < 0.8) {
        late.tick(0.05);
      }
      early.tap(target(early).id);
      late.tap(target(late).id);
      expect(early.lastPoints, greaterThan(late.lastPoints));
    });

    test('a wrong tap costs a life, resets the combo and keeps the round going', () {
      final engine = playingEngine();
      engine.tap(target(engine).id);
      engine.tick(engine.config.correctDelay);
      final wrong = distractor(engine);

      expect(engine.tap(wrong.id), WordRainTapOutcome.wrong);
      expect(engine.lives, 2);
      expect(engine.combo, 0);
      expect(engine.mistakes, 1);
      expect(wrong.state, WordRainDropState.wrong);
      expect(engine.phase, WordRainPhase.playing);
      expect(target(engine).isFalling, isTrue);
      expect(engine.reviewWords, [engine.target]);
      expect(engine.tap(wrong.id), WordRainTapOutcome.ignored);
    });

    test('a landed target costs a life and is revealed', () {
      final engine = playingEngine();
      letTargetLand(engine);

      expect(engine.missed, 1);
      expect(engine.lives, 2);
      expect(target(engine).state, WordRainDropState.missed);
      expect(target(engine).y, 1);
      expect(engine.phase, WordRainPhase.resolving);
      expect(engine.reviewWords, [engine.target]);
    });

    test('the game ends after the last life', () {
      final engine = playingEngine();
      for (var life = 0; life < 3; life++) {
        letTargetLand(engine);
        engine.tick(engine.config.missDelay);
      }
      expect(engine.isGameOver, isTrue);
      expect(engine.lives, 0);
      expect(engine.result.missed, 3);
      expect(engine.result.accuracy, 0);
      expect(engine.result.reviewWords.length, 3);

      final score = engine.score;
      engine.tick(10);
      expect(engine.score, score);
    });

    test('the last life lost on a wrong tap reveals the answer, then ends', () {
      final engine = playingEngine(config: const WordRainConfig(lives: 1));
      engine.tap(distractor(engine).id);
      expect(target(engine).state, WordRainDropState.missed);
      expect(engine.phase, WordRainPhase.resolving);
      engine.tick(engine.config.missDelay);
      expect(engine.isGameOver, isTrue);
    });

    test('rain speeds up every few correct answers, up to a limit', () {
      final engine = playingEngine();
      final startSpeed = engine.speed;
      for (var answer = 0; answer < engine.config.correctPerStage; answer++) {
        engine.tap(target(engine).id);
        engine.tick(engine.config.correctDelay);
      }
      expect(engine.stage, 2);
      expect(engine.speed, greaterThan(startSpeed));

      engine.correct = 1000;
      expect(engine.speed, engine.config.maxSpeed);
    });

    test('pause freezes the rain and ignores taps', () {
      final engine = playingEngine();
      final drop = target(engine);
      final y = drop.y;
      engine.paused = true;
      engine.tick(1);
      expect(drop.y, y);
      expect(engine.tap(drop.id), WordRainTapOutcome.ignored);
      engine.paused = false;
      engine.tick(1);
      expect(drop.y, greaterThan(y));
    });

    test('targets do not repeat within the recent window', () {
      final engine = playingEngine(level: WordRainLevel.a1, seed: 11);
      final seen = <String>[];
      for (var round = 0; round < 30; round++) {
        seen.add(engine.target!.normalized);
        engine.tap(target(engine).id);
        engine.tick(engine.config.correctDelay);
      }
      final window = engine.config.recentWindow;
      for (var index = 0; index < seen.length; index++) {
        final recent = seen.sublist(max(0, index - window), index);
        expect(recent.contains(seen[index]), isFalse, reason: 'round $index: ${seen[index]}');
      }
    });
  });
}
