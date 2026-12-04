import 'package:ustadia_user_app/features/learn/data/datasources/learn_remote_data_source.dart';

abstract class LearnUnitsEvent {
  const LearnUnitsEvent();
}

class LearnUnitsRequested extends LearnUnitsEvent {
  final String lessonId;
  final int limit;

  const LearnUnitsRequested({required this.lessonId, this.limit = LearnRemoteDataSource.pageLimit});
}
