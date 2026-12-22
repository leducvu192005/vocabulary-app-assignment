import '../datasources/local_vocabulary_data_source.dart';
import '../datasources/remote_vocabulary_data_source.dart';
import '../models/vocabulary_model.dart';
import '../services/vocabulary_cleaner.dart';

class VocabularyRepository {
  VocabularyRepository({
    required this._remote,
    required this._local,
    this._cleaner = const VocabularyCleaner(),
  });

  final RemoteVocabularyDataSource _remote;
  final LocalVocabularyDataSource _local;
  final VocabularyCleaner _cleaner;

  Future<VocabularyModel> getVocabulary() async {
    try {
      final rawJson = await _remote.fetchRawJson();
      final parsed = _remote.parse(rawJson);
      // A cache write failure should not hide valid data returned by the server.
      try {
        await _local.saveRawJson(rawJson);
      } catch (_) {
        // The next launch can still try the server or an older cache.
      }
      return _cleaner.clean(parsed);
    } catch (remoteError) {
      try {
        final cachedJson = await _local.readRawJson();
        if (cachedJson == null) {
          throw VocabularyUnavailableException(
            'Không thể tải từ vựng và chưa có dữ liệu offline. ($remoteError)',
          );
        }
        final cached = _cleaner.clean(_remote.parse(cachedJson));
        return VocabularyModel(topics: cached.topics, words: cached.words, isOffline: true);
      } catch (cacheError) {
        if (cacheError is VocabularyUnavailableException) rethrow;
        throw VocabularyUnavailableException(
          'Không thể tải từ vựng từ server hoặc cache offline. ($remoteError; $cacheError)',
        );
      }
    }
  }
}

class VocabularyUnavailableException implements Exception {
  const VocabularyUnavailableException(this.message);
  final String message;
  @override
  String toString() => message;
}
