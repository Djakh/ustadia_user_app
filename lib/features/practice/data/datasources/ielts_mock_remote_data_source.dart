import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/models/speaking_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/models/writing_mock_models.dart';

/// IELTS system practice, writing and speaking
/// (`/students/system-practice/ielts`).
class IeltsMockRemoteDataSource {
  final Dio dio;

  IeltsMockRemoteDataSource({required this.dio});

  static const _base = '/students/system-practice/ielts';

  /// Drafts, bands and pending feedback change between two reads.
  Options get _fresh =>
      CacheOptions(policy: CachePolicy.noCache, store: MemCacheStore()).toOptions();

  String _taskPath(IeltsMockTaskRef ref) =>
      '$_base/tests/${ref.seriesType}/${ref.seriesCode}/${ref.testNumber}'
      '/parts/${ref.part.name}/tasks/${ref.taskPart}';

  /// Published books that have at least one task of the [part].
  Future<List<IeltsMockSeries>> fetchSeries(IeltsMockPart part) async {
    final response = await dio.get('$_base/series', options: _fresh);
    return _list(response.data)
        .map((series) => IeltsMockSeries.fromJson(series, part))
        .where((series) => series.tests.isNotEmpty)
        .toList();
  }

  Future<IeltsMockScores> fetchScores(IeltsMockPart part) async {
    final response = await dio.get('$_base/me/scores', options: _fresh);
    return IeltsMockScores.fromJson(_map(response.data), part);
  }

  Future<WritingMockTask> fetchWritingTask(IeltsMockTaskRef ref) async {
    final response = await dio.get(_taskPath(ref), options: _fresh);
    return WritingMockTask.fromJson(_map(response.data));
  }

  Future<WritingMockDraft> fetchDraft(IeltsMockTaskRef ref) async {
    final response = await dio.get('${_taskPath(ref)}/answer', options: _fresh);
    return WritingMockDraft.fromJson(_map(response.data));
  }

  Future<void> saveDraft(IeltsMockTaskRef ref, WritingMockDraft draft) =>
      dio.put('${_taskPath(ref)}/answer',
          data: {'responseText': draft.text, 'timeSpentSeconds': draft.timeSpentSeconds});

  /// Newest first.
  Future<List<IeltsMockSubmission>> fetchSubmissions(IeltsMockTaskRef ref) async {
    final response = await dio.get('${_taskPath(ref)}/submissions', options: _fresh);
    return _list(response.data).map(IeltsMockSubmission.fromJson).toList();
  }

  /// The answer comes back as `pending`; poll [fetchSubmission] for the
  /// feedback. Speaking sends no [text]: the saved answers are assessed.
  Future<IeltsMockSubmission> submit(IeltsMockTaskRef ref, {String? text}) async {
    final response = await dio
        .post('${_taskPath(ref)}/submissions', data: {if (text != null) 'responseText': text});
    return IeltsMockSubmission.fromJson(_map(response.data));
  }

  Future<IeltsMockSubmission> fetchSubmission(String id) async {
    final response = await dio.get('$_base/me/submissions/$id', options: _fresh);
    return IeltsMockSubmission.fromJson(_map(response.data));
  }

  Future<IeltsMockSubmission> retrySubmission(String id) async {
    final response = await dio.post('$_base/me/submissions/$id/retry');
    return IeltsMockSubmission.fromJson(_map(response.data));
  }

  Future<IeltsMockQuota> fetchQuota(IeltsMockPart part) async {
    final response = await dio.get('$_base/me/quota/${part.name}', options: _fresh);
    return IeltsMockQuota.fromJson(_map(response.data));
  }

  /// Examiner questions with the answers given so far.
  Future<SpeakingMockFlow> fetchSpeakingFlow(IeltsMockTaskRef ref) async {
    final responses = await Future.wait([
      dio.get('${_taskPath(ref)}/speaking-questions', options: _fresh),
      dio.get(_taskPath(ref), options: _fresh),
    ]);
    return SpeakingMockFlow.fromJson(_map(responses[0].data), task: _map(responses[1].data));
  }

  /// Uploads the recording and returns what the backend heard.
  Future<String> answerSpeakingQuestion(IeltsMockTaskRef ref, int number, String filePath) async {
    final upload = await dio.post('/uploads',
        data: FormData.fromMap({'file': await MultipartFile.fromFile(filePath)}));
    final response = await dio.post('${_taskPath(ref)}/speaking-questions/$number/answer',
        data: {'recordingUrl': _map(upload.data)['url']},
        // Recognising two minutes of speech takes a while.
        options: Options(receiveTimeout: const Duration(seconds: 90)));
    return _map(response.data)['answer']?.toString() ?? '';
  }

  /// Forgets the saved answers of the task; submissions stay.
  Future<void> clearAnswers(IeltsMockTaskRef ref) => dio.delete('${_taskPath(ref)}/answer');

  Map<String, dynamic> _map(Object? data) =>
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};

  Iterable<Map<String, dynamic>> _list(Object? data) =>
      data is List ? data.whereType<Map>().map(Map<String, dynamic>.from) : const [];
}
