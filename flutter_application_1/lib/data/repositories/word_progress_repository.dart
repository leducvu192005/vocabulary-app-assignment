import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/word_progress.dart';

class WordProgressRepository {
  WordProgressRepository({SharedPreferences? preferences})
    : _preferences = preferences;
  static const _key = 'devworld_word_progress_v1';
  final SharedPreferences? _preferences;
  Future<SharedPreferences> get _store async =>
      _preferences ?? SharedPreferences.getInstance();

  Future<Map<String, WordProgress>> loadAll() async {
    final raw = (await _store).getString(_key);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (id, value) =>
          MapEntry(id, WordProgress.fromJson(value as Map<String, dynamic>)),
    );
  }

  Future<void> save(WordProgress progress) async {
    final store = await _store;
    final all = await loadAll();
    all[progress.wordId] = progress;
    await store.setString(
      _key,
      jsonEncode(all.map((id, value) => MapEntry(id, value.toJson()))),
    );
  }
}
