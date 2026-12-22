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
    final rawJson = await _remote.fetchRawJson();
    final parsed = _remote.parse(rawJson);
    await _local.saveRawJson(rawJson);
    return _cleaner.clean(parsed);
  }
}
