import 'dart:async';

import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/core/network/api_url_resolver.dart';
import 'package:ustadia_user_app/core/network/dio_error_message.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/ielts_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/models/speaking_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/services/speaking_mock_audio.dart';
import 'package:ustadia_user_app/injection_container.dart';

enum SpeakingMockPhase {
  /// The question waits to be asked.
  idle,

  /// The examiner is speaking.
  asking,

  /// Thinking time of Part 2.
  preparing,

  /// The question was asked: the microphone waits.
  ready,
  recording,

  /// The answer is being sent and written down.
  saving,

  /// The answer could not be sent; the recording is kept.
  unsent
}

class SpeakingMockTaskState extends Equatable {
  final Status status;
  final String? errorMessage;
  final SpeakingMockFlow flow;
  final int index;
  final SpeakingMockPhase phase;

  /// Left while preparing, passed while recording.
  final int seconds;
  final List<IeltsMockSubmission> submissions;
  final IeltsMockQuota quota;
  final bool isSubmitting;

  const SpeakingMockTaskState(
      {this.status = Status.initial,
      this.errorMessage,
      this.flow = const SpeakingMockFlow(),
      this.index = 0,
      this.phase = SpeakingMockPhase.idle,
      this.seconds = 0,
      this.submissions = const [],
      this.quota = const IeltsMockQuota(),
      this.isSubmitting = false});

  SpeakingMockQuestion? get question => flow.questions.elementAtOrNull(index);

  /// Nothing is being said, recorded or sent.
  bool get isFree => switch (phase) {
        SpeakingMockPhase.recording || SpeakingMockPhase.saving => false,
        _ => !isSubmitting
      };

  /// Every question is answered and no new answer is on its way.
  bool get canSubmit =>
      flow.isDone && phase == SpeakingMockPhase.idle && !isSubmitting && quota.isAvailable;

  SpeakingMockTaskState copyWith(
          {Status? status,
          String? errorMessage,
          SpeakingMockFlow? flow,
          int? index,
          SpeakingMockPhase? phase,
          int? seconds,
          List<IeltsMockSubmission>? submissions,
          IeltsMockQuota? quota,
          bool? isSubmitting}) =>
      SpeakingMockTaskState(
          status: status ?? this.status,
          errorMessage: errorMessage,
          flow: flow ?? this.flow,
          index: index ?? this.index,
          phase: phase ?? this.phase,
          seconds: seconds ?? this.seconds,
          submissions: submissions ?? this.submissions,
          quota: quota ?? this.quota,
          isSubmitting: isSubmitting ?? this.isSubmitting);

  @override
  List<Object?> get props =>
      [status, errorMessage, flow, index, phase, seconds, submissions, quota, isSubmitting];
}

/// One speaking part, question by question: the examiner asks, the student
/// answers into the microphone, the backend writes the answer down. When every
/// question has an answer the part is sent for assessment.
class SpeakingMockTaskCubit extends Cubit<SpeakingMockTaskState> {
  final IeltsMockRemoteDataSource remote;
  final SpeakingMockExaminer examiner;
  final SpeakingMockRecorder recorder;
  final IeltsMockTaskRef ref;

  Timer? _timer;

  /// Recording that has not reached the backend.
  String? _unsentPath;

  /// Grows with every question asked, so a stopped one changes nothing later.
  int _asked = 0;
  bool _isStarting = false;

  SpeakingMockTaskCubit(
      {required this.remote, required this.examiner, required this.recorder, required this.ref})
      : super(const SpeakingMockTaskState());

  Future<void> load() async {
    emit(state.copyWith(status: Status.loading));
    try {
      final results = await Future.wait<Object>([
        remote.fetchSpeakingFlow(ref),
        remote.fetchSubmissions(ref),
        remote.fetchQuota(ref.part),
      ]);
      if (isClosed) return;
      final flow = results[0] as SpeakingMockFlow;
      emit(state.copyWith(
          status: Status.success,
          flow: flow,
          index: _firstUnanswered(flow) ?? 0,
          submissions: results[1] as List<IeltsMockSubmission>,
          quota: results[2] as IeltsMockQuota));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(status: Status.error, errorMessage: DioErrorMessage.fromUnknown(error)));
    }
  }

  int? _firstUnanswered(SpeakingMockFlow flow, {int from = 0}) {
    final index = flow.questions.indexWhere((question) => !question.isAnswered, from);
    return index < 0 ? null : index;
  }

  /// --- Examiner ---

  Future<void> ask() async {
    final question = state.question;
    if (question == null || !state.isFree) return;
    _timer?.cancel();
    final asked = ++_asked;
    _dropUnsent();
    emit(state.copyWith(phase: SpeakingMockPhase.asking));
    await examiner.ask(
        audioUrl: question.audioUrl == null
            ? null
            : resolveApiAssetUrl(question.audioUrl, baseUrl: apiBaseUrl),
        text: question.spoken);
    if (isClosed || asked != _asked || state.phase != SpeakingMockPhase.asking) return;
    _afterQuestion();
  }

  /// The student heard enough.
  Future<void> skipAsking() async {
    if (state.phase != SpeakingMockPhase.asking) return;
    _asked++;
    _afterQuestion();
    await examiner.stop();
  }

  void _afterQuestion() {
    final prepare = state.flow.timing.prepare;
    if (prepare <= 0) return emit(state.copyWith(phase: SpeakingMockPhase.ready));
    emit(state.copyWith(phase: SpeakingMockPhase.preparing, seconds: prepare));
    _everySecond((passed) {
      final left = prepare - passed;
      if (left > 0) return emit(state.copyWith(seconds: left));
      _timer?.cancel();
      emit(state.copyWith(phase: SpeakingMockPhase.ready, seconds: 0));
    });
  }

  /// Counts by the clock: timers stand still while the app is in the background.
  void _everySecond(void Function(int passed) onSecond) {
    _timer?.cancel();
    final startedAt = clock.now();
    _timer = Timer.periodic(
        const Duration(seconds: 1), (_) => onSecond(clock.now().difference(startedAt).inSeconds));
  }

  /// --- Answer ---

  Future<void> startRecording() async {
    final canRecord = switch (state.phase) {
      SpeakingMockPhase.ready || SpeakingMockPhase.preparing || SpeakingMockPhase.unsent => true,
      _ => false
    };
    if (!canRecord || _isStarting) return;
    _isStarting = true;
    try {
      final isAllowed = await recorder.start();
      if (isClosed) return;
      if (!isAllowed) {
        return emit(state.copyWith(errorMessage: 'Microphone permission is required.'));
      }
      _dropUnsent();
      final stop = state.flow.timing.stop;
      emit(state.copyWith(phase: SpeakingMockPhase.recording, seconds: 0));
      _everySecond((passed) {
        emit(state.copyWith(seconds: passed.clamp(0, stop)));
        // The examiner stops you at the limit.
        if (passed >= stop) stopRecording();
      });
    } catch (_) {
      if (!isClosed) emit(state.copyWith(errorMessage: 'The microphone could not be started.'));
    } finally {
      _isStarting = false;
    }
  }

  Future<void> stopRecording() async {
    if (state.phase != SpeakingMockPhase.recording) return;
    _timer?.cancel();
    emit(state.copyWith(phase: SpeakingMockPhase.saving));
    String? path;
    try {
      path = await recorder.stop();
    } catch (_) {
      // Handled as an empty recording.
    }
    if (isClosed) return;
    if (path == null || path.isEmpty) {
      return emit(state.copyWith(
          phase: SpeakingMockPhase.ready, errorMessage: 'The microphone could not be started.'));
    }
    _unsentPath = path;
    await _send(path);
  }

  Future<void> sendAgain() async {
    final path = _unsentPath;
    if (path == null || state.phase != SpeakingMockPhase.unsent) return;
    emit(state.copyWith(phase: SpeakingMockPhase.saving));
    await _send(path);
  }

  Future<void> _send(String path) async {
    final number = state.question!.number;
    try {
      final answer = await remote.answerSpeakingQuestion(ref, number, path);
      _dropUnsent();
      if (isClosed) return;
      emit(state.copyWith(
          phase: SpeakingMockPhase.idle, flow: state.flow.withAnswer(number, answer)));
    } catch (error) {
      if (isClosed) return;
      final status = error is DioException ? error.response?.statusCode : null;
      // No speech in it: sending the same recording again would not help.
      final isUseless = status == 422;
      if (isUseless) _dropUnsent();
      emit(state.copyWith(
          phase: isUseless ? SpeakingMockPhase.ready : SpeakingMockPhase.unsent,
          errorMessage: switch (status) {
            422 => 'No speech was recognised. Try again, a little closer to the microphone.',
            429 => 'Too many recordings in an hour. Wait a little and send it again.',
            _ => DioErrorMessage.fromUnknown(error)
          }));
    }
  }

  void _dropUnsent() {
    final path = _unsentPath;
    _unsentPath = null;
    if (path != null) unawaited(recorder.delete(path));
  }

  /// A call or another app takes the microphone: keep what was said.
  Future<void> pause() async {
    await skipAsking();
    await stopRecording();
  }

  /// --- Questions ---

  Future<void> select(int index) async {
    if (index != state.index) await _show(index);
  }

  /// Changed their mind about recording the question again.
  Future<void> keepAnswer() => _show(state.index);

  Future<void> _show(int index) async {
    if (!state.isFree || _isStarting) return;
    _timer?.cancel();
    _asked++;
    _dropUnsent();
    emit(state.copyWith(index: index, phase: SpeakingMockPhase.idle, seconds: 0));
    await examiner.stop();
  }

  /// The next question without an answer, or the first one that was skipped.
  Future<void> next() async {
    final index = _firstUnanswered(state.flow, from: state.index) ?? _firstUnanswered(state.flow);
    if (index != null) await select(index);
  }

  /// --- Assessment ---

  /// Null when the answers were not accepted (see `errorMessage`).
  Future<IeltsMockSubmission?> submit() async {
    if (!state.canSubmit) return null;
    emit(state.copyWith(isSubmitting: true));
    try {
      final submission = await remote.submit(ref);
      if (isClosed) return submission;
      emit(state.copyWith(isSubmitting: false, submissions: [submission, ...state.submissions]));
      return submission;
    } catch (error) {
      if (isClosed) return null;
      emit(state.copyWith(isSubmitting: false, errorMessage: DioErrorMessage.fromUnknown(error)));
      unawaited(refresh());
      return null;
    }
  }

  /// Clears the answers for a new attempt.
  Future<void> startOver() async {
    if (!state.isFree) return;
    _asked++;
    _timer?.cancel();
    _dropUnsent();
    emit(state.copyWith(isSubmitting: true, phase: SpeakingMockPhase.idle));
    unawaited(examiner.stop());
    try {
      await remote.clearAnswers(ref);
      if (isClosed) return;
      emit(state.copyWith(isSubmitting: false, flow: state.flow.withoutAnswers(), index: 0));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isSubmitting: false, errorMessage: DioErrorMessage.fromUnknown(error)));
    }
  }

  /// Fresh feedback and quota, e.g. after the result page.
  Future<void> refresh() async {
    try {
      final (submissions, quota) =
          await (remote.fetchSubmissions(ref), remote.fetchQuota(ref.part)).wait;
      if (!isClosed) emit(state.copyWith(submissions: submissions, quota: quota));
    } catch (_) {
      // What is on screen stays.
    }
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    _asked++;
    unawaited(examiner.dispose());
    if (state.phase == SpeakingMockPhase.recording) {
      // Leaving in the middle of an answer drops it.
      final path = await recorder.stop().catchError((Object _) => null);
      if (path != null) await recorder.delete(path);
    } else if (state.phase == SpeakingMockPhase.unsent) {
      _dropUnsent();
    }
    unawaited(recorder.dispose());
    return super.close();
  }
}
