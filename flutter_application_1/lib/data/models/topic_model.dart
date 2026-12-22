class TopicModel {
  const TopicModel({required this.id, required this.name});

  final String id;
  final String name;

  factory TopicModel.fromJson(Map<String, dynamic> json) {
    return TopicModel(
      id: _requiredString(json['id'], 'topic.id'),
      name: _requiredString(json['name'] ?? json['title'], 'topic.name'),
    );
  }
}

String _requiredString(Object? value, String field) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  if (value is num) return value.toString();
  throw FormatException('Missing or invalid $field');
}
