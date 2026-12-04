import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_words_source.dart';

/// The bank shipped with the app, kept small for the test.
class FakeBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = utf8.encode(jsonEncode({'words': words(['big', 'small', 'hot'])}));
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

List<Map<String, dynamic>> words(List<String> texts, {String cefr = 'A1'}) => [
      for (final text in texts)
        {'text': text, 'pos': 'adjective', 'cefr': cefr, 'definition': 'meaning of $text'},
    ];

void main() {
  late SharedPreferences preferences;
  late Map<String, dynamic> Function() server;
  late int calls;

  WordRainWordsSource source() => WordRainWordsSource(
      bundle: FakeBundle(),
      preferences: preferences,
      fetchRemote: () async {
        calls++;
        return server();
      });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    calls = 0;
    server = () => {
          'version': 'v1',
          'words': [...words(['loose', 'lose', 'tight']), ...words(['borrow'], cefr: 'B1')],
        };
  });

  test('uses the shipped words until the bank has been downloaded', () async {
    final words = await source().load();
    expect(words.map((word) => word.text), ['big', 'small', 'hot']);
  });

  test('a downloaded bank replaces the shipped one and is kept for next time', () async {
    final first = source();
    expect(await first.refresh(), isTrue);
    expect((await first.load()).map((word) => word.text), ['loose', 'lose', 'tight', 'borrow']);
    expect((await first.load()).last.cefr, 'B1');

    // A new app start, offline: the copy on the device is used.
    server = () => throw Exception('offline');
    final second = source();
    expect(await second.refresh(), isFalse);
    expect((await second.load()).map((word) => word.text), ['loose', 'lose', 'tight', 'borrow']);
  });

  test('the same version changes nothing; a new one replaces the words', () async {
    final bank = source();
    await bank.refresh();
    expect(await bank.refresh(), isFalse);

    server = () => {'version': 'v2', 'words': words(['quick', 'slow', 'fast', 'late'])};
    expect(await bank.refresh(), isTrue);
    expect((await bank.load()).map((word) => word.text), ['quick', 'slow', 'fast', 'late']);
    expect(calls, 3);
  });

  test('a bank too small to play is ignored', () async {
    server = () => {'version': 'v9', 'words': words(['alone', 'pair'])};
    final bank = source();
    expect(await bank.refresh(), isFalse);
    expect((await bank.load()).map((word) => word.text), ['big', 'small', 'hot']);
  });

  test('without a backend only the shipped words are used', () async {
    final bank = WordRainWordsSource(bundle: FakeBundle());
    expect(await bank.refresh(), isFalse);
    expect(await bank.load(), hasLength(3));
  });
}
