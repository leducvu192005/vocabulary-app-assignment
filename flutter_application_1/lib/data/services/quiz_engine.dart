import 'dart:math';

import '../models/quiz_question_model.dart';
import '../models/word_model.dart';

class QuizEngine {
  QuizEngine({Random? random}) : _random = random ?? Random();

  static const maxQuestions = 10;
  final Random _random;

  List<QuizQuestionModel> createQuiz({
    required String topicId,
    required List<WordModel> words,
    List<String>? wordOrder,
    int? maxQuestionCount,
  }) {
    final byId = {for (final word in words) word.id: word};
    final ordered = wordOrder == null
        ? words
        : wordOrder.map((id) => byId[id]).whereType<WordModel>().toList();
    final eligibleWords = ordered.where((word) {
      return word.word.trim().isNotEmpty &&
          (word.meaning?.trim().isNotEmpty ?? false);
    }).toList();

    final questions = <QuizQuestionModel>[];
    final usedWordIds = <String>{};
    for (final target in eligibleWords) {
      if (questions.length == (maxQuestionCount ?? maxQuestions)) break;
      if (!usedWordIds.add(target.id)) continue;
      final correctMeaning = target.meaning!.trim();
      final ownNormalizedMeaning = normalizeMeaning(correctMeaning);
      final sameTopic = <String>{};
      final otherTopics = <String>{};

      for (final candidate in words) {
        final meaning = candidate.meaning?.trim();
        if (candidate.id == target.id || meaning == null || meaning.isEmpty) {
          continue;
        }
        final normalized = normalizeMeaning(meaning);
        if (normalized == ownNormalizedMeaning) continue;
        if (candidate.topicId == topicId) {
          sameTopic.add(meaning);
        } else {
          otherTopics.add(meaning);
        }
      }

      final distractors = <String>[];
      final seen = <String>{ownNormalizedMeaning};
      for (final pool in [
        sameTopic.toList()..shuffle(_random),
        otherTopics.toList()..shuffle(_random),
      ]) {
        for (final meaning in pool) {
          if (seen.add(normalizeMeaning(meaning))) distractors.add(meaning);
          if (distractors.length == 3) break;
        }
        if (distractors.length == 3) break;
      }
      if (distractors.length != 3) continue;

      final options = [correctMeaning, ...distractors]..shuffle(_random);
      questions.add(
        QuizQuestionModel(
          word: target,
          options: List.unmodifiable(options),
          correctMeaning: correctMeaning,
        ),
      );
    }
    return List.unmodifiable(questions);
  }
}
