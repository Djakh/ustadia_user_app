import 'package:ustadia_user_app/features/learn/data/datasources/learn_remote_data_source.dart';

abstract class LearnLessonsEvent {
  const LearnLessonsEvent();
}

class LearnLessonsRequested extends LearnLessonsEvent {
  final int limit;

  const LearnLessonsRequested({this.limit = LearnRemoteDataSource.pageLimit});
}
