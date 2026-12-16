import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:ustadia_user_app/features/practice/data/models/writing_mock_models.dart';

/// IELTS system practice, writing part (`/students/system-practice/ielts`).
class WritingMockRemoteDataSource {
  final Dio dio;

  WritingMockRemoteDataSource({required this.dio});

  static const _base = '/students/system-practice/ielts';

  /// Drafts, bands and pending feedback change between two reads.
  Options get _fresh =>
      CacheOptions(policy: CachePolicy.noCache, store: MemCacheStore()).toOptions();

  String _taskPath(WritingMockTaskRef ref) =>
      '$_base/tests/${ref.seriesType}/${ref.seriesCode}/${ref.testNumber}'
      '/parts/writing/tasks/${ref.taskPart}';

  /// Published books that have at least one writing task.
  Future<List<WritingMockSeries>> fetchSeries() async {
    final response = await dio.get('$_base/series', options: _fresh);
    return _list(response.data)
        .map(WritingMockSeries.fromJson)
        .where((series) => series.tests.isNotEmpty)
        .toList();
  }

  Future<WritingMockScores> fetchScores() async {
    final response = await dio.get('$_base/me/scores', options: _fresh);
    return WritingMockScores.fromJson(_map(response.data));
  }

  Future<WritingMockTask> fetchTask(WritingMockTaskRef ref) async {
    final response = await dio.get(_taskPath(ref), options: _fresh);
    return WritingMockTask.fromJson(_map(response.data));
  }

  Future<WritingMockDraft> fetchDraft(WritingMockTaskRef ref) async {
    final response = await dio.get('${_taskPath(ref)}/answer', options: _fresh);
    return WritingMockDraft.fromJson(_map(response.data));
  }

  Future<void> saveDraft(WritingMockTaskRef ref, WritingMockDraft draft) =>
      dio.put('${_taskPath(ref)}/answer',
          data: {'responseText': draft.text, 'timeSpentSeconds': draft.timeSpentSeconds});

  /// Newest first.
  Future<List<WritingMockSubmission>> fetchSubmissions(WritingMockTaskRef ref) async {
    final response = await dio.get('${_taskPath(ref)}/submissions', options: _fresh);
    return _list(response.data).map(WritingMockSubmission.fromJson).toList();
  }

  /// The answer comes back as `pending`; poll [fetchSubmission] for the feedback.
  Future<WritingMockSubmission> submit(WritingMockTaskRef ref, String text) async {
    final response = await dio.post('${_taskPath(ref)}/submissions', data: {'responseText': text});
    return WritingMockSubmission.fromJson(_map(response.data));
  }

  Future<WritingMockSubmission> fetchSubmission(String id) async {
    final response = await dio.get('$_base/me/submissions/$id', options: _fresh);
    return WritingMockSubmission.fromJson(_map(response.data));
  }

  Future<WritingMockSubmission> retrySubmission(String id) async {
    final response = await dio.post('$_base/me/submissions/$id/retry');
    return WritingMockSubmission.fromJson(_map(response.data));
  }

  Future<WritingMockQuota> fetchQuota() async {
    final response = await dio.get('$_base/me/quota/writing', options: _fresh);
    return WritingMockQuota.fromJson(_map(response.data));
  }

  Map<String, dynamic> _map(Object? data) =>
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};

  Iterable<Map<String, dynamic>> _list(Object? data) =>
      data is List ? data.whereType<Map>().map(Map<String, dynamic>.from) : const [];
}
