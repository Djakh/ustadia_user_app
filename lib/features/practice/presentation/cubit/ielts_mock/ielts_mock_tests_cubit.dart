import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/core/network/dio_error_message.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/ielts_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';

class IeltsMockTestsState extends Equatable {
  final Status status;
  final String? errorMessage;
  final List<IeltsMockSeries> series;
  final IeltsMockScores scores;

  const IeltsMockTestsState(
      {this.status = Status.initial,
      this.errorMessage,
      this.series = const [],
      this.scores = const IeltsMockScores()});

  @override
  List<Object?> get props => [status, errorMessage, series, scores];
}

class IeltsMockTestsCubit extends Cubit<IeltsMockTestsState> {
  final IeltsMockRemoteDataSource remote;
  final IeltsMockPart part;

  IeltsMockTestsCubit({required this.remote, required this.part})
      : super(const IeltsMockTestsState());

  /// Keeps what is on screen while it loads, so coming back from a task only
  /// updates the bands.
  Future<void> load() async {
    emit(IeltsMockTestsState(status: Status.loading, series: state.series, scores: state.scores));
    // Bands are extra: the list is useful without them.
    final scoresRequest = remote.fetchScores(part).catchError((Object _) => state.scores);
    try {
      final series = await remote.fetchSeries(part);
      final scores = await scoresRequest;
      if (isClosed) return;
      emit(IeltsMockTestsState(status: Status.success, series: series, scores: scores));
    } catch (error) {
      if (isClosed) return;
      emit(IeltsMockTestsState(
          status: Status.error,
          errorMessage: DioErrorMessage.fromUnknown(error),
          series: state.series,
          scores: state.scores));
    }
  }
}
