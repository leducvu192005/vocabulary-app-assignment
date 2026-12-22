import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/data/models/quiz_question_model.dart';
import 'package:flutter_application_1/data/models/word_model.dart';
import 'package:flutter_application_1/providers/quiz_provider.dart';
import 'package:flutter_application_1/data/repositories/word_progress_repository.dart';

void main() {
  test('accepts only the first answer and advances to next question', () {
    final first = QuizQuestionModel(
      word: const WordModel(
        id: '1',
        topicId: 'a',
        word: 'apple',
        meaning: 'quả táo',
      ),
      options: const ['quả táo', 'quả lê', 'bánh mì', 'sữa'],
      correctMeaning: 'quả táo',
    );
    final second = QuizQuestionModel(
      word: const WordModel(
        id: '2',
        topicId: 'a',
        word: 'pear',
        meaning: 'quả lê',
      ),
      options: const ['quả lê', 'quả táo', 'bánh mì', 'sữa'],
      correctMeaning: 'quả lê',
    );
    final provider = QuizProvider(questions: [first, second]);

    provider.selectAnswer('quả táo');
    provider.selectAnswer('quả lê');
    expect(provider.selectedAnswer, 'quả táo');
    expect(provider.score, 1);

    provider.nextQuestion();
    expect(provider.questionNumber, 2);
    expect(provider.selectedAnswer, isNull);
    expect(provider.currentQuestion?.word.word, 'pear');
  });

  test('completes after the final answered question', () {
    final provider = QuizProvider(
      questions: [
        QuizQuestionModel(
          word: const WordModel(
            id: '1',
            topicId: 'a',
            word: 'apple',
            meaning: 'quả táo',
          ),
          options: const ['quả táo', 'quả lê', 'bánh mì', 'sữa'],
          correctMeaning: 'quả táo',
        ),
      ],
    );

    provider.nextQuestion();
    expect(provider.status, QuizStatus.ready);
    provider.selectAnswer('quả táo');
    provider.nextQuestion();
    expect(provider.status, QuizStatus.completed);
    expect(provider.score, 1);
  });

  test('reports insufficient data when there are no questions', () {
    final provider = QuizProvider(questions: const []);
    expect(provider.status, QuizStatus.insufficientData);
    expect(provider.currentQuestion, isNull);
  });

  test(
    'records quiz answers with an injected date and persists the word box',
    () async {
      SharedPreferences.setMockInitialValues({});
      final progress = WordProgressRepository();
      final provider = QuizProvider(
        questions: [
          QuizQuestionModel(
            word: const WordModel(
              id: 'persisted',
              topicId: 'a',
              word: 'word',
              meaning: 'nghĩa',
            ),
            options: const ['nghĩa', 'sai 1', 'sai 2', 'sai 3'],
            correctMeaning: 'nghĩa',
          ),
        ],
        progressRepository: progress,
        clock: () => DateTime(2026, 1, 10, 23, 59),
      );
      provider.selectAnswer('nghĩa');

      await progress.flush();
      final saved = (await WordProgressRepository().loadAll())['persisted'];
      expect(saved?.box, 1);
      expect(saved?.nextReviewDate, DateTime(2026, 1, 11));
      expect(saved?.lastReviewedAt, DateTime(2026, 1, 10, 23, 59));
    },
  );
}
