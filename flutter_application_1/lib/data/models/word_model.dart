class WordModel {
  const WordModel({
    required this.id,
    required this.topicId,
    required this.word,
    required this.meaning,
    this.example,
  });

  final String id;
  final String topicId;
  final String word;
  final String? meaning;
  final String? example;

  factory WordModel.fromJson(Map<String, dynamic> json) {
    return WordModel(
      id: _stringValue(json['id'], 'word.id'),
      topicId: _stringValue(
        json['topicId'] ?? json['topic_id'],
        'word.topicId',
      ),
      word: _stringValue(json['word'], 'word.word'),
      meaning: json['meaning'] is String ? json['meaning'] as String : null,
      example: json['example'] is String
          ? (json['example'] as String).trim()
          : null,
    );
  }

  WordModel copyWith({
    String? id,
    String? topicId,
    String? word,
    String? meaning,
  }) => WordModel(
    id: id ?? this.id,
    topicId: topicId ?? this.topicId,
    word: word ?? this.word,
    meaning: meaning ?? this.meaning,
    example: example,
  );
}

String _stringValue(Object? value, String field) {
  if (value is String) return value;
  if (value is num) return value.toString();
  throw FormatException('Missing or invalid $field');
}
