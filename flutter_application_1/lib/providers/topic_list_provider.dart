import 'package:flutter/foundation.dart';

import '../data/models/topic_model.dart';
import '../data/models/word_model.dart';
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
  String? _errorMessage;

  TopicListStatus get status => _status;
  List<TopicListItem> get items => _items;
  List<WordModel> get words => _words;
  String? get errorMessage => _errorMessage;

  Future<void> load() async {
    _status = TopicListStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final vocabulary = await _repository.getVocabulary();
      _words = vocabulary.words;
      final progress = await _progressRepository.loadAll();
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
                .where((word) => (progress[word.id]?.box ?? 0) >= 4)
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
      _items = const [];
      _words = const [];
      _errorMessage = error.toString();
      _status = TopicListStatus.error;
    }
    notifyListeners();
  }
}
