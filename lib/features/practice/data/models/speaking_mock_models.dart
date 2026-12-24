import 'package:equatable/equatable.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_json.dart';

/// One speaking part: the examiner's questions, what the student has answered
/// and how long an answer should be.
class SpeakingMockFlow extends Equatable {
  final String? title;
  final List<SpeakingMockQuestion> questions;
  final SpeakingMockTiming timing;

  /// Part 2: what the cue card asks to talk about.
  final List<String> cueCard;

  const SpeakingMockFlow(
      {this.title,
      this.questions = const [],
      this.timing = const SpeakingMockTiming(),
      this.cueCard = const []});

  /// [json] is the `speaking-questions` answer, [task] the task itself.
  factory SpeakingMockFlow.fromJson(Map<String, dynamic> json,
      {Map<String, dynamic> task = const {}}) {
    final content = task['content'];
    final topics = jsonMaps(content is Map ? content['topics'] : null).toList();
    final advice = json['timeAdvice'];
    return SpeakingMockFlow(
        title: task['title']?.toString(),
        timing: advice is Map
            ? SpeakingMockTiming.fromJson(Map<String, dynamic>.from(advice))
            : const SpeakingMockTiming(),
        questions: jsonMaps(json['questions'])
            .map((question) => SpeakingMockQuestion.fromJson(question, topics))
            .toList(),
        // Parts 1 and 3 ask these items one by one; the card shows them together.
        cueCard: jsonInt(json['taskPart']) == 2
            ? [
                for (final (index, topic) in topics.indexed) ...[
                  if (index > 0) topic['title']?.toString() ?? '',
                  for (final item in jsonStrings(topic['items'])) '• $item'
                ]
              ].where((line) => line.isNotEmpty).toList()
            : const []);
  }

  int get answeredCount => questions.where((question) => question.isAnswered).length;
  bool get isDone => questions.isNotEmpty && answeredCount == questions.length;

  SpeakingMockFlow withAnswer(int number, String? answer) => SpeakingMockFlow(
      title: title,
      timing: timing,
      cueCard: cueCard,
      questions: questions
          .map((question) => question.number == number ? question.withAnswer(answer) : question)
          .toList());

  SpeakingMockFlow withoutAnswers() => SpeakingMockFlow(
      title: title,
      timing: timing,
      cueCard: cueCard,
      questions: questions.map((question) => question.withAnswer(null)).toList());

  @override
  List<Object?> get props => [title, questions, timing, cueCard];
}

class SpeakingMockQuestion extends Equatable {
  /// 1-based; answers are saved under it.
  final int number;

  /// Parts 1 and 3 group the questions by topic.
  final String? topic;

  /// What the student sees.
  final String text;

  /// What the examiner says.
  final String spoken;

  /// Recorded examiner; without it the phone reads [spoken].
  final String? audioUrl;

  /// What the backend heard in the student's recording.
  final String? answer;

  const SpeakingMockQuestion(
      {required this.number,
      this.topic,
      required this.text,
      String? spoken,
      this.audioUrl,
      this.answer})
      : spoken = spoken ?? text;

  factory SpeakingMockQuestion.fromJson(
      Map<String, dynamic> json, List<Map<String, dynamic>> topics) {
    final text = json['question']?.toString() ?? '';
    final topic = topics.elementAtOrNull(jsonInt(json['topicIndex']))?['title']?.toString();
    return SpeakingMockQuestion(
        number: jsonInt(json['number']),
        topic: topic == text ? null : topic,
        text: text,
        spoken: json['spoken']?.toString(),
        audioUrl: json['audioUrl']?.toString(),
        answer: json['answer']?.toString());
  }

  bool get isAnswered => answer?.trim().isNotEmpty ?? false;

  SpeakingMockQuestion withAnswer(String? answer) => SpeakingMockQuestion(
      number: number, topic: topic, text: text, spoken: spoken, audioUrl: audioUrl, answer: answer);

  @override
  List<Object?> get props => [number, topic, text, spoken, audioUrl, answer];
}

/// Seconds, as the exam paces each part.
class SpeakingMockTiming extends Equatable {
  /// Thinking time before the answer (Part 2).
  final int prepare;

  /// Below this the answer is too short.
  final int encourage;

  /// From here the answer is long enough.
  final int general;

  /// The examiner stops the answer.
  final int stop;

  const SpeakingMockTiming(
      {this.prepare = 0, this.encourage = 15, this.general = 30, this.stop = 45});

  factory SpeakingMockTiming.fromJson(Map<String, dynamic> json) => SpeakingMockTiming(
      prepare: jsonInt(json['prepare']),
      encourage: jsonInt(json['encourage'], fallback: 15),
      general: jsonInt(json['general'], fallback: 30),
      stop: jsonInt(json['stop'], fallback: 45));

  @override
  List<Object?> get props => [prepare, encourage, general, stop];
}
