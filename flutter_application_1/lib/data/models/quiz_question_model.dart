import 'word_model.dart';

class QuizQuestionModel {
  const QuizQuestionModel({
    required this.word,
    required this.options,
    required this.correctMeaning,
  });

  final WordModel word;
  final List<String> options;
  final String correctMeaning;

  bool isCorrect(String answer) =>
      normalizeMeaning(answer) == normalizeMeaning(correctMeaning);
}

String normalizeMeaning(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
