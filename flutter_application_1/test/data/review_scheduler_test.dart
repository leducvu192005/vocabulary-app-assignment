import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/data/models/word_model.dart';
import 'package:flutter_application_1/data/models/word_progress.dart';
import 'package:flutter_application_1/data/services/review_scheduler.dart';

WordModel word(String id) =>
    WordModel(id: id, topicId: 't', word: id, meaning: id);
DateTime date(int day) => DateTime(2026, 1, day);

void main() {
  final scheduler = ReviewScheduler();

  test(
    'correct answers advance boxes and cap at five; wrong answer resets',
    () {
      final first = scheduler.recordAnswer(
        wordId: 'a',
        current: null,
        correct: true,
        reviewedAt: date(1),
      );
      expect(first.box, 1);
      expect(first.nextReviewDate, date(2));
      final atFive = scheduler.recordAnswer(
        wordId: 'a',
        current: WordProgress(wordId: 'a', box: 5, nextReviewDate: date(2)),
        correct: true,
        reviewedAt: date(1),
      );
      expect(atFive.box, 5);
      expect(atFive.nextReviewDate, date(15));
      final wrong = scheduler.recordAnswer(
        wordId: 'a',
        current: atFive,
        correct: false,
        reviewedAt: date(1),
      );
      expect(wrong.box, 1);
      expect(wrong.nextReviewDate, date(2));
    },
  );

  test('uses the calendar-day interval for every box and marks boxes four and five learned', () {
    const intervals = [1, 2, 4, 7, 14];
    for (var box = 1; box <= 5; box++) {
      final result = scheduler.recordAnswer(
        wordId: 'w',
        current: WordProgress(wordId: 'w', box: box, nextReviewDate: date(2)),
        correct: true,
        reviewedAt: DateTime(2026, 1, 10, 23, 58),
      );
      expect(result.box, box == 5 ? 5 : box + 1);
      expect(
        result.nextReviewDate,
        DateTime(2026, 1, 10).add(Duration(days: intervals[result.box - 1])),
      );
      expect(result.isLearned, result.box >= 4);
    }
    final wrong = scheduler.recordAnswer(
      wordId: 'w',
      current: WordProgress(wordId: 'w', box: 5, nextReviewDate: date(1)),
      correct: false,
      reviewedAt: DateTime(2026, 1, 10, 23, 58),
    );
    expect(wrong.box, 1);
    expect(wrong.nextReviewDate, date(11));
  });

  test('orders overdue oldest first, due today next, fresh in JSON order and stable ties', () {
    final words = [
      word('tie-a'),
      word('fresh'),
      word('old'),
      word('today'),
      word('tie-b'),
    ];
    final progress = {
      'tie-a': WordProgress(wordId: 'tie-a', box: 1, nextReviewDate: date(3)),
      'old': WordProgress(wordId: 'old', box: 2, nextReviewDate: date(1)),
      'today': WordProgress(wordId: 'today', box: 1, nextReviewDate: date(5)),
      'tie-b': WordProgress(wordId: 'tie-b', box: 1, nextReviewDate: date(3)),
    };
    expect(
      scheduler
          .orderWords(words: words, progress: progress, today: date(5))
          .map((w) => w.id),
      ['old', 'tie-a', 'tie-b', 'today', 'fresh'],
    );
  });

  test('future progress has no due words and returns earliest next review', () {
    final progress = {
      'a': WordProgress(wordId: 'a', box: 2, nextReviewDate: date(8)),
      'b': WordProgress(wordId: 'b', box: 5, nextReviewDate: date(9)),
    };
    expect(
      scheduler.orderWords(
        words: [word('a'), word('b')],
        progress: progress,
        today: date(5),
      ),
      isEmpty,
    );
    expect(scheduler.nextReviewDate(progress, today: date(5)), date(8));
  });
}
