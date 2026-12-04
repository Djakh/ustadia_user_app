/// A vocabulary word used by Word Rain.
///
/// Read from the shipped word bank (`assets/word_forge/content/words.json`), so
/// the game works offline and needs no backend.
class WordRainWord {
  final String text;
  final String definition;
  final String partOfSpeech;
  final String cefr;
  final String cluster;
  final String domain;
  final List<String> synonyms;
  final List<String> confusables;
  final List<String> examples;

  WordRainWord(
      {required this.text,
      required this.definition,
      this.partOfSpeech = '',
      this.cefr = '',
      String? cluster,
      this.domain = '',
      this.synonyms = const [],
      this.confusables = const [],
      this.examples = const []})
      : cluster = cluster == null || cluster.isEmpty ? normalize(text) : cluster;

  late final String normalized = normalize(text);
  late final Set<String> normalizedSynonyms = synonyms.map(normalize).toSet();
  late final Set<String> normalizedConfusables = confusables.map(normalize).toSet();

  bool get isValid => text.trim().isNotEmpty && definition.trim().isNotEmpty;

  static String normalize(String value) => value.trim().toLowerCase();

  factory WordRainWord.fromJson(Map<String, dynamic> json) => WordRainWord(
      text: json['text']?.toString() ?? '',
      definition: json['definition']?.toString() ?? '',
      partOfSpeech: json['pos']?.toString() ?? '',
      cefr: json['cefr']?.toString().toUpperCase() ?? '',
      cluster: json['cluster']?.toString(),
      domain: json['domain']?.toString() ?? '',
      synonyms: _strings(json['synonyms']),
      confusables: _strings(json['confusables']),
      examples: _strings(json['examples']));

  static List<String> _strings(Object? value) => value is List
      ? value.map((item) => item?.toString() ?? '').where((item) => item.isNotEmpty).toList()
      : const [];

  @override
  bool operator ==(Object other) => other is WordRainWord && other.normalized == normalized;

  @override
  int get hashCode => normalized.hashCode;
}
