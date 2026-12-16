import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ustadia_user_app/core/network/dio_error_message.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/ielts_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';

class IeltsMockResultState extends Equatable {
  final IeltsMockSubmission submission;

  /// The feedback did not arrive in time: polling stopped, the student decides.
  final bool isSlow;
  final bool isRetrying;
  final String? errorMessage;

  const IeltsMockResultState(
      {required this.submission, this.isSlow = false, this.isRetrying = false, this.errorMessage});

  @override
  List<Object?> get props => [submission, isSlow, isRetrying, errorMessage];
}

/// Waits for the feedback of one submission.
class IeltsMockResultCubit extends Cubit<IeltsMockResultState> {
  static const pollInterval = Duration(seconds: 3);
  static const maxPolls = 30;

  final IeltsMockRemoteDataSource remote;
  Timer? _timer;
  int _polls = 0;

  IeltsMockResultCubit({required this.remote, required IeltsMockSubmission submission})
      : super(IeltsMockResultState(submission: submission)) {
    if (submission.isPending) _startPolling();
  }

  void _startPolling() {
    _polls = 0;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(pollInterval, _poll);
  }

  Future<void> _poll() async {
    _polls++;
    var submission = state.submission;
    try {
      submission = await remote.fetchSubmission(submission.id);
    } catch (_) {
      // A lost connection is not a failed assessment: ask again.
    }
    if (isClosed) return;
    final isSlow = submission.isPending && _polls >= maxPolls;
    emit(IeltsMockResultState(submission: submission, isSlow: isSlow));
    if (submission.isPending && !isSlow) _schedule();
  }

  /// Assesses a failed (or stuck) submission again. Does not use up the quota twice.
  Future<void> retry() async {
    if (state.isRetrying) return;
    _timer?.cancel();
    emit(
        IeltsMockResultState(submission: state.submission, isSlow: state.isSlow, isRetrying: true));
    try {
      final submission = await remote.retrySubmission(state.submission.id);
      if (isClosed) return;
      emit(IeltsMockResultState(submission: submission));
      if (submission.isPending) _startPolling();
    } catch (error) {
      if (isClosed) return;
      emit(IeltsMockResultState(
          submission: state.submission,
          isSlow: state.isSlow,
          errorMessage: DioErrorMessage.fromUnknown(error)));
    }
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
