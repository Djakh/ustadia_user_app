import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/core/network/dio_error_message.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/writing_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/writing_mock_models.dart';

class WritingMockTestsState extends Equatable {
  final Status status;
  final String? errorMessage;
  final List<WritingMockSeries> series;
  final WritingMockScores scores;

  const WritingMockTestsState(
      {this.status = Status.initial,
      this.errorMessage,
      this.series = const [],
      this.scores = const WritingMockScores()});

  @override
  List<Object?> get props => [status, errorMessage, series, scores];
}

class WritingMockTestsCubit extends Cubit<WritingMockTestsState> {
  final WritingMockRemoteDataSource remote;

  WritingMockTestsCubit({required this.remote}) : super(const WritingMockTestsState());

  /// Keeps what is on screen while it loads, so coming back from a task only
  /// updates the bands.
  Future<void> load() async {
    emit(WritingMockTestsState(status: Status.loading, series: state.series, scores: state.scores));
    // Bands are extra: the list is useful without them.
    final scoresRequest = remote.fetchScores().catchError((Object _) => state.scores);
    try {
      final series = await remote.fetchSeries();
      final scores = await scoresRequest;
      if (isClosed) return;
      emit(WritingMockTestsState(status: Status.success, series: series, scores: scores));
    } catch (error) {
      if (isClosed) return;
      emit(WritingMockTestsState(
          status: Status.error,
          errorMessage: DioErrorMessage.fromUnknown(error),
          series: state.series,
          scores: state.scores));
    }
  }
}
