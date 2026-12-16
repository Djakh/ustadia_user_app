import 'dart:async';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/core/network/dio_error_message.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/ielts_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/models/writing_mock_models.dart';

enum WritingMockDraftStatus { none, saving, saved, failed }

class WritingMockTaskState extends Equatable {
  final Status status;
  final String? errorMessage;
  final WritingMockTask? task;

  /// Draft to put into the editor when the task opens.
  final String initialText;
  final List<IeltsMockSubmission> submissions;
  final IeltsMockQuota quota;
  final WritingMockDraftStatus draftStatus;
  final bool isSubmitting;

  /// Seconds on the clock when this attempt started.
  final int remainingSeconds;

  /// Grows with every submission, so the clock starts over.
  final int attempt;

  const WritingMockTaskState(
      {this.status = Status.initial,
      this.errorMessage,
      this.task,
      this.initialText = '',
      this.submissions = const [],
      this.quota = const IeltsMockQuota(),
      this.draftStatus = WritingMockDraftStatus.none,
      this.isSubmitting = false,
      this.remainingSeconds = 0,
      this.attempt = 0});

  WritingMockTaskState copyWith(
          {Status? status,
          String? errorMessage,
          WritingMockTask? task,
          String? initialText,
          List<IeltsMockSubmission>? submissions,
          IeltsMockQuota? quota,
          WritingMockDraftStatus? draftStatus,
          bool? isSubmitting,
          int? remainingSeconds,
          int? attempt}) =>
      WritingMockTaskState(
          status: status ?? this.status,
          errorMessage: errorMessage,
          task: task ?? this.task,
          initialText: initialText ?? this.initialText,
          submissions: submissions ?? this.submissions,
          quota: quota ?? this.quota,
          draftStatus: draftStatus ?? this.draftStatus,
          isSubmitting: isSubmitting ?? this.isSubmitting,
          remainingSeconds: remainingSeconds ?? this.remainingSeconds,
          attempt: attempt ?? this.attempt);

  @override
  List<Object?> get props => [
        status,
        errorMessage,
        task,
        initialText,
        submissions,
        quota,
        draftStatus,
        isSubmitting,
        remainingSeconds,
        attempt
      ];
}

/// One writing task: loads it with the saved draft, keeps the draft safe while
/// the student types and sends the answer for assessment.
class WritingMockTaskCubit extends Cubit<WritingMockTaskState> {
  static const saveDelay = Duration(seconds: 2);

  /// The backend keeps shorter answers as drafts.
  static const minWordsToSubmit = 10;

  /// The backend refuses longer answers.
  static const maxWordsToSubmit = 1000;

  final IeltsMockRemoteDataSource remote;
  final IeltsMockTaskRef ref;

  Timer? _saveTimer;

  /// Typed but not saved yet.
  String? _unsavedText;
  Future<void>? _saving;
  int _spentBefore = 0;
  DateTime _startedAt = clock.now();

  WritingMockTaskCubit({required this.remote, required this.ref})
      : super(const WritingMockTaskState());

  int get _spentSeconds => _spentBefore + clock.now().difference(_startedAt).inSeconds;

  Future<void> load() async {
    emit(state.copyWith(status: Status.loading));
    try {
      final results = await Future.wait<Object>([
        remote.fetchWritingTask(ref),
        remote.fetchDraft(ref),
        remote.fetchSubmissions(ref),
        remote.fetchQuota(ref.part),
      ]);
      if (isClosed) return;
      final task = results[0] as WritingMockTask;
      final draft = results[1] as WritingMockDraft;
      // An unfinished draft goes on with the time that was left.
      _startClock(spent: draft.text.trim().isEmpty ? 0 : draft.timeSpentSeconds);
      emit(state.copyWith(
          status: Status.success,
          task: task,
          initialText: draft.text,
          submissions: results[2] as List<IeltsMockSubmission>,
          quota: results[3] as IeltsMockQuota,
          remainingSeconds: _remaining(task)));
    } catch (error) {
      if (isClosed) return;
      emit(state.copyWith(status: Status.error, errorMessage: DioErrorMessage.fromUnknown(error)));
    }
  }

  void _startClock({required int spent}) {
    _spentBefore = spent;
    _startedAt = clock.now();
  }

  int _remaining(WritingMockTask task) =>
      (task.duration.inSeconds - _spentBefore).clamp(0, task.duration.inSeconds);

  void onTextChanged(String text) {
    _unsavedText = text;
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDelay, saveDraft);
  }

  /// Saves what is typed now. Saves run one after another, so an older text
  /// never lands on top of a newer one.
  Future<void> saveDraft() {
    _saveTimer?.cancel();
    return _saving ??= _saveLoop().whenComplete(() => _saving = null);
  }

  Future<void> _saveLoop() async {
    while (_unsavedText != null) {
      final text = _unsavedText!;
      _unsavedText = null;
      _emitDraft(WritingMockDraftStatus.saving);
      try {
        await remote.saveDraft(ref, WritingMockDraft(text: text, timeSpentSeconds: _spentSeconds));
        _emitDraft(WritingMockDraftStatus.saved);
      } catch (_) {
        // Kept for the next change, the next pause or closing the page.
        _unsavedText ??= text;
        _emitDraft(WritingMockDraftStatus.failed);
        return;
      }
    }
  }

  void _emitDraft(WritingMockDraftStatus status) {
    if (!isClosed) emit(state.copyWith(draftStatus: status));
  }

  /// Sends the answer; null when it was not accepted (see `errorMessage`).
  Future<IeltsMockSubmission?> submit(String text) async {
    if (state.isSubmitting) return null;
    emit(state.copyWith(isSubmitting: true));
    // The submission stores the text itself: a late draft must not follow it.
    _saveTimer?.cancel();
    _unsavedText = null;
    await _saving;
    _unsavedText = null;
    try {
      final submission = await remote.submit(ref, text: text);
      _startClock(spent: 0);
      if (isClosed) return submission;
      emit(state.copyWith(
          isSubmitting: false,
          submissions: [submission, ...state.submissions],
          draftStatus: WritingMockDraftStatus.none,
          remainingSeconds: _remaining(state.task!),
          attempt: state.attempt + 1));
      // The next visit starts with a full clock.
      _unsavedText = text;
      unawaited(saveDraft());
      return submission;
    } catch (error) {
      _unsavedText = text;
      if (isClosed) return null;
      emit(state.copyWith(isSubmitting: false, errorMessage: DioErrorMessage.fromUnknown(error)));
      unawaited(saveDraft());
      unawaited(refresh());
      return null;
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
  Future<void> close() {
    unawaited(saveDraft());
    return super.close();
  }
}
