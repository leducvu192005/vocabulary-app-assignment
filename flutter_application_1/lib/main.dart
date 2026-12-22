import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'data/datasources/local_vocabulary_data_source.dart';
import 'data/datasources/remote_vocabulary_data_source.dart';
import 'data/repositories/vocabulary_repository.dart';
import 'providers/topic_list_provider.dart';
import 'screens/topics_screen.dart';

void main() {
  final repository = VocabularyRepository(
    remote: RemoteVocabularyDataSource(),
    local: LocalVocabularyDataSource(),
  );
  runApp(DevWorldVocabularyApp(repository: repository));
}

class DevWorldVocabularyApp extends StatelessWidget {
  const DevWorldVocabularyApp({super.key, required this.repository});

  final VocabularyRepository repository;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TopicListProvider(repository),
      child: MaterialApp(
        title: 'DevWorld Vocabulary',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3457D5)),
          useMaterial3: true,
        ),
        home: const TopicsScreen(),
      ),
    );
  }
}
