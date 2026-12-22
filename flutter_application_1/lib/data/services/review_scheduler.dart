import '../models/word_model.dart';
import '../models/word_progress.dart';

class ReviewScheduler {
  static const intervals = [1, 2, 4, 7, 14];

  WordProgress recordAnswer({
    required String wordId,
    required WordProgress? current,
    required bool correct,
    required DateTime reviewedAt,
  }) {
    final box = correct ? ((current?.box ?? 0) + 1).clamp(1, 5) : 1;
    final day = DateTime(reviewedAt.year, reviewedAt.month, reviewedAt.day);
    return WordProgress(
      wordId: wordId,
      box: box,
      nextReviewDate: day.add(Duration(days: intervals[box - 1])),
      lastReviewedAt: reviewedAt,
    );
  }

  List<WordModel> orderWords({
    required List<WordModel> words,
    required Map<String, WordProgress> progress,
    required DateTime today,
  }) {
    final day = DateTime(today.year, today.month, today.day);
    final due = <({WordModel word, WordProgress progress, int index})>[];
    final fresh = <({WordModel word, int index})>[];
    for (var i = 0; i < words.length; i++) {
      final item = progress[words[i].id];
      if (item == null) {
        fresh.add((word: words[i], index: i));
      } else if (!DateTime(
        item.nextReviewDate.year,
        item.nextReviewDate.month,
        item.nextReviewDate.day,
      ).isAfter(day)) {
        due.add((word: words[i], progress: item, index: i));
      }
    }
    due.sort((a, b) {
      final dateOrder = a.progress.nextReviewDate.compareTo(
        b.progress.nextReviewDate,
      );
      return dateOrder == 0 ? a.index.compareTo(b.index) : dateOrder;
    });
    return [...due.map((e) => e.word), ...fresh.map((e) => e.word)];
  }

  DateTime? nextReviewDate(
    Map<String, WordProgress> progress, {
    required DateTime today,
  }) {
    final day = DateTime(today.year, today.month, today.day);
    final future =
        progress.values
            .map(
              (p) => DateTime(
                p.nextReviewDate.year,
                p.nextReviewDate.month,
                p.nextReviewDate.day,
              ),
            )
            .where((d) => d.isAfter(day))
            .toList()
          ..sort();
    return future.isEmpty ? null : future.first;
  }
}
