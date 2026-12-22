import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/app_colors.dart';
import '../data/models/topic_model.dart';
import '../data/models/word_model.dart';
import '../data/models/word_progress.dart';
import '../data/repositories/word_progress_repository.dart';
import '../data/services/quiz_engine.dart';
import '../data/services/review_scheduler.dart';
import '../providers/quiz_provider.dart';
import '../providers/topic_list_provider.dart';
import 'quiz_screen.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    this.showBottomNavigation = true,
  });

  final bool showBottomNavigation;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  final _progressRepository = WordProgressRepository();
  Map<String, WordProgress> _progress = const {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    try {
      final progress = await _progressRepository.loadAll();
      if (!mounted) return;
      setState(() {
        _progress = progress;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics = context.watch<TopicListProvider>();
    final words = topics.words;
    final learned = words
        .where((word) => _progress[word.id]?.isLearned ?? false)
        .length;
    final studying = words.where((word) {
      final box = _progress[word.id]?.box;
      return box != null && box < 4;
    }).length;
    final notStarted = words
        .where((word) => !_progress.containsKey(word.id))
        .length;
    final progressValue = words.isEmpty ? 0.0 : learned / words.length;
    final now = DateTime.now();
    final reviewWordsByTopic = <TopicModel, List<WordModel>>{};
    final dueCounts = <TopicModel, int>{};
    final newCounts = <TopicModel, int>{};
    final scheduler = ReviewScheduler();
    for (final item in topics.items) {
      final topicWords = words
          .where((word) => word.topicId == item.topic.id)
          .toList();
      final ordered = scheduler.orderWords(
        words: topicWords,
        progress: _progress,
        today: now,
      );
      final dueCount = ordered.where((word) {
        final item = _progress[word.id];
        return item != null && _isDue(item, now);
      }).length;
      if (ordered.isNotEmpty) {
        reviewWordsByTopic[item.topic] = ordered;
        dueCounts[item.topic] = dueCount;
        newCounts[item.topic] = ordered.length - dueCount;
      }
    }


    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ôn tập'),
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? Center(child: Text('Không tải được tiến độ: $_error'))
            : RefreshIndicator(
                onRefresh: _loadProgress,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    _LearningProgressCard(
                      total: words.length,
                      learned: learned,
                      studying: studying,
                      notStarted: notStarted,
                      progress: progressValue,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Quiz mới và đến hạn ôn tập',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (topics.status == TopicListStatus.loading)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (reviewWordsByTopic.isEmpty)
                      const _NoReviewsDue()
                    else
                      ...reviewWordsByTopic.entries.map(
                        (entry) => _DueTopicCard(
                          topic: entry.key,
                          dueCount: dueCounts[entry.key] ?? 0,
                          newCount: newCounts[entry.key] ?? 0,
                          onTap: () =>
                              _openReviewQuiz(entry.key, entry.value, words),
                        ),
                      ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: widget.showBottomNavigation
          ? _ReviewBottomNavigation(
              onHome: () => Navigator.of(context).maybePop(),
            )
          : null,
    );
  }

  bool _isDue(WordProgress progress, DateTime now) {
    final dueDate = DateTime(
      progress.nextReviewDate.year,
      progress.nextReviewDate.month,
      progress.nextReviewDate.day,
    );
    return !dueDate.isAfter(DateTime(now.year, now.month, now.day));
  }

  Future<void> _openReviewQuiz(
    TopicModel topic,
    List<WordModel> dueWords,
    List<WordModel> allWords,
  ) async {
    final scheduler = ReviewScheduler();
    final ids = dueWords.map((word) => word.id).toList(growable: false);
    final quizWords = [
      ...allWords.where((word) => word.topicId != topic.id),
      ...allWords.where((word) => word.topicId == topic.id),
    ];
    final questions = QuizEngine().createQuiz(
      topicId: topic.id,
      words: quizWords,
      wordOrder: ids,
      maxQuestionCount: ids.length,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => QuizProvider(
            questions: questions,
            progressRepository: _progressRepository,
            scheduler: scheduler,
          ),
          child: QuizScreen(topicName: '${topic.name} · Ôn tập'),
        ),
      ),
    );
    if (mounted) await context.read<TopicListProvider>().load();
    await _loadProgress();
  }
}

class _LearningProgressCard extends StatelessWidget {
  const _LearningProgressCard({
    required this.total,
    required this.learned,
    required this.studying,
    required this.notStarted,
    required this.progress,
  });

  final int total;
  final int learned;
  final int studying;
  final int notStarted;
  final double progress;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.border),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tiến trình học',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text('$total từ vựng'),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _ProgressCount(
                label: 'Đã học',
                count: learned,
                color: AppColors.success,
              ),
            ),
            Expanded(
              child: _ProgressCount(
                label: 'Đang học',
                count: studying,
                color: AppColors.primary,
              ),
            ),
            Expanded(
              child: _ProgressCount(
                label: 'Chưa học',
                count: notStarted,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.primaryLight,
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
          ),
        ),
      ],
    ),
  );
}

class _ProgressCount extends StatelessWidget {
  const _ProgressCount({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    ),
  );
}

class _DueTopicCard extends StatelessWidget {
  const _DueTopicCard({
    required this.topic,
    required this.dueCount,
    required this.newCount,
    required this.onTap,
  });

  final TopicModel topic;
  final int dueCount;
  final int newCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surface,
    margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: AppColors.primaryLight,
        child: Icon(Icons.refresh_rounded, color: AppColors.primary),
      ),
      title: Text(
        topic.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${dueCount > 0 ? '$dueCount từ đến hạn' : ''}'
        '${dueCount > 0 && newCount > 0 ? ' · ' : ''}'
        '${newCount > 0 ? '$newCount từ mới' : ''}',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    ),
  );
}

class _NoReviewsDue extends StatelessWidget {
  const _NoReviewsDue();

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: const Column(
      children: [
        Icon(Icons.event_available_rounded, size: 36, color: AppColors.primary),
        SizedBox(height: 10),
        Text(
          'Chưa có quiz mới hoặc đến hạn',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 4),
        Text(
          'Các topic sẽ xuất hiện khi có từ mới hoặc từ đến hạn ôn.',
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

class _ReviewBottomNavigation extends StatelessWidget {
  const _ReviewBottomNavigation({required this.onHome});

  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: AppColors.surface,
      border: Border(top: BorderSide(color: AppColors.border)),
    ),
    padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _ReviewNavItem(
          icon: Icons.home_rounded,
          label: 'Trang chủ',
          onTap: onHome,
        ),
        const _ReviewNavItem(
          icon: Icons.refresh_rounded,
          label: 'Ôn tập',
          selected: true,
        ),
      ],
    ),
  );
}

class _ReviewNavItem extends StatelessWidget {
  const _ReviewNavItem({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: selected ? AppColors.primary : AppColors.textSecondary,
            size: 23,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}
