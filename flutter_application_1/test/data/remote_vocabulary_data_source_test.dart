import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;

import 'package:flutter_application_1/data/datasources/remote_vocabulary_data_source.dart';

void main() {
  test('requests configured endpoint and parses a successful JSON response', () async {
    var requestedUri = Uri();
    final client = MockClient((request) async {
      requestedUri = request.url;
      return http.Response(
        jsonEncode({
          'topics': [
            {'id': 'topic-1', 'name': 'Travel'}
          ],
          'words': [
            {'id': 'word-1', 'topicId': 'topic-1', 'word': 'ticket', 'meaning': 'vé'}
          ],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final vocabulary = await RemoteVocabularyDataSource(client: client).fetchVocabulary();

    expect(requestedUri, RemoteVocabularyDataSource.endpoint);
    expect(vocabulary.topics.single.name, 'Travel');
    expect(vocabulary.words.single.word, 'ticket');
  });

  test('throws an HTTP exception for a non-success status', () async {
    final source = RemoteVocabularyDataSource(
      client: MockClient((_) async => http.Response('unavailable', 503)),
    );

    await expectLater(source.fetchRawJson(), throwsA(isA<VocabularyHttpException>()));
  });

  test('throws a parse exception for malformed JSON', () {
    final source = RemoteVocabularyDataSource(client: MockClient((_) async => http.Response('', 200)));

    expect(() => source.parse('{broken'), throwsA(isA<VocabularyParseException>()));
  });

  test('throws a parse exception when the JSON shape is invalid', () {
    final source = RemoteVocabularyDataSource(client: MockClient((_) async => http.Response('', 200)));

    expect(() => source.parse('[]'), throwsA(isA<VocabularyParseException>()));
  });

  test('converts a client failure into a network exception', () async {
    final source = RemoteVocabularyDataSource(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );

    await expectLater(source.fetchRawJson(), throwsA(isA<VocabularyNetworkException>()));
  });
}
