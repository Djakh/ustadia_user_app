import 'package:equatable/equatable.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_json.dart';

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
    final taskPart = jsonInt(json['taskPart'], fallback: 1);
    final table = content['table'];
    return WritingMockTask(
        taskPart: taskPart,
        title: json['title']?.toString(),
        prompt: jsonStrings(content['prompt']),
        imageUrl: content['imageUrl']?.toString(),
        table: table is Map ? WritingMockTable.fromJson(Map<String, dynamic>.from(table)) : null,
        minWords: jsonInt(content['minWords'], fallback: taskPart == 1 ? 150 : 250));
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
        columns: jsonStrings(json['columns']),
        rows: rows is List ? rows.map(jsonStrings).toList() : const []);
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
      timeSpentSeconds: jsonInt(json['timeSpentSeconds']));

  @override
  List<Object?> get props => [text, timeSpentSeconds];
}

final _wordCharacter = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Counts words the way the backend does: a lone dash is not a word.
int countWritingWords(String text) =>
    text.split(RegExp(r'\s+')).where((token) => token.contains(_wordCharacter)).length;
