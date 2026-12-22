import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/data/models/word_model.dart';
import 'package:flutter_application_1/data/services/quiz_engine.dart';

WordModel _word(String id, String topic, String word, String? meaning) =>
    WordModel(id: id, topicId: topic, word: word, meaning: meaning);

void main() {
  test('returns no questions when the selected topic has no words', () {
    expect(
      QuizEngine(random: Random(1)).createQuiz(topicId: 'a', words: const []),
      isEmpty,
    );
  });

  test('returns no questions when only one word is available', () {
    final words = [_word('1', 'a', 'apple', 'quả táo')];
    expect(
      QuizEngine(random: Random(1)).createQuiz(topicId: 'a', words: words),
      isEmpty,
    );
  });

  test('skips words when fewer than four distinct meanings exist', () {
    final words = [
      _word('1', 'a', 'apple', 'quả táo'),
      _word('2', 'a', 'pear', 'quả lê'),
      _word('3', 'b', 'red', ' màu đỏ '),
      _word('4', 'b', 'crimson', 'MÀU   ĐỎ'),
    ];
    expect(
      QuizEngine(random: Random(1)).createQuiz(topicId: 'a', words: words),
      isEmpty,
    );
  });

  test('uses same-topic meanings first and fills from other topics', () {
    final words = [
      _word('target', 'a', 'apple', 'quả táo'),
      _word('local', 'a', 'pear', 'quả lê'),
      _word('other-1', 'b', 'bread', 'bánh mì'),
      _word('other-2', 'c', 'milk', 'sữa'),
    ];

    final questions = QuizEngine(random: Random(2))
        .createQuiz(topicId: 'a', words: words);
    final targetQuestion = questions.singleWhere(
      (question) => question.word.id == 'target',
    );

    expect(targetQuestion.options, hasLength(4));
    expect(
      targetQuestion.options.map((value) => value.toLowerCase()).toSet(),
      hasLength(4),
    );
    expect(
      targetQuestion.options,
      containsAll(['quả táo', 'quả lê', 'bánh mì', 'sữa']),
    );
  });

  test('uses all available same-topic distractors before other topics', () {
    final words = [
      _word('target', 'a', 'target', 'đúng'),
      _word('local-1', 'a', 'local one', 'cùng 1'),
      _word('local-2', 'a', 'local two', 'cùng 2'),
      _word('local-3', 'a', 'local three', 'cùng 3'),
      _word('other-1', 'b', 'other one', 'khác 1'),
      _word('other-2', 'b', 'other two', 'khác 2'),
    ];
    final question = QuizEngine(random: Random(8))
        .createQuiz(
          topicId: 'a',
          words: words,
          wordOrder: ['target'],
          maxQuestionCount: 1,
        )
        .single;
    expect(
      question.options,
      containsAll(['đúng', 'cùng 1', 'cùng 2', 'cùng 3']),
    );
    expect(question.options.where(question.isCorrect), hasLength(1));
  });

  test('creates only requested target words in scheduler order', () {
    final words = [
      _word('first', 'a', 'first', 'meaning first'),
      _word('second', 'a', 'second', 'meaning second'),
      _word('third', 'a', 'third', 'meaning third'),
      _word('fourth', 'a', 'fourth', 'meaning fourth'),
      _word('fifth', 'a', 'fifth', 'meaning fifth'),
    ];
    final questions = QuizEngine(random: Random(9)).createQuiz(
      topicId: 'a',
      words: words,
      wordOrder: ['fourth', 'second'],
      maxQuestionCount: 2,
    );
    expect(questions.map((question) => question.word.id), ['fourth', 'second']);
  });

  test('does not use duplicate meanings as separate answers or the target meaning as a distractor', () {
    final words = [
      _word('target', 'a', 'hello', 'xin chào'),
      _word('same-1', 'a', 'greeting', 'Xin chào'),
      _word('same-2', 'a', 'hi', '  xin   chào '),
      _word('meaning-2', 'a', 'bye', 'tạm biệt'),
      _word('meaning-3', 'b', 'thanks', 'cảm ơn'),
      _word('meaning-4', 'b', 'please', 'làm ơn'),
    ];

    final question = QuizEngine(random: Random(3))
        .createQuiz(topicId: 'a', words: words)
        .singleWhere((item) => item.word.id == 'target');

    expect(question.options, hasLength(4));
    expect(
      question.options
          .map(
            (value) =>
                value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase(),
          )
          .toSet(),
      hasLength(4),
    );
    expect(
      question.options.where(
        (value) =>
            value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase() ==
            'xin chào',
      ),
      hasLength(1),
    );
  });

  test('limits quiz to ten unique question words', () {
    final words = List.generate(
      18,
      (index) => _word('id-$index', 'a', 'word-$index', 'meaning-$index'),
    );
    final questions = QuizEngine(random: Random(4))
        .createQuiz(topicId: 'a', words: words);

    expect(questions, hasLength(10));
    expect(
      questions.map((question) => question.word.id).toSet(),
      hasLength(10),
    );
  });
}
