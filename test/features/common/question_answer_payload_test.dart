import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ustadia_user_app/features/assignments/data/datasources/assignments_remote_data_source.dart';
import 'package:ustadia_user_app/features/common/data/datasources/user_remote_data_source.dart';
import 'package:ustadia_user_app/features/common/data/models/section_model/section_model.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/section_question_answer_bloc/section_question_answer_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/section_question_answer_bloc/section_question_answer_event.dart';
import 'package:ustadia_user_app/features/dashboard/data/services/current_unit_store.dart';
import 'package:ustadia_user_app/features/learn/data/datasources/learn_remote_data_source.dart';
import 'package:ustadia_user_app/features/mock_exam/data/datasources/mock_exam_remote_data_source.dart';
import 'package:ustadia_user_app/features/profile/data/services/profile_statistics_store.dart';

void main() {
  late QuestionAnswerBloc bloc;

  setUp(() {
    final dio = Dio();
    final learn = LearnRemoteDataSource(dio: dio);
    bloc = QuestionAnswerBloc(
      learnRemoteDataSource: learn,
      assignmentsRemoteDataSource: AssignmentsRemoteDataSource(dio: dio),
      mockExamRemoteDataSource: MockExamRemoteDataSource(dio: dio),
      profileStatisticsStore: ProfileStatisticsStore(userRemoteDataSource: UserRemoteDataSource(dio: dio)),
      currentUnitStore: CurrentUnitStore(learnRemoteDataSource: learn),
    );
  });

  tearDown(() => bloc.close());

  const openAnswer = QuestionAnswerSubmitted(
    sectionId: 's1',
    questionId: 'q1',
    userInputText: ' essay ',
    userAudioId: 'audio-1',
    userFileId: 'file-1',
  );

  // Keys must match the backend DTOs once v2 maps camelCase to snake_case:
  // unknown keys are stripped by the ValidationPipe whitelist.
  test('mock exam open answer uses AnswerDto keys', () {
    expect(bloc.buildMockExamAnswerPayload(openAnswer), {
      'questionId': 'q1',
      'answerText': 'essay',
      'audioFileId': 'audio-1',
      'fileId': 'file-1',
    });
  });

  test('assignment open answer uses SubmitAssignmentAnswerDto keys', () {
    expect(bloc.buildAssignmentAnswersPayload(openAnswer), [
      {'questionId': 'q1', 'answerText': 'essay', 'audioFileId': 'audio-1', 'fileId': 'file-1'},
    ]);
  });

  test('lesson open answer uses SubmitLessonUnitAnswersDto keys', () {
    expect(bloc.buildLessonAnswersPayload(openAnswer), [
      {'questionId': 'q1', 'userInputText': 'essay', 'userAudioId': 'audio-1', 'userFileId': 'file-1'},
    ]);
  });

  test('choice and blank answers', () {
    expect(
        bloc.buildMockExamAnswerPayload(
            const QuestionAnswerSubmitted(sectionId: 's1', questionId: 'q1', answerId: 'a1')),
        {'questionId': 'q1', 'selectedAnswerId': 'a1'});
    expect(
        bloc.buildAssignmentAnswersPayload(const QuestionAnswerSubmitted(
            sectionId: 's1', questionId: 'q1', answerIds: ['a1'], source: SectionSource.assignment)),
        [
          {'questionId': 'q1', 'selectedAnswerId': 'a1'}
        ]);
    expect(
        bloc.buildLessonAnswersPayload(
            const QuestionAnswerSubmitted(sectionId: 's1', questionId: 'q1', answerId: 'a1')),
        [
          {'questionId': 'q1', 'answerId': 'a1'}
        ]);
  });
}
