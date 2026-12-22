import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_application_1/data/models/topic_model.dart';
import 'package:flutter_application_1/data/models/vocabulary_model.dart';
import 'package:flutter_application_1/data/models/word_model.dart';
import 'package:flutter_application_1/data/datasources/local_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/datasources/remote_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/repositories/vocabulary_repository.dart';
import 'package:flutter_application_1/main.dart';

class _FakeRepository extends VocabularyRepository {
  _FakeRepository(this._result)
    : super(
        remote: RemoteVocabularyDataSource(),
        local: LocalVocabularyDataSource(),
      );

  final Future<VocabularyModel> _result;

  @override
  Future<VocabularyModel> getVocabulary() => _result;
}

void main() {
  testWidgets('shows loading then topic counts and opens placeholder', (
    tester,
  ) async {
    final completer = Completer<VocabularyModel>();
    await tester.pumpWidget(
      DevWorldVocabularyApp(repository: _FakeRepository(completer.future)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(
      const VocabularyModel(
        topics: [TopicModel(id: 't1', name: 'Travel')],
        words: [
          WordModel(id: 'w1', topicId: 't1', word: 'ticket', meaning: 'vé'),
          WordModel(id: 'w2', topicId: 't1', word: 'station', meaning: 'ga'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Travel'), findsOneWidget);
    expect(find.text('2 từ vựng'), findsOneWidget);
    expect(find.text('Hành trình học tập'), findsOneWidget);
    expect(find.text('0%'), findsWidgets);

    await tester.ensureVisible(find.text('Travel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Travel'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Bạn đã chọn chủ đề'), findsOneWidget);
  });

  testWidgets('shows empty state when there are no topics', (tester) async {
    await tester.pumpWidget(
      DevWorldVocabularyApp(
        repository: _FakeRepository(
          Future.value(const VocabularyModel(topics: [], words: [])),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa có chủ đề nào'), findsOneWidget);
  });

  testWidgets('shows topics with zero available words', (tester) async {
    await tester.pumpWidget(
      DevWorldVocabularyApp(
        repository: _FakeRepository(
          Future.value(
            const VocabularyModel(
              topics: [TopicModel(id: 'empty-topic', name: 'Empty topic')],
              words: [],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Empty topic'), findsOneWidget);
    expect(find.text('0 từ vựng'), findsOneWidget);
  });

  testWidgets('shows retry after error and retries successfully', (
    tester,
  ) async {
    final repository = _QueueRepository([
      _failedVocabulary(),
      Future.value(
        const VocabularyModel(
          topics: [TopicModel(id: 't1', name: 'Travel')],
          words: [],
        ),
      ),
    ]);
    await tester.pumpWidget(DevWorldVocabularyApp(repository: repository));
    await tester.pumpAndSettle();
    expect(find.text('Chưa tải được chủ đề'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);

    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Travel'), findsOneWidget);
  });
}

Future<VocabularyModel> _failedVocabulary() async {
  await Future<void>.delayed(Duration.zero);
  throw StateError('offline');
}

class _QueueRepository extends VocabularyRepository {
  _QueueRepository(this._results)
    : super(
        remote: RemoteVocabularyDataSource(),
        local: LocalVocabularyDataSource(),
      );

  final List<Future<VocabularyModel>> _results;
  int _index = 0;

  @override
  Future<VocabularyModel> getVocabulary() => _results[_index++];
}
