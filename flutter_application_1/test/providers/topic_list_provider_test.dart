import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/data/datasources/local_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/datasources/remote_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/models/word_progress.dart';
import 'package:flutter_application_1/data/repositories/vocabulary_repository.dart';
import 'package:flutter_application_1/data/repositories/word_progress_repository.dart';
import 'package:flutter_application_1/providers/topic_list_provider.dart';

void main() {
  test('topic learned count uses persisted boxes four and five only', () async {
    SharedPreferences.setMockInitialValues({});
    final progress = WordProgressRepository();
    await progress.save(
      WordProgress(
        wordId: 'box-2',
        box: 2,
        nextReviewDate: DateTime(2026, 1, 2),
      ),
    );
    await progress.save(
      WordProgress(
        wordId: 'box-4',
        box: 4,
        nextReviewDate: DateTime(2026, 1, 2),
      ),
    );
    await progress.save(
      WordProgress(
        wordId: 'removed-word',
        box: 5,
        nextReviewDate: DateTime(2026, 1, 2),
      ),
    );

    final raw = jsonEncode({
      'topics': [
        {'id': 't', 'name': 'Topic'},
      ],
      'words': [
        {'id': 'box-2', 'topicId': 't', 'word': 'two', 'meaning': '2'},
        {'id': 'box-4', 'topicId': 't', 'word': 'four', 'meaning': '4'},
        {'id': 'new', 'topicId': 't', 'word': 'new', 'meaning': 'new'},
      ],
    });
    final repository = VocabularyRepository(
      remote: RemoteVocabularyDataSource(
        client: MockClient((_) async => http.Response(raw, 200)),
      ),
      local: LocalVocabularyDataSource(),
    );
    final provider = TopicListProvider(
      repository,
      progressRepository: progress,
    );
    await provider.load();

    expect(provider.items.single.wordCount, 3);
    expect(provider.items.single.learnedCount, 1);
  });
}
