import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import '../app/app_colors.dart';
import '../data/services/quiz_engine.dart';
import '../data/services/review_scheduler.dart';
import '../data/repositories/word_progress_repository.dart';
import '../providers/quiz_provider.dart';
import '../providers/topic_list_provider.dart';
import 'quiz_screen.dart';
import 'review_screen.dart';
import 'statistics_screen.dart';
import '../data/repositories/quiz_history_repository.dart';

const _topicPalettes = [
  _TopicPalette(
    AppColors.primaryLight,
    AppColors.primary,
    Icons.menu_book_rounded,
  ),
  _TopicPalette(
    AppColors.primaryLight,
    AppColors.primary,
    Icons.restaurant_rounded,
  ),
  _TopicPalette(
    AppColors.primaryLight,
    AppColors.primary,
    Icons.flight_takeoff_rounded,
  ),
  _TopicPalette(AppColors.primaryLight, AppColors.primary, Icons.work_rounded),
  _TopicPalette(
    AppColors.primaryLight,
    AppColors.primary,
    Icons.school_rounded,
  ),
  _TopicPalette(AppColors.primaryLight, AppColors.primary, Icons.cloud_rounded),
];

class _TopicPalette {
  const _TopicPalette(this.background, this.foreground, this.icon);

  final Color background;
  final Color foreground;
  final IconData icon;
}

class TopicsScreen extends StatefulWidget {
  const TopicsScreen({super.key});

  @override
  State<TopicsScreen> createState() => _TopicsScreenState();
}

class _TopicsScreenState extends State<TopicsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  bool _showReview = false;
  bool _showStatistics = false;
  Timer? _offlineRefreshTimer;

  @override
  void initState() {
    super.initState();
    final provider = context.read<TopicListProvider>();
    Future.microtask(provider.load);
    _offlineRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      final current = context.read<TopicListProvider>();
      if (current.isOffline) current.load(showLoading: false);
    });
  }

  @override
  void dispose() {
    _offlineRefreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TopicListProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _showStatistics
                  ? const StatisticsScreen()
                  : _showReview
                  ? const ReviewScreen(showBottomNavigation: false)
                  : switch (provider.status) {
                      TopicListStatus.loading => const _LoadingState(),
                      TopicListStatus.empty => const _MessageState(
                        icon: Icons.auto_stories_rounded,
                        title: 'Chưa có chủ đề nào',
                        message: 'Các chủ đề mới sẽ xuất hiện ở đây.',
                      ),
                      TopicListStatus.error => _MessageState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Chưa tải được chủ đề',
                        message:
                            provider.errorMessage ??
                            'Đã xảy ra lỗi khi tải dữ liệu.',
                        action: FilledButton.icon(
                          onPressed: provider.load,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Thử lại'),
                        ),
                      ),
                      TopicListStatus.success => _buildHome(provider),
                    },
            ),
            _BottomNavigation(
              reviewSelected: _showReview,
              statisticsSelected: _showStatistics,
              onHome: () => setState(() {
                _showReview = false;
                _showStatistics = false;
              }),
              onReview: () => setState(() {
                _showReview = true;
                _showStatistics = false;
              }),
              onStatistics: () => setState(() {
                _showReview = false;
                _showStatistics = true;
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHome(TopicListProvider provider) {
    final total = provider.words.length;
    final learned = provider.words
        .where((word) => provider.progress[word.id]?.isLearned ?? false)
        .length;
    final studying = provider.words.where((word) {
      final box = provider.progress[word.id]?.box;
      return box != null && box < 4;
    }).length;
    final notStarted = provider.words
        .where((word) => !provider.progress.containsKey(word.id))
        .length;
    final progress = total == 0 ? 0.0 : (learned / total).clamp(0.0, 1.0);
    final normalizedQuery = _query.trim().toLowerCase();
    final items = provider.items
        .where(
          (item) => item.topic.name.toLowerCase().contains(normalizedQuery),
        )
        .toList(growable: false);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: _WelcomeHeader()),
        if (provider.isOffline)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: _OfflineNotice(),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
            child: _ProgressCard(
              learned: learned,
              studying: studying,
              notStarted: notStarted,
              total: total,
              progress: progress,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              'Chủ đề học tập',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Tìm chủ đề',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Xóa tìm kiếm',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
        ),
        if (items.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _MessageState(
              icon: Icons.search_off_rounded,
              title: 'Chưa tìm thấy chủ đề',
              message: 'Hãy thử từ khóa hoặc danh mục khác nhé.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.crossAxisExtent >= 600;
                return SliverGrid.builder(
                  itemCount: items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: wide ? 3 : 1,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 204,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _TopicTile(
                      title: item.topic.name,
                      words: item.wordCount,
                      learned: item.learnedCount,
                      palette: _topicPalettes[index % _topicPalettes.length],
                      onTap: () => _openTopic(item),
                    );
                  },
                );
              },
            ),
          ),
      ],
    );
  }

  Future<void> _openTopic(TopicListItem item) async {
    final topicProvider = context.read<TopicListProvider>();
    final progressRepository = WordProgressRepository();
    final progress = await progressRepository.loadAll();
    if (!mounted) return;
    final now = DateTime.now();
    final scheduler = ReviewScheduler();
    final topicWords = topicProvider.words
        .where((word) => word.topicId == item.topic.id)
        .toList(growable: false);
    final ordered = scheduler.orderWords(
      words: topicWords,
      progress: progress,
      today: now,
    );
    final dueCount = topicWords.where((word) {
      final item = progress[word.id];
      return item != null &&
          !DateTime(
            item.nextReviewDate.year,
            item.nextReviewDate.month,
            item.nextReviewDate.day,
          ).isAfter(DateTime(now.year, now.month, now.day));
    }).length;
    final candidateWords = ordered
        .take(
          dueCount +
              (topicWords.length -
                  progress.keys
                      .where((id) => topicWords.any((word) => word.id == id))
                      .length),
        )
        .toList();
    final hasFresh = topicWords.any((word) => !progress.containsKey(word.id));
    if (ordered.isEmpty && !hasFresh) {
      final next = scheduler.nextReviewDate(progress, today: now);
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              _NextReviewScreen(topicName: item.topic.name, date: next),
        ),
      );
      return;
    }
    final questions = QuizEngine().createQuiz(
      topicId: item.topic.id,
      words: [
        ...topicProvider.words.where((word) => word.topicId != item.topic.id),
        ...candidateWords,
      ],
      wordOrder: candidateWords.map((word) => word.id).toList(),
      maxQuestionCount: QuizEngine.maxQuestions,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => QuizProvider(
            questions: questions,
            progressRepository: progressRepository,
            historyRepository: QuizHistoryRepository(),
            topicName: item.topic.name,
            scheduler: scheduler,
          ),
          child: QuizScreen(topicName: item.topic.name),
        ),
      ),
    );
    if (mounted) await topicProvider.load();
  }
}

class _NextReviewScreen extends StatelessWidget {
  const _NextReviewScreen({required this.topicName, required this.date});
  final String topicName;
  final DateTime? date;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(topicName)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          date == null
              ? 'Chưa đến thời gian ôn tập.'
              : 'Chưa đến thời gian ôn tập. Ngày ôn tập tiếp theo: ${date!.day.toString().padLeft(2, '0')}/${date!.month.toString().padLeft(2, '0')}/${date!.year}.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}

class _WelcomeHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DevWorld',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Cùng học thêm một chút mỗi ngày.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.learned,
    required this.studying,
    required this.notStarted,
    required this.total,
    required this.progress,
  });

  final int learned;
  final int studying;
  final int notStarted;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.auto_stories_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tiến trình học',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '$total từ vựng',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ProgressMetric(
                  label: 'Đã học',
                  count: learned,
                  color: AppColors.success,
                ),
              ),
              Expanded(
                child: _ProgressMetric(
                  label: 'Đang học',
                  count: studying,
                  color: AppColors.primary,
                ),
              ),
              Expanded(
                child: _ProgressMetric(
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
              minHeight: 7,
              backgroundColor: AppColors.primaryLight,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '$count',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
      Text(
        label,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
      ),
    ],
  );
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.title,
    required this.words,
    required this.learned,
    required this.palette,
    required this.onTap,
  });

  final String title;
  final int words;
  final int learned;
  final _TopicPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = words == 0 ? 0.0 : (learned / words).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(_topicIcon(title), color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        words == 0
                            ? '0 từ khả dụng · Chưa có từ để học'
                            : '$words từ vựng · $learned đã học',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (words > 0) ...[
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                borderRadius: BorderRadius.circular(8),
              ),
            ],
            if (words > 0) ...[
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  label: Text(
                    words == 0 ? 'Chưa có từ khả dụng' : 'Bắt đầu kiểm tra',
                  ),
                  icon: words == 0
                      ? null
                      : const Icon(Icons.play_arrow_rounded),
                  onPressed: words == 0 ? null : onTap,
                ),
              ),
            ] else ...[
              const SizedBox(height: 5),
              const Text('Chưa có từ khả dụng'),
            ],
          ],
        ),
      ),
    );
  }

  IconData _topicIcon(String name) {
    final value = name.toLowerCase();
    if (value.contains('food') ||
        value.contains('ăn') ||
        value.contains('restaurant')) {
      return Icons.restaurant_outlined;
    }
    if (value.contains('travel') || value.contains('du lịch')) {
      return Icons.flight_outlined;
    }
    if (value.contains('school') ||
        value.contains('education') ||
        value.contains('trường')) {
      return Icons.school_outlined;
    }
    if (value.contains('work') ||
        value.contains('business') ||
        value.contains('công việc')) {
      return Icons.work_outline;
    }
    if (value.contains('weather') || value.contains('thời tiết')) {
      return Icons.cloud_outlined;
    }
    return Icons.menu_book_outlined;
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.auto_stories_rounded,
          size: 42,
          color: AppColors.primaryDark,
        ),
        SizedBox(height: 16),
        CircularProgressIndicator(),
        SizedBox(height: 12),
        Text('Đang chuẩn bị bài học…'),
      ],
    ),
  );
}

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: AppColors.primaryLight,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
    ),
    child: const Row(
      children: [
        Icon(Icons.cloud_off_rounded, color: AppColors.primaryDark, size: 20),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Đang ngoại tuyến · Bạn đang dùng dữ liệu đã lưu trên thiết bị.',
            style: TextStyle(color: AppColors.primaryDark, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 44, color: AppColors.primary),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.reviewSelected,
    required this.statisticsSelected,
    required this.onHome,
    required this.onReview,
    required this.onStatistics,
  });

  final bool reviewSelected;
  final bool statisticsSelected;
  final VoidCallback onHome;
  final VoidCallback onReview;
  final VoidCallback onStatistics;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            icon: Icons.home_rounded,
            label: 'Trang chủ',
            selected: !reviewSelected && !statisticsSelected,
            onTap: onHome,
          ),
          _NavItem(
            icon: Icons.refresh_rounded,
            label: 'Ôn tập',
            selected: reviewSelected,
            onTap: onReview,
          ),
          _NavItem(
            icon: Icons.bar_chart_rounded,
            label: 'Thống kê',
            selected: statisticsSelected,
            onTap: onStatistics,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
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
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    label: label,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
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
    ),
  );
}
