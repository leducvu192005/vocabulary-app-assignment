class QuizHistory {
  const QuizHistory({
    required this.id,
    required this.topicName,
    required this.completedAt,
    required this.correctAnswers,
    required this.questionCount,
  });
  final String id;
  final String topicName;
  final DateTime completedAt;
  final int correctAnswers;
  final int questionCount;
  double get accuracy =>
      questionCount == 0 ? 0 : correctAnswers / questionCount;
  factory QuizHistory.fromJson(Map<String, dynamic> json) => QuizHistory(
    id: json['id'] as String,
    topicName: json['topicName'] as String,
    completedAt: DateTime.parse(json['completedAt'] as String),
    correctAnswers: json['correctAnswers'] as int,
    questionCount: json['questionCount'] as int,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'topicName': topicName,
    'completedAt': completedAt.toIso8601String(),
    'correctAnswers': correctAnswers,
    'questionCount': questionCount,
  };
}
