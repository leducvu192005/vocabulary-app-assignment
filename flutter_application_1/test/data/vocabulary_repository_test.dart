import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/data/datasources/local_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/datasources/remote_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/repositories/vocabulary_repository.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'returns cleaned data and caches successfully fetched raw JSON',
    () async {
      final rawJson = jsonEncode({
        'topics': [
          {'id': 'topic-1', 'name': 'Travel'},
        ],
        'words': [
          {
            'id': 'word-1',
            'topicId': 'topic-1',
            'word': ' ticket ',
            'meaning': ' vé ',
          },
          {
            'id': 'word-2',
            'topicId': 'topic-1',
            'word': 'ticket',
            'meaning': 'duplicate',
          },
          {
            'id': 'word-3',
            'topicId': 'topic-1',
            'word': 'station',
            'meaning': 'ga',
          },
        ],
      });
      final remote = RemoteVocabularyDataSource(
        client: MockClient(
          (_) async => http.Response(
            rawJson,
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );
      final local = LocalVocabularyDataSource();
      final repository = VocabularyRepository(remote: remote, local: local);

      final vocabulary = await repository.getVocabulary();

      expect(vocabulary.words.map((word) => word.word), ['ticket', 'station']);
      expect(await local.readRawJson(), rawJson);
    },
  );

  test('does not cache a response that cannot be parsed', () async {
    final remote = RemoteVocabularyDataSource(
      client: MockClient((_) async => http.Response('{bad json', 200)),
    );
    final local = LocalVocabularyDataSource();
    final repository = VocabularyRepository(remote: remote, local: local);

    await expectLater(
      repository.getVocabulary(),
      throwsA(isA<VocabularyUnavailableException>()),
    );
    expect(await local.readRawJson(), isNull);
  });

  test('uses cached vocabulary when server is offline', () async {
    final raw = jsonEncode({
      'topics': [
        {'id': 't', 'name': 'Cached'},
      ],
      'words': [
        {'id': 'w', 'topicId': 't', 'word': 'word', 'meaning': 'nghĩa'},
      ],
    });
    final local = LocalVocabularyDataSource();
    await local.saveRawJson(raw);
    final remote = RemoteVocabularyDataSource(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    final vocabulary = await VocabularyRepository(
      remote: remote,
      local: local,
    ).getVocabulary();
    expect(vocabulary.topics.single.name, 'Cached');
  });

  test(
    'reports a useful error when offline without a successful cache',
    () async {
      final remote = RemoteVocabularyDataSource(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      final repository = VocabularyRepository(
        remote: remote,
        local: LocalVocabularyDataSource(),
      );
      await expectLater(
        repository.getVocabulary(),
        throwsA(isA<VocabularyUnavailableException>()),
      );
    },
  );
}
