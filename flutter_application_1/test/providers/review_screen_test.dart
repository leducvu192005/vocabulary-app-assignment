import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/data/datasources/local_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/datasources/remote_vocabulary_data_source.dart';
import 'package:flutter_application_1/data/models/word_progress.dart';
import 'package:flutter_application_1/data/repositories/vocabulary_repository.dart';
import 'package:flutter_application_1/data/repositories/word_progress_repository.dart';
import 'package:flutter_application_1/providers/topic_list_provider.dart';
import 'package:flutter_application_1/providers/quiz_provider.dart';
import 'package:flutter_application_1/screens/quiz_screen.dart';
import 'package:flutter_application_1/screens/review_screen.dart';

void main() {
  testWidgets(
    'shows learning progress and opens quizzes with due and never-reviewed words',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final progress = WordProgressRepository();
      final today = DateTime.now();
      final dueDate = DateTime(today.year, today.month, today.day - 1);
      final futureDate = DateTime(today.year, today.month, today.day + 3);
      await progress.save(
        WordProgress(wordId: 'w1', box: 4, nextReviewDate: dueDate),
      );
      await progress.save(
        WordProgress(wordId: 'w2', box: 2, nextReviewDate: futureDate),
      );
      await progress.save(
        WordProgress(wordId: 'w3', box: 3, nextReviewDate: futureDate),
      );

      final raw = jsonEncode({
        'topics': [
          {'id': 'topic', 'name': 'Travel'},
        ],
        'words': [
          {'id': 'w1', 'topicId': 'topic', 'word': 'ticket', 'meaning': 'vé'},
          {'id': 'w2', 'topicId': 'topic', 'word': 'station', 'meaning': 'ga'},
          {
            'id': 'w3',
            'topicId': 'topic',
            'word': 'hotel',
            'meaning': 'khách sạn',
          },
          {'id': 'w4', 'topicId': 'topic', 'word': 'map', 'meaning': 'bản đồ'},
        ],
      });
      final repository = VocabularyRepository(
        remote: RemoteVocabularyDataSource(
          client: MockClient(
            (_) async => http.Response(
              raw,
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
        local: LocalVocabularyDataSource(),
      );
      final provider = TopicListProvider(
        repository,
        progressRepository: progress,
      );
      await provider.load();
      expect(
        provider.status,
        TopicListStatus.success,
        reason: provider.errorMessage,
      );
      expect(provider.words, hasLength(4));
      expect(await progress.loadAll(), hasLength(3));

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: ReviewScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('4 từ vựng'), findsOneWidget);
      expect(find.text('Đã học'), findsOneWidget);
      expect(find.text('Đang học'), findsOneWidget);
      expect(find.text('Chưa học'), findsOneWidget);
      expect(find.text('1'), findsNWidgets(2));
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Travel'), findsOneWidget);
      expect(find.text('1 từ đến hạn · 1 từ mới'), findsOneWidget);

      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();
      expect(find.byType(QuizScreen), findsOneWidget);
      final quiz = Provider.of<QuizProvider>(
        tester.element(find.byType(QuizScreen)),
        listen: false,
      );
      expect(quiz.questionCount, 2);
      expect(quiz.currentQuestion?.word.id, 'w1');
    },
  );

  testWidgets(
    'shows empty due state when all reviewed words are scheduled later',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final repository = VocabularyRepository(
        remote: RemoteVocabularyDataSource(
          client: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'topics': [
                  {'id': 'topic', 'name': 'Travel'},
                ],
                'words': [
                  {
                    'id': 'w',
                    'topicId': 'topic',
                    'word': 'ticket',
                    'meaning': 'vé',
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            ),
          ),
        ),
        local: LocalVocabularyDataSource(),
      );
      final provider = TopicListProvider(repository);
      await provider.load();
      final progress = WordProgressRepository();
      final now = DateTime.now();
      await progress.save(
        WordProgress(
          wordId: 'w',
          box: 1,
          nextReviewDate: DateTime(now.year, now.month, now.day + 1),
        ),
      );

      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(home: ReviewScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có quiz mới hoặc đến hạn'), findsOneWidget);
    },
  );
}
