import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/vocabulary_model.dart';

class RemoteVocabularyDataSource {
  RemoteVocabularyDataSource({http.Client? client})
    : _client = client ?? http.Client();

  static final Uri endpoint = Uri.parse(
    'https://devworldvn.com/assets/data/intern-assignment/words.json',
  );
  final http.Client _client;

  Future<String> fetchRawJson() async {
    final http.Response response;
    try {
      response = await _client.get(endpoint);
    } on http.ClientException catch (error) {
      throw VocabularyNetworkException(
        'Unable to reach vocabulary server: $error',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw VocabularyHttpException(response.statusCode);
    }
    return utf8.decode(response.bodyBytes);
  }

  VocabularyModel parse(String rawJson) {
    try {
      return VocabularyModel.fromJson(jsonDecode(rawJson));
    } on FormatException catch (error) {
      throw VocabularyParseException(error.message);
    } on TypeError catch (error) {
      throw VocabularyParseException(error.toString());
    }
  }

  Future<VocabularyModel> fetchVocabulary() async =>
      parse(await fetchRawJson());
}

class VocabularyNetworkException implements Exception {
  const VocabularyNetworkException(this.message);
  final String message;
  @override
  String toString() => message;
}

class VocabularyHttpException implements Exception {
  const VocabularyHttpException(this.statusCode);
  final int statusCode;
  @override
  String toString() => 'Vocabulary request failed with HTTP $statusCode';
}

class VocabularyParseException implements Exception {
  const VocabularyParseException(this.message);
  final String message;
  @override
  String toString() => 'Invalid vocabulary JSON: $message';
}
