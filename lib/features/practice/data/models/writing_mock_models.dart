import 'package:equatable/equatable.dart';

/// IELTS Writing of the system practice: the tests admins publish, the task a
/// student answers and the examiner-style feedback the backend returns.

/// Address of one writing task, the same one the backend uses:
/// `academic / 21 / 1 / writing / 2`.
class WritingMockTaskRef extends Equatable {
  final String seriesType;
  final String seriesCode;
  final int testNumber;
  final int taskPart;

  const WritingMockTaskRef(
      {required this.seriesType,
      required this.seriesCode,
      required this.testNumber,
      required this.taskPart});

  @override
  List<Object?> get props => [seriesType, seriesCode, testNumber, taskPart];
}

class WritingMockSeries extends Equatable {
  final String type;
  final String code;
  final String title;
  final List<WritingMockTest> tests;

  const WritingMockSeries(
      {required this.type, required this.code, required this.title, this.tests = const []});

  /// Tests without a writing part are left out.
  factory WritingMockSeries.fromJson(Map<String, dynamic> json) => WritingMockSeries(
      type: json['seriesType']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      tests: _maps(json['tests'])
          .map(WritingMockTest.fromJson)
          .where((test) => test.taskParts.isNotEmpty)
          .toList());

  WritingMockTaskRef taskRef(WritingMockTest test, int taskPart) => WritingMockTaskRef(
      seriesType: type, seriesCode: code, testNumber: test.number, taskPart: taskPart);

  @override
  List<Object?> get props => [type, code, title, tests];
}

class WritingMockTest extends Equatable {
  final int number;
  final List<int> taskParts;

  const WritingMockTest({required this.number, this.taskParts = const []});

  factory WritingMockTest.fromJson(Map<String, dynamic> json) {
    final writing = _maps(json['parts']).where((part) => part['testPart'] == 'writing').firstOrNull;
    final parts = writing?['taskParts'];
    return WritingMockTest(
        number: _int(json['testNumber']),
        taskParts: parts is List ? parts.map(_int).toList() : const []);
  }

  @override
  List<Object?> get props => [number, taskParts];
}

/// Bands of every practised test, from `me/scores`.
class WritingMockScores extends Equatable {
  /// `academic-21-1` → the `writing` detail: `{ bandScore, task1, task2 }`.
  final Map<String, Map<String, dynamic>> byTest;

  const WritingMockScores([this.byTest = const {}]);

  factory WritingMockScores.fromJson(Map<String, dynamic> json) {
    final scores = json['scores'];
    if (scores is! Map) return const WritingMockScores();
    final byTest = <String, Map<String, dynamic>>{};
    scores.forEach((key, value) {
      final detail = value is Map ? value['detail'] : null;
      final writing = detail is Map ? detail['writing'] : null;
      if (writing is Map) byTest[key.toString()] = Map<String, dynamic>.from(writing);
    });
    return WritingMockScores(byTest);
  }

  Map<String, dynamic>? _test(WritingMockTaskRef ref) =>
      byTest['${ref.seriesType}-${ref.seriesCode}-${ref.testNumber}'];

  double? taskBand(WritingMockTaskRef ref) => _double(_test(ref)?['task${ref.taskPart}']);

  /// Band of the whole writing module: only once both tasks are assessed.
  double? writingBand(WritingMockTaskRef ref) => _double(_test(ref)?['bandScore']);

  @override
  List<Object?> get props => [byTest];
}

class WritingMockTask extends Equatable {
  final int taskPart;
  final String? title;

  /// Lines of the question paper.
  final List<String> prompt;
  final String? imageUrl;
  final WritingMockTable? table;
  final int minWords;

  const WritingMockTask(
      {required this.taskPart,
      this.title,
      this.prompt = const [],
      this.imageUrl,
      this.table,
      required this.minWords});

  factory WritingMockTask.fromJson(Map<String, dynamic> json) {
    final content =
        json['content'] is Map ? Map<String, dynamic>.from(json['content'] as Map) : const {};
    final taskPart = _int(json['taskPart'], fallback: 1);
    final table = content['table'];
    return WritingMockTask(
        taskPart: taskPart,
        title: json['title']?.toString(),
        prompt: _strings(content['prompt']),
        imageUrl: content['imageUrl']?.toString(),
        table: table is Map ? WritingMockTable.fromJson(Map<String, dynamic>.from(table)) : null,
        minWords: _int(content['minWords'], fallback: taskPart == 1 ? 150 : 250));
  }

  /// Time the exam gives for the task.
  Duration get duration => Duration(minutes: taskPart == 1 ? 20 : 40);

  @override
  List<Object?> get props => [taskPart, title, prompt, imageUrl, table, minWords];
}

class WritingMockTable extends Equatable {
  final String? title;
  final List<String> columns;
  final List<List<String>> rows;

  const WritingMockTable({this.title, this.columns = const [], this.rows = const []});

  factory WritingMockTable.fromJson(Map<String, dynamic> json) {
    final rows = json['rows'];
    return WritingMockTable(
        title: json['title']?.toString(),
        columns: _strings(json['columns']),
        rows: rows is List ? rows.map(_strings).toList() : const []);
  }

  @override
  List<Object?> get props => [title, columns, rows];
}

class WritingMockDraft extends Equatable {
  final String text;
  final int timeSpentSeconds;

  const WritingMockDraft({this.text = '', this.timeSpentSeconds = 0});

  factory WritingMockDraft.fromJson(Map<String, dynamic> json) => WritingMockDraft(
      text: json['responseText']?.toString() ?? '',
      timeSpentSeconds: _int(json['timeSpentSeconds']));

  @override
  List<Object?> get props => [text, timeSpentSeconds];
}

enum WritingMockSubmissionStatus {
  pending,
  evaluated,
  failed;

  static WritingMockSubmissionStatus from(Object? value) =>
      values.where((status) => status.name == value).firstOrNull ?? pending;
}

class WritingMockSubmission extends Equatable {
  final String id;
  final int version;
  final int wordCount;
  final WritingMockSubmissionStatus status;
  final double? bandScore;

  /// Criterion key (`taskAchievement`, `lexicalResource`, ...) → band, in the
  /// order the backend gives them.
  final Map<String, double> criteria;
  final String feedback;
  final List<String> strengths;
  final List<String> weaknesses;
  final DateTime? createdAt;

  const WritingMockSubmission(
      {required this.id,
      this.version = 1,
      this.wordCount = 0,
      this.status = WritingMockSubmissionStatus.pending,
      this.bandScore,
      this.criteria = const {},
      this.feedback = '',
      this.strengths = const [],
      this.weaknesses = const [],
      this.createdAt});

  factory WritingMockSubmission.fromJson(Map<String, dynamic> json) {
    final criteria = <String, double>{};
    if (json['criteria'] is Map) {
      (json['criteria'] as Map).forEach((key, value) {
        final band = _double(value);
        if (band != null) criteria[key.toString()] = band;
      });
    }
    return WritingMockSubmission(
        id: json['id']?.toString() ?? '',
        version: _int(json['version'], fallback: 1),
        wordCount: _int(json['wordCount']),
        status: WritingMockSubmissionStatus.from(json['status']),
        bandScore: _double(json['bandScore']),
        criteria: criteria,
        feedback: json['feedback']?.toString() ?? '',
        strengths: _strings(json['strengths']),
        weaknesses: _strings(json['weaknesses']),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal());
  }

  bool get isPending => status == WritingMockSubmissionStatus.pending;
  bool get isEvaluated => status == WritingMockSubmissionStatus.evaluated;
  bool get isFailed => status == WritingMockSubmissionStatus.failed;

  @override
  List<Object?> get props => [
        id,
        version,
        wordCount,
        status,
        bandScore,
        criteria,
        feedback,
        strengths,
        weaknesses,
        createdAt
      ];
}

/// How many assessments the student may still ask for.
class WritingMockQuota extends Equatable {
  final bool isAvailable;
  final int used;
  final int limit;
  final DateTime? availableAgainAt;

  const WritingMockQuota(
      {this.isAvailable = true, this.used = 0, this.limit = 0, this.availableAgainAt});

  factory WritingMockQuota.fromJson(Map<String, dynamic> json) => WritingMockQuota(
      isAvailable: json['isQuotaAvailable'] != false,
      used: _int(json['used']),
      limit: _int(json['limit']),
      availableAgainAt: DateTime.tryParse(json['availableAgainAt']?.toString() ?? '')?.toLocal());

  int get left => (limit - used).clamp(0, limit);

  @override
  List<Object?> get props => [isAvailable, used, limit, availableAgainAt];
}

final _wordCharacter = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Counts words the way the backend does: a lone dash is not a word.
int countWritingWords(String text) =>
    text.split(RegExp(r'\s+')).where((token) => token.contains(_wordCharacter)).length;

Iterable<Map<String, dynamic>> _maps(Object? value) =>
    value is List ? value.whereType<Map>().map(Map<String, dynamic>.from) : const [];

List<String> _strings(Object? value) =>
    value is List ? value.map((item) => item?.toString() ?? '').toList() : const [];

int _int(Object? value, {int fallback = 0}) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? fallback;

double? _double(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');
