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
import 'package:flutter_application_1/providers/quiz_provider.dart';
import 'package:flutter_application_1/screens/quiz_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('opens quiz, accepts one answer, then advances', (tester) async {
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
          WordModel(
            id: 'w3',
            topicId: 't1',
            word: 'hotel',
            meaning: 'khách sạn',
          ),
          WordModel(id: 'w4', topicId: 't1', word: 'map', meaning: 'bản đồ'),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Travel'), findsOneWidget);
    expect(find.text('4 từ vựng · 0 đã học'), findsOneWidget);
    expect(find.text('0%'), findsWidgets);

    await tester.ensureVisible(find.text('Travel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu kiểm tra'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    final quiz = Provider.of<QuizProvider>(
      tester.element(find.byType(QuizScreen)),
      listen: false,
    );
    expect(find.text(quiz.currentQuestion!.word.word), findsOneWidget);
    await tester.tap(find.text(quiz.currentQuestion!.correctMeaning));
    await tester.pumpAndSettle();
    expect(find.text('Chính xác, bạn làm tốt lắm!'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(quiz.questionNumber, 2);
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
    expect(find.text('Chưa có từ khả dụng'), findsOneWidget);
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
