import 'package:shared_preferences/shared_preferences.dart';

class LocalVocabularyDataSource {
  static const _jsonKey = 'cached_vocabulary_json';

  Future<void> saveRawJson(String json) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_jsonKey, json);
    if (!saved) throw StateError('Could not save vocabulary cache');
  }

  Future<String?> readRawJson() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_jsonKey);
  }
}
