import '../models/vocabulary_model.dart';
import '../models/word_model.dart';

class VocabularyCleaner {
  const VocabularyCleaner();

  VocabularyModel clean(VocabularyModel input) {
    final topicIds = input.topics.map((topic) => topic.id).toSet();
    final seenIds = <String>{};
    final seenWordsByTopic = <String, Set<String>>{};
    final words = <WordModel>[];

    for (final source in input.words) {
      final id = source.id.trim();
      final topicId = source.topicId.trim();
      final word = _normalizeWhitespace(source.word);
      final meaning = source.meaning == null
          ? null
          : _normalizeWhitespace(source.meaning!);
      if (id.isEmpty || seenIds.contains(id)) {
        continue;
      }
      if (word.isEmpty ||
          meaning == null ||
          meaning.isEmpty ||
          !topicIds.contains(topicId)) {
        continue;
      }
      final topicWords = seenWordsByTopic.putIfAbsent(
        topicId,
        () => <String>{},
      );
      if (topicWords.contains(word.toLowerCase())) {
        continue;
      }

      seenIds.add(id);
      topicWords.add(word.toLowerCase());
      words.add(
        source.copyWith(id: id, topicId: topicId, word: word, meaning: meaning),
      );
    }
    return VocabularyModel(
      topics: List.unmodifiable(input.topics),
      words: List.unmodifiable(words),
    );
  }

  String _normalizeWhitespace(String value) =>
      value.trim().replaceAll(RegExp(r'\s+'), ' ');
}
