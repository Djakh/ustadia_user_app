import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:ustadia_user_app/features/practice/data/models/word_rain_session.dart';

class WordRainRemoteDataSource {
  final Dio dio;

  WordRainRemoteDataSource({required this.dio});

  Options get freshRequestOptions =>
      CacheOptions(policy: CachePolicy.noCache, store: MemCacheStore()).toOptions();

  Future<WordRainSubmission> submitSession(WordRainSessionUpload upload) async {
    final response = await dio.post('/students/word-rain/sessions', data: upload.toJson());
    return WordRainSubmission.fromJson(response.data as Map<String, dynamic>);
  }

  /// The word bank admins edit on the teacher site: `{version, words}`.
  Future<Map<String, dynamic>> fetchWords() async {
    final response = await dio.get('/students/word-rain/words', options: freshRequestOptions);
    return response.data as Map<String, dynamic>;
  }

  Future<WordRainServerStats> fetchStats() async {
    final response = await dio.get('/students/word-rain/stats', options: freshRequestOptions);
    return WordRainServerStats.fromJson(response.data as Map<String, dynamic>);
  }
}
