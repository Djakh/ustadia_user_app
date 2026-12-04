import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:ustadia_user_app/core/pagination/pagination_meta.dart';
import 'package:ustadia_user_app/core/pagination/pagination_result.dart';
import 'package:ustadia_user_app/features/common/data/models/section_model/section_stats_model.dart';
import 'package:ustadia_user_app/features/dashboard/data/models/current_unit_model.dart';
import 'package:ustadia_user_app/features/learn/data/models/learn_lesson_model.dart';
import 'package:ustadia_user_app/features/learn/data/models/learn_unit_model.dart';
import 'package:ustadia_user_app/features/common/data/models/section_model/section_model.dart';

class LearnRemoteDataSource {
  final Dio dio;

  LearnRemoteDataSource({required this.dio});

  Options get freshRequestOptions =>
      CacheOptions(policy: CachePolicy.noCache, store: MemCacheStore()).toOptions();

  /// Lessons and units are shown as one complete, ordered list, so every page
  /// is read; [maxPages] only guards against a backend that never stops.
  static const int pageLimit = 50;
  static const int maxPages = 20;

  Future<List<Map<String, dynamic>>> fetchAllPages(String path,
      {Map<String, dynamic> query = const {}, int limit = pageLimit}) async {
    final items = <Map<String, dynamic>>[];
    for (var page = 1; page <= maxPages; page++) {
      final response =
          await dio.get(path, queryParameters: {...query, 'page': page, 'limit': limit});
      final data = response.data as Map<String, dynamic>;
      final pageItems =
          (data['data'] as List<dynamic>? ?? []).whereType<Map<String, dynamic>>().toList();
      items.addAll(pageItems);
      if (pageItems.isEmpty || !PaginationMeta.fromJson(data).hasNext) break;
    }
    return items;
  }

  Future<List<LearnLessonModel>> fetchLessons({int limit = pageLimit}) async {
    final items = await fetchAllPages('/students/lessons', limit: limit);
    final lessons = items.map(LearnLessonModel.fromJson).toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    return lessons;
  }

  Future<List<LearnUnitModel>> fetchUnits({required String lessonId, int limit = pageLimit}) async {
    final items =
        await fetchAllPages('/students/units', query: {'lessonId': lessonId}, limit: limit);
    final units = items.map(LearnUnitModel.fromJson).toList()
      ..sort((a, b) => a.unitNumber.compareTo(b.unitNumber));
    return units;
  }

  Future<CurrentUnitModel> fetchCurrentUnit() async {
    final response = await dio.get('/students/lessons/current-unit');
    final data = response.data as Map<String, dynamic>;
    return CurrentUnitModel.fromJson(data);
  }

  Future<PaginationResult<SectionModel>> fetchSections(
      {required String unitId, int page = 1, int limit = 10}) async {
    final response = await dio.get('/students/sections',
        queryParameters: {'unitId': unitId, 'page': page, 'limit': limit});
    final data = response.data as Map<String, dynamic>;
    final items = data['data'] as List<dynamic>? ?? [];
    final sections = items.whereType<Map<String, dynamic>>().map(SectionModel.fromJson).toList()
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    final meta = PaginationMeta.fromJson(data);
    return PaginationResult(items: sections, meta: meta);
  }

  Future<SectionModel> fetchSectionDetail({required String sectionId}) async {
    final response = await dio.get('/students/sections/$sectionId', options: freshRequestOptions);
    final data = response.data as Map<String, dynamic>;
    return SectionModel.fromJson(data);
  }

  Future<void> redoSection({required String sectionId}) async {
    await dio.post('/students/sections/$sectionId/redo');
  }

  Future<SectionStatsModel> fetchSectionStats({required String sectionId}) async {
    final response = await dio.get('/students/sections/$sectionId/stats');
    final data = response.data as Map<String, dynamic>;
    return SectionStatsModel.fromJson(data);
  }

  Future<Map<String, dynamic>> submitLessonAnswers(
      {required String lessonId,
      required String unitId,
      required List<Map<String, dynamic>> answers}) async {
    final response = await dio.post(
        '/students/sections/lessons/$lessonId/units/$unitId/submit-answers',
        data: {'answers': answers});
    return response.data as Map<String, dynamic>;
  }
}
