import 'package:flutter/foundation.dart';

import '../data/models/quiz_question_model.dart';

enum QuizStatus { ready, completed, insufficientData }

class QuizProvider extends ChangeNotifier {
  QuizProvider({required List<QuizQuestionModel> questions})
    : _questions = List.unmodifiable(questions),
      _status = questions.isEmpty
          ? QuizStatus.insufficientData
          : QuizStatus.ready;

  final List<QuizQuestionModel> _questions;
  QuizStatus _status;
  int _currentIndex = 0;
  String? _selectedAnswer;
  int _score = 0;

  QuizStatus get status => _status;
  List<QuizQuestionModel> get questions => _questions;
  QuizQuestionModel? get currentQuestion =>
      _status == QuizStatus.ready ? _questions[_currentIndex] : null;
  int get questionNumber => _currentIndex + 1;
  int get questionCount => _questions.length;
  int get score => _score;
  String? get selectedAnswer => _selectedAnswer;
  bool get hasAnswered => _selectedAnswer != null;

  bool isSelectedAnswerCorrect(String answer) =>
      currentQuestion?.isCorrect(answer) ?? false;

  void selectAnswer(String answer) {
    if (_status != QuizStatus.ready || hasAnswered) return;
    _selectedAnswer = answer;
    if (currentQuestion!.isCorrect(answer)) _score++;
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
