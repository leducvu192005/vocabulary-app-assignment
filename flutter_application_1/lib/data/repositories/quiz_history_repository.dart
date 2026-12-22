import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/quiz_history.dart';

class QuizHistoryRepository {
  QuizHistoryRepository({this.preferences});
  static const _key = 'devworld_quiz_history_v1';
  final SharedPreferences? preferences;
  Future<SharedPreferences> get _store async =>
      preferences ?? SharedPreferences.getInstance();
  Future<List<QuizHistory>> loadAll() async {
    final raw = (await _store).getString(_key);
    if (raw == null) return [];
    final values = jsonDecode(raw) as List<dynamic>;
    return values
        .map((e) => QuizHistory.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  }

  Future<void> save(QuizHistory history) async {
    final store = await _store;
    final all = await loadAll();
    if (all.any((item) => item.id == history.id)) return;
    all.insert(0, history);
    final ok = await store.setString(
      _key,
      jsonEncode(all.map((e) => e.toJson()).toList()),
    );
    if (!ok) throw StateError('Could not save quiz history');
  }
}
