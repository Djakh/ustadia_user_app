import 'package:equatable/equatable.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_json.dart';

/// What Writing mock and Speaking mock share: the tests admins publish, the
/// student's submissions with their examiner-style feedback, bands and quota.

/// Module of the test that the AI examiner assesses.
enum IeltsMockPart { writing, speaking }

/// Address of one task, the same one the backend uses:
/// `academic / 21 / 1 / writing / 2`.
class IeltsMockTaskRef extends Equatable {
  final IeltsMockPart part;
  final String seriesType;
  final String seriesCode;
  final int testNumber;
  final int taskPart;

  const IeltsMockTaskRef(
      {required this.part,
      required this.seriesType,
      required this.seriesCode,
      required this.testNumber,
      required this.taskPart});

  @override
  List<Object?> get props => [part, seriesType, seriesCode, testNumber, taskPart];
}

class IeltsMockSeries extends Equatable {
  final String type;
  final String code;
  final String title;
  final List<IeltsMockTest> tests;

  const IeltsMockSeries(
      {required this.type, required this.code, required this.title, this.tests = const []});

  /// Tests without this [part] are left out.
  factory IeltsMockSeries.fromJson(Map<String, dynamic> json, IeltsMockPart part) =>
      IeltsMockSeries(
          type: json['seriesType']?.toString() ?? '',
          code: json['code']?.toString() ?? '',
          title: json['title']?.toString() ?? '',
          tests: jsonMaps(json['tests'])
              .map((test) => IeltsMockTest.fromJson(test, part))
              .where((test) => test.taskParts.isNotEmpty)
              .toList());

  IeltsMockTaskRef taskRef(IeltsMockPart part, IeltsMockTest test, int taskPart) =>
      IeltsMockTaskRef(
          part: part,
          seriesType: type,
          seriesCode: code,
          testNumber: test.number,
          taskPart: taskPart);

  @override
  List<Object?> get props => [type, code, title, tests];
}

class IeltsMockTest extends Equatable {
  final int number;
  final List<int> taskParts;

  const IeltsMockTest({required this.number, this.taskParts = const []});

  factory IeltsMockTest.fromJson(Map<String, dynamic> json, IeltsMockPart part) {
    final module =
        jsonMaps(json['parts']).where((item) => item['testPart'] == part.name).firstOrNull;
    final parts = module?['taskParts'];
    return IeltsMockTest(
        number: jsonInt(json['testNumber']),
        taskParts: parts is List ? parts.map(jsonInt).toList() : const []);
  }

  @override
  List<Object?> get props => [number, taskParts];
}

/// Bands of every practised test, from `me/scores`.
class IeltsMockScores extends Equatable {
  /// `academic-21-1` → detail of the module: `{ bandScore, task1, task2 }`.
  final Map<String, Map<String, dynamic>> byTest;

  const IeltsMockScores([this.byTest = const {}]);

  factory IeltsMockScores.fromJson(Map<String, dynamic> json, IeltsMockPart part) {
    final scores = json['scores'];
    if (scores is! Map) return const IeltsMockScores();
    final byTest = <String, Map<String, dynamic>>{};
    scores.forEach((key, value) {
      final detail = value is Map ? value['detail'] : null;
      final module = detail is Map ? detail[part.name] : null;
      if (module is Map) byTest[key.toString()] = Map<String, dynamic>.from(module);
    });
    return IeltsMockScores(byTest);
  }

  Map<String, dynamic>? _test(IeltsMockTaskRef ref) =>
      byTest['${ref.seriesType}-${ref.seriesCode}-${ref.testNumber}'];

  double? taskBand(IeltsMockTaskRef ref) => jsonDouble(_test(ref)?['task${ref.taskPart}']);

  /// Band of the whole module: only once all its tasks are assessed.
  double? moduleBand(IeltsMockTaskRef ref) => jsonDouble(_test(ref)?['bandScore']);

  @override
  List<Object?> get props => [byTest];
}

enum IeltsMockSubmissionStatus {
  pending,
  evaluated,
  failed;

  static IeltsMockSubmissionStatus from(Object? value) =>
      values.where((status) => status.name == value).firstOrNull ?? pending;
}

class IeltsMockSubmission extends Equatable {
  final String id;
  final int version;

  /// The essay, or the questions and answers of Speaking as text.
  final String responseText;
  final int wordCount;
  final IeltsMockSubmissionStatus status;
  final double? bandScore;

  /// Criterion key (`taskAchievement`, `lexicalResource`, ...) → band, in the
  /// order the backend gives them.
  final Map<String, double> criteria;
  final String feedback;
  final List<String> strengths;
  final List<String> weaknesses;
  final DateTime? createdAt;

  const IeltsMockSubmission(
      {required this.id,
      this.version = 1,
      this.responseText = '',
      this.wordCount = 0,
      this.status = IeltsMockSubmissionStatus.pending,
      this.bandScore,
      this.criteria = const {},
      this.feedback = '',
      this.strengths = const [],
      this.weaknesses = const [],
      this.createdAt});

  factory IeltsMockSubmission.fromJson(Map<String, dynamic> json) {
    final criteria = <String, double>{};
    if (json['criteria'] is Map) {
      (json['criteria'] as Map).forEach((key, value) {
        final band = jsonDouble(value);
        if (band != null) criteria[key.toString()] = band;
      });
    }
    return IeltsMockSubmission(
        id: json['id']?.toString() ?? '',
        version: jsonInt(json['version'], fallback: 1),
        responseText: json['responseText']?.toString() ?? '',
        wordCount: jsonInt(json['wordCount']),
        status: IeltsMockSubmissionStatus.from(json['status']),
        bandScore: jsonDouble(json['bandScore']),
        criteria: criteria,
        feedback: json['feedback']?.toString() ?? '',
        strengths: jsonStrings(json['strengths']),
        weaknesses: jsonStrings(json['weaknesses']),
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal());
  }

  bool get isPending => status == IeltsMockSubmissionStatus.pending;
  bool get isEvaluated => status == IeltsMockSubmissionStatus.evaluated;
  bool get isFailed => status == IeltsMockSubmissionStatus.failed;

  @override
  List<Object?> get props => [
        id,
        version,
        responseText,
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
class IeltsMockQuota extends Equatable {
  final bool isAvailable;
  final int used;
  final int limit;
  final DateTime? availableAgainAt;

  const IeltsMockQuota(
      {this.isAvailable = true, this.used = 0, this.limit = 0, this.availableAgainAt});

  factory IeltsMockQuota.fromJson(Map<String, dynamic> json) => IeltsMockQuota(
      isAvailable: json['isQuotaAvailable'] != false,
      used: jsonInt(json['used']),
      limit: jsonInt(json['limit']),
      availableAgainAt: DateTime.tryParse(json['availableAgainAt']?.toString() ?? '')?.toLocal());

  int get left => (limit - used).clamp(0, limit);

  @override
  List<Object?> get props => [isAvailable, used, limit, availableAgainAt];
}
