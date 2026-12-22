import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/app_colors.dart';
import '../data/models/quiz_history.dart';
import '../data/repositories/quiz_history_repository.dart';
import '../providers/topic_list_provider.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late final QuizHistoryRepository _historyRepository = QuizHistoryRepository();
  late Future<List<QuizHistory>> _historyFuture = _historyRepository.loadAll();
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TopicListProvider>();
    final now = DateTime.now();
    final learned = provider.words
        .where((w) => provider.progress[w.id]?.isLearned == true)
        .length;
    final due = provider.words.where((w) {
      final p = provider.progress[w.id];
      return p != null && !p.nextReviewDate.isAfter(now);
    }).length;
    final historyFuture = _historyFuture;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(
                'Thống kê',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 18),
              if (provider.status == TopicListStatus.loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (provider.status == TopicListStatus.error)
                Center(
                  child: Text(provider.errorMessage ?? 'Chưa tải được dữ liệu'),
                )
              else ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _Metric(
                      label: 'Từ đã học',
                      value: '$learned',
                      icon: Icons.menu_book_rounded,
                    ),
                    _Metric(
                      label: 'Từ cần ôn',
                      value: '$due',
                      icon: Icons.refresh_rounded,
                    ),
                    FutureBuilder<List<QuizHistory>>(
                      future: historyFuture,
                      builder: (context, snapshot) => _Metric(
                        label: 'Quiz hoàn thành',
                        value: snapshot.hasData
                            ? '${snapshot.data!.length}'
                            : '…',
                        icon: Icons.quiz_rounded,
                      ),
                    ),
                    FutureBuilder<List<QuizHistory>>(
                      future: historyFuture,
                      builder: (context, snapshot) {
                        final quizzes = snapshot.data;
                        final selected = quizzes ?? <QuizHistory>[];
                        final total = selected.fold<int>(
                          0,
                          (sum, q) => sum + q.questionCount,
                        );
                        final correct = selected.fold<int>(
                          0,
                          (sum, q) => sum + q.correctAnswers,
                        );
                        return _Metric(
                          label: 'Tỉ lệ trả lời đúng',
                          value: total == 0
                              ? (snapshot.hasData ? '—' : '…')
                              : '${(correct * 100 / total).round()}%',
                          icon: Icons.check_circle_outline_rounded,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const SizedBox(height: 22),
                _Section(title: 'Tiến độ theo chủ đề'),
                const SizedBox(height: 8),
                ...provider.items.map((item) {
                  final progress = item.wordCount == 0
                      ? 0.0
                      : item.learnedCount / item.wordCount;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _Card(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.topic.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${item.learnedCount}/${item.wordCount} từ đã học',
                          ),
                          const SizedBox(height: 9),
                          LinearProgressIndicator(value: progress),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 18),
                _Section(title: 'Quiz gần đây'),
                const SizedBox(height: 8),
                FutureBuilder<List<QuizHistory>>(
                  future: historyFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done)
                      return const _Card(child: Text('Đang tải lịch sử quiz…'));
                    if (snapshot.hasError)
                      return const _Card(
                        child: Text('Chưa tải được lịch sử quiz.'),
                      );
                    final quizzes = snapshot.data!
                        .toList();
                    if (quizzes.isEmpty)
                      return const _Card(
                        child: Text('Chưa có quiz trong khoảng thời gian này.'),
                      );
                    return Column(
                      children: quizzes
                          .take(5)
                          .map<Widget>(
                            (q) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _Card(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            q.topicName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                          Text(
                                            '${q.completedAt.day}/${q.completedAt.month}/${q.completedAt.year}',
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${q.correctAnswers}/${q.questionCount}',
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                if (provider.progress.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 18),
                    child: _Card(
                      child: Text(
                        'Bắt đầu học từ vựng hoặc ôn tập để theo dõi hoạt động của bạn.',
                      ),
                    ),
                  ),
              ],
            ]),
          ),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 50) / 2,
    child: _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Text(
    title,
    style: Theme.of(context).textTheme.titleLarge
        ?.copyWith(fontWeight: FontWeight.w700),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

