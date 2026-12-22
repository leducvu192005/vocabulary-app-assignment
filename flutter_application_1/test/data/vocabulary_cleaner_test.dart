import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/data/models/topic_model.dart';
import 'package:flutter_application_1/data/models/vocabulary_model.dart';
import 'package:flutter_application_1/data/models/word_model.dart';
import 'package:flutter_application_1/data/services/vocabulary_cleaner.dart';

void main() {
  test('removes invalid and duplicate words and trims valid values', () {
    const input = VocabularyModel(
      topics: [TopicModel(id: 'topic-1', name: 'Travel'), TopicModel(id: 'topic-2', name: 'Work')],
      words: [
        WordModel(id: ' ', topicId: 'topic-1', word: 'ignored', meaning: 'ignored'),
        WordModel(id: 'same-id', topicId: 'topic-1', word: 'first', meaning: 'meaning first'),
        WordModel(id: 'same-id', topicId: 'topic-1', word: 'second', meaning: 'meaning second'),
        WordModel(id: 'blank-word', topicId: 'topic-1', word: '  ', meaning: 'meaning'),
        WordModel(id: 'blank-meaning', topicId: 'topic-1', word: 'word', meaning: '  '),
        WordModel(id: 'missing-topic', topicId: 'unknown', word: 'word', meaning: 'meaning'),
        WordModel(id: 'trimmed', topicId: 'topic-1', word: ' ticket ', meaning: ' vé ', example: null),
        WordModel(id: 'same-word', topicId: 'topic-1', word: 'ticket', meaning: 'another meaning'),
        WordModel(id: 'same-word-other-topic', topicId: 'topic-2', word: 'ticket', meaning: 'vé'),
        WordModel(id: 'same-meaning', topicId: 'topic-1', word: 'station', meaning: 'vé'),
      ],
    );

    final result = const VocabularyCleaner().clean(input);

    expect(result.words.map((word) => word.id), ['same-id', 'trimmed', 'same-word-other-topic', 'same-meaning']);
    expect(result.words[1].word, 'ticket');
    expect(result.words[1].meaning, 'vé');
    expect(result.words[1].example, isNull);
    expect(result.words.last.meaning, 'vé'); // Same meaning does not make a word a duplicate.
  });

  test('allows a missing example in JSON', () {
    final word = WordModel.fromJson({
      'id': 'word-1',
      'topicId': 'topic-1',
      'word': 'hello',
      'meaning': 'xin chào',
    });

    expect(word.example, isNull);
  });

  test('parses sample edge cases and removes only invalid records during cleaning', () {
    final input = VocabularyModel.fromJson({
      'topics': [
        {'id': 'school', 'name': 'School'},
        {'id': 'food', 'name': 'Food'},
      ],
      'words': [
        {'id': 'w001', 'topicId': 'school', 'word': 'homework', 'meaning': 'bài tập'},
        {'id': 'w034', 'topicId': 'school', 'word': '  Homework ', 'meaning': 'bài tập'},
        {'id': 'w035', 'topicId': 'food', 'word': 'fridge', 'meaning': null},
        {'id': 'w036', 'topicId': 'food', 'word': '', 'meaning': 'cái thìa'},
        {'id': 'w037', 'topicId': 'animals', 'word': 'elephant', 'meaning': 'con voi'},
        {'id': 'w038', 'topicId': 'school', 'word': 'journey', 'meaning': '   '},
        {'id': 'w001', 'topicId': 'school', 'word': 'pencil', 'meaning': 'bút chì'},
        {'id': 'w040', 'topicId': 'food', 'word': 'hotel', 'meaning': 'khách sạn'},
      ],
    });

    final result = const VocabularyCleaner().clean(input);

    expect(result.words.map((word) => word.id), ['w001', 'w034', 'w040']);
    expect(result.words[1].word, 'Homework');
    expect(result.words[2].example, isNull);
  });
}
