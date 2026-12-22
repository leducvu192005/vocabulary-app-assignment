import 'package:flutter/foundation.dart';

import '../data/models/quiz_question_model.dart';
import '../data/models/word_progress.dart';
import '../data/repositories/word_progress_repository.dart';
import '../data/services/review_scheduler.dart';

enum QuizStatus { ready, completed, insufficientData }

class QuizProvider extends ChangeNotifier {
  QuizProvider({
    required List<QuizQuestionModel> questions,
    WordProgressRepository? progressRepository,
    ReviewScheduler? scheduler,
    DateTime Function()? clock,
    DateTime? nextReviewDate,
  }) : _questions = List.unmodifiable(questions),
       _progressRepository = progressRepository,
       _scheduler = scheduler ?? ReviewScheduler(),
       _clock = clock ?? DateTime.now,
       nextReviewDate = nextReviewDate,
       _status = questions.isEmpty
           ? QuizStatus.insufficientData
           : QuizStatus.ready;

  final List<QuizQuestionModel> _questions;
  final WordProgressRepository? _progressRepository;
  final ReviewScheduler _scheduler;
  final DateTime Function() _clock;
  final DateTime? nextReviewDate;
  final Map<String, WordProgress> _progress = {};
  String? _persistenceError;
  QuizStatus _status;
  int _currentIndex = 0;
  String? _selectedAnswer;
  int _score = 0;
  final List<QuizMistake> _mistakes = [];

  QuizStatus get status => _status;
  List<QuizQuestionModel> get questions => _questions;
  QuizQuestionModel? get currentQuestion =>
      _status == QuizStatus.ready ? _questions[_currentIndex] : null;
  int get questionNumber => _currentIndex + 1;
  int get questionCount => _questions.length;
  int get score => _score;
  String? get selectedAnswer => _selectedAnswer;
  bool get hasAnswered => _selectedAnswer != null;
  int get incorrectCount => questionCount - _score;
  double get accuracy => questionCount == 0 ? 0 : _score / questionCount;
  List<QuizMistake> get mistakes => List.unmodifiable(_mistakes);
  String? get persistenceError => _persistenceError;

  bool isSelectedAnswerCorrect(String answer) =>
      currentQuestion?.isCorrect(answer) ?? false;

  void selectAnswer(String answer) {
    if (_status != QuizStatus.ready || hasAnswered) return;
    _selectedAnswer = answer;
    if (currentQuestion!.isCorrect(answer)) {
      _score++;
    } else {
      _mistakes.add(
        QuizMistake(question: currentQuestion!, selectedAnswer: answer),
      );
    }
    final question = currentQuestion!;
    final reviewedAt = _clock();
    final updated = _scheduler.recordAnswer(
      wordId: question.word.id,
      current: _progress[question.word.id],
      correct: question.isCorrect(answer),
      reviewedAt: reviewedAt,
    );
    _progress[question.word.id] = updated;
    _progressRepository?.save(updated).catchError((Object error) {
      _persistenceError = 'Không lưu được tiến độ học: $error';
      notifyListeners();
    });
    notifyListeners();
  }

  void nextQuestion() {
    if (_status != QuizStatus.ready || !hasAnswered) return;
    if (_currentIndex + 1 >= _questions.length) {
      _status = QuizStatus.completed;
    } else {
      _currentIndex++;
      _selectedAnswer = null;
    }
    notifyListeners();
  }
}

class QuizMistake {
  const QuizMistake({required this.question, required this.selectedAnswer});
  final QuizQuestionModel question;
  final String selectedAnswer;
}
