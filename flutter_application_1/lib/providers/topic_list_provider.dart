import 'package:flutter/foundation.dart';

import '../data/models/topic_model.dart';
import '../data/models/word_model.dart';
import '../data/models/word_progress.dart';
import '../data/repositories/vocabulary_repository.dart';
import '../data/repositories/word_progress_repository.dart';

enum TopicListStatus { loading, success, empty, error }

class TopicListItem {
  const TopicListItem({
    required this.topic,
    required this.wordCount,
    this.learnedCount = 0,
  });

  final TopicModel topic;
  final int wordCount;
  final int learnedCount;
}

class TopicListProvider extends ChangeNotifier {
  TopicListProvider(
    this._repository, {
    WordProgressRepository? progressRepository,
  }) : _progressRepository = progressRepository ?? WordProgressRepository();

  final VocabularyRepository _repository;
  final WordProgressRepository _progressRepository;
  TopicListStatus _status = TopicListStatus.loading;
  List<TopicListItem> _items = const [];
  List<WordModel> _words = const [];
  Map<String, WordProgress> _progress = const {};
  String? _errorMessage;
  bool _isOffline = false;
  bool _isLoading = false;

  TopicListStatus get status => _status;
  List<TopicListItem> get items => _items;
  List<WordModel> get words => _words;
  Map<String, WordProgress> get progress => Map.unmodifiable(_progress);
  String? get errorMessage => _errorMessage;
  bool get isOffline => _isOffline;

  Future<void> load({bool showLoading = true}) async {
    if (_isLoading) return;
    _isLoading = true;
    if (showLoading) _status = TopicListStatus.loading;
    _errorMessage = null;
    if (showLoading) notifyListeners();

    try {
      final vocabulary = await _repository.getVocabulary();
      _isOffline = vocabulary.isOffline;
      _words = vocabulary.words;
      final progress = await _progressRepository.loadAll();
      _progress = progress;
      final counts = <String, int>{};
      for (final word in vocabulary.words) {
        counts.update(word.topicId, (count) => count + 1, ifAbsent: () => 1);
      }
      _items = vocabulary.topics
          .map((topic) {
            final topicWords = vocabulary.words.where(
              (word) => word.topicId == topic.id,
            );
            final learnedCount = topicWords
                .where((word) => progress[word.id]?.isLearned ?? false)
                .length;
            return TopicListItem(
              topic: topic,
              wordCount: counts[topic.id] ?? 0,
              learnedCount: learnedCount,
            );
          })
          .toList(growable: false);
      _status = _items.isEmpty
          ? TopicListStatus.empty
          : TopicListStatus.success;
    } catch (error) {
      if (showLoading || _items.isEmpty) {
        _items = const [];
        _isOffline = false;
        _words = const [];
        _progress = const {};
        _errorMessage = error.toString();
        _status = TopicListStatus.error;
      } else {
        _isOffline = true;
      }
    }
    _isLoading = false;
    notifyListeners();
  }
}
