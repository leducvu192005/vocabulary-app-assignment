import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_application_1/data/models/word_progress.dart';
import 'package:flutter_application_1/data/repositories/word_progress_repository.dart';

void main() {
  test(
    'progress survives repository recreation and keeps independent word data',
    () async {
      SharedPreferences.setMockInitialValues({});
      final first = WordProgressRepository();
      await Future.wait([
        first.save(
          WordProgress(
            wordId: 'a',
            box: 2,
            nextReviewDate: DateTime(2026, 1, 3),
          ),
        ),
        first.save(
          WordProgress(
            wordId: 'b',
            box: 4,
            nextReviewDate: DateTime(2026, 1, 8),
          ),
        ),
      ]);
      final reopened = await WordProgressRepository().loadAll();
      expect(reopened['a']?.box, 2);
      expect(reopened['b']?.box, 4);
    },
  );
}
