import 'topic_model.dart';
import 'word_model.dart';

class VocabularyModel {
  const VocabularyModel({required this.topics, required this.words, this.isOffline = false});

  final List<TopicModel> topics;
  final List<WordModel> words;
  final bool isOffline;

  factory VocabularyModel.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Vocabulary JSON must be an object');
    }
    final rawTopics = json['topics'];
    final rawWords = json['words'];
    if (rawTopics is! List || rawWords is! List) {
      throw const FormatException('Vocabulary JSON must contain topics and words arrays');
    }
    return VocabularyModel(
      topics: rawTopics.map((item) => TopicModel.fromJson(_map(item, 'topic'))).toList(),
      words: rawWords.map((item) => WordModel.fromJson(_map(item, 'word'))).toList(),
    );
  }

  static Map<String, dynamic> _map(Object? value, String field) {
    if (value is Map<String, dynamic>) return value;
    throw FormatException('Invalid $field entry');
  }
}
