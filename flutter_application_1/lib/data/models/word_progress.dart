class WordProgress {
  const WordProgress({
    required this.wordId,
    required this.box,
    required this.nextReviewDate,
    this.lastReviewedAt,
  }) : assert(box >= 1 && box <= 5);

  final String wordId;
  final int box;
  final DateTime nextReviewDate;
  final DateTime? lastReviewedAt;

  bool get isLearned => box >= 4;

  factory WordProgress.fromJson(Map<String, dynamic> json) => WordProgress(
    wordId: json['wordId'] as String,
    box: json['box'] as int,
    nextReviewDate: DateTime.parse(json['nextReviewDate'] as String),
    lastReviewedAt: json['lastReviewedAt'] == null
        ? null
        : DateTime.parse(json['lastReviewedAt'] as String),
  );

  Map<String, dynamic> toJson() => {
    'wordId': wordId,
    'box': box,
    'nextReviewDate': _dateOnly(nextReviewDate).toIso8601String(),
    'lastReviewedAt': lastReviewedAt?.toIso8601String(),
  };

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
