import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/app_colors.dart';
import '../data/services/quiz_engine.dart';
import '../data/services/review_scheduler.dart';
import '../data/repositories/word_progress_repository.dart';
import '../providers/quiz_provider.dart';
import '../providers/topic_list_provider.dart';
import 'quiz_screen.dart';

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
  static const _categories = [
    'Tất cả',
    'Chưa bắt đầu',
    'Đang học',
    'Đã hoàn thành',
  ];
  final _searchController = TextEditingController();
  String _query = '';
  String _category = 'Tất cả';

  @override
  void initState() {
    super.initState();
    final provider = context.read<TopicListProvider>();
    Future.microtask(provider.load);
  }

  @override
  void dispose() {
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
              child: switch (provider.status) {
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
                      provider.errorMessage ?? 'Đã xảy ra lỗi khi tải dữ liệu.',
                  action: FilledButton.icon(
                    onPressed: provider.load,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Thử lại'),
                  ),
                ),
                TopicListStatus.success => _buildHome(provider),
              },
            ),
            const _BottomNavigation(),
          ],
        ),
      ),
    );
  }

  Widget _buildHome(TopicListProvider provider) {
    final learned = provider.items.fold<int>(
      0,
      (sum, item) => sum + item.learnedCount,
    );
    final total = provider.items.fold<int>(
      0,
      (sum, item) => sum + item.wordCount,
    );
    final progress = total == 0 ? 0.0 : (learned / total).clamp(0.0, 1.0);
    final normalizedQuery = _query.trim().toLowerCase();
    final items = provider.items
        .where((item) {
          final matchesQuery = item.topic.name.toLowerCase().contains(
            normalizedQuery,
          );
          final matchesCategory = switch (_category) {
            'Tất cả' => true,
            'Chưa bắt đầu' => item.learnedCount == 0,
            'Đang học' =>
              item.learnedCount > 0 && item.learnedCount < item.wordCount,
            'Đã hoàn thành' =>
              item.wordCount > 0 && item.learnedCount == item.wordCount,
            _ => true,
          };
          return matchesQuery && matchesCategory;
        })
        .toList(growable: false);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: _WelcomeHeader()),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 18),
            child: _ProgressCard(
              learned: learned,
              total: total,
              progress: progress,
              onContinue: provider.items.isEmpty
                  ? null
                  : () => _openTopic(provider.items.first),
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
        SliverToBoxAdapter(
          child: SizedBox(
            height: 56,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = _categories[index];
                final selected = category == _category;
                return ChoiceChip(
                  label: Text(category),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = category),
                  selectedColor: AppColors.primaryLight,
                  backgroundColor: AppColors.surface,
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                );
              },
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

  bool _matchesCategory(String name, String category) {
    if (category == 'Tất cả' || category == 'Cơ bản') return true;
    final topic = name.toLowerCase();
    return switch (category) {
      'Giao tiếp' =>
        topic.contains('communication') ||
            topic.contains('daily') ||
            topic.contains('conversation'),
      'Công việc' =>
        topic.contains('work') ||
            topic.contains('business') ||
            topic.contains('job'),
      'Du lịch' =>
        topic.contains('travel') ||
            topic.contains('journey') ||
            topic.contains('tour'),
      _ => true,
    };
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
      maxQuestionCount: candidateWords.length,
    );
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => QuizProvider(
            questions: questions,
            progressRepository: progressRepository,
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
    required this.total,
    required this.progress,
    required this.onContinue,
  });

  final int learned;
  final int total;
  final double progress;
  final VoidCallback? onContinue;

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
                      '$learned / $total từ đã học',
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

class _ProgressStat extends StatelessWidget {
  const _ProgressStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          color: AppColors.surface,
          fontWeight: FontWeight.w800,
          fontSize: 22,
        ),
      ),
      Text(
        label,
        style: TextStyle(
          color: AppColors.surface.withValues(alpha: 0.82),
          fontSize: 12,
        ),
      ),
    ],
  );
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onFilter,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            decoration: InputDecoration(
              hintText: 'Tìm chủ đề hoặc từ vựng…',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.textSecondary,
              ),
              filled: true,
              fillColor: AppColors.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: AppColors.primaryDark,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Semantics(
          label: 'Bộ lọc chủ đề',
          child: IconButton.filledTonal(
            onPressed: onFilter,
            icon: const Icon(Icons.tune_rounded),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primaryLight,
              foregroundColor: AppColors.primary,
              minimumSize: const Size(52, 52),
            ),
          ),
        ),
      ],
    );
  }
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
        padding: const EdgeInsets.all(16),
        child: Column(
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
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 35),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                label: Text(
                  words == 0 ? 'Chưa có từ khả dụng' : 'Bắt đầu kiểm tra',
                ),
                icon: words == 0 ? null : const Icon(Icons.play_arrow_rounded),
                onPressed: words == 0 ? null : onTap,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _topicIcon(String name) {
    final value = name.toLowerCase();
    if (value.contains('food') ||
        value.contains('ăn') ||
        value.contains('restaurant'))
      return Icons.restaurant_outlined;
    if (value.contains('travel') || value.contains('du lịch'))
      return Icons.flight_outlined;
    if (value.contains('school') ||
        value.contains('education') ||
        value.contains('trường'))
      return Icons.school_outlined;
    if (value.contains('work') ||
        value.contains('business') ||
        value.contains('công việc'))
      return Icons.work_outline;
    if (value.contains('weather') || value.contains('thời tiết'))
      return Icons.cloud_outlined;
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
  const _BottomNavigation();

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
        children: const [
          _NavItem(
            icon: Icons.home_rounded,
            label: 'Trang chủ',
            selected: true,
          ),
          _NavItem(icon: Icons.refresh_rounded, label: 'Ôn tập'),
          _NavItem(icon: Icons.bookmark_border_rounded, label: 'Đã lưu'),
          _NavItem(icon: Icons.person_outline_rounded, label: 'Hồ sơ'),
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
  });

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    label: label,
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
