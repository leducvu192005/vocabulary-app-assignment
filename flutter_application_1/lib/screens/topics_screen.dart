import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/topic_list_provider.dart';
import 'topic_placeholder_screen.dart';

const _topicPalettes = [
  _TopicPalette(Color(0xFFE8EAFE), Color(0xFF565BB0), Icons.forum_rounded),
  _TopicPalette(Color(0xFFFFE8E2), Color(0xFFB95E4D), Icons.restaurant_rounded),
  _TopicPalette(
    Color(0xFFE3F1FF),
    Color(0xFF397DB9),
    Icons.flight_takeoff_rounded,
  ),
  _TopicPalette(Color(0xFFFFF1D9), Color(0xFF9D752B), Icons.work_rounded),
  _TopicPalette(Color(0xFFE4F3E8), Color(0xFF45805A), Icons.school_rounded),
  _TopicPalette(Color(0xFFF4E8F7), Color(0xFF885794), Icons.home_rounded),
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
    'Cơ bản',
    'Giao tiếp',
    'Công việc',
    'Du lịch',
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
      backgroundColor: const Color(0xFFF8F8FC),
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
          final matchesCategory = _matchesCategory(item.topic.name, _category);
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
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: _SearchField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              onFilter: () {
                final next =
                    (_categories.indexOf(_category) + 1) % _categories.length;
                setState(() => _category = _categories[next]);
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'Khám phá chủ đề',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: const Color(0xFF27283A),
                fontWeight: FontWeight.w800,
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
                  selectedColor: const Color(0xFFE8EAFE),
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: selected
                        ? const Color(0xFF565BB0)
                        : const Color(0xFFE9E8EF),
                  ),
                  labelStyle: TextStyle(
                    color: selected
                        ? const Color(0xFF444A9F)
                        : const Color(0xFF696A78),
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
                    crossAxisCount: wide ? 3 : 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 184,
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

  void _openTopic(TopicListItem item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicPlaceholderScreen(topicName: item.topic.name),
      ),
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Chào buổi sáng'
        : hour < 18
        ? 'Chào buổi chiều'
        : 'Chào buổi tối';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting 👋',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: const Color(0xFF27283A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Hôm nay mình học thêm vài từ mới nhé!',
                  style: TextStyle(color: Color(0xFF777989)),
                ),
              ],
            ),
          ),
          const CircleAvatar(
            radius: 25,
            backgroundColor: Color(0xFFE8EAFE),
            child: Icon(
              Icons.person_rounded,
              size: 28,
              color: Color(0xFF565BB0),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF555BB0), Color(0xFF7779CF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26555BB0),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Hành trình học tập',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      color: Color(0xFFFFD17A),
                      size: 18,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Bắt đầu hôm nay',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _ProgressStat(value: '$learned', label: 'Từ đã học'),
              const SizedBox(width: 24),
              _ProgressStat(value: '$total', label: 'Từ khả dụng'),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFFFFD17A),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onContinue,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Tiếp tục học'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF4F55A7),
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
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
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 22,
        ),
      ),
      Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.82),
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
                color: Color(0xFF777989),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Color(0xFFEAEAF1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(
                  color: Color(0xFF696FC1),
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
              backgroundColor: const Color(0xFFE8EAFE),
              foregroundColor: const Color(0xFF565BB0),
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
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFEDEDF3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D252445),
                blurRadius: 13,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.background,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      palette.icon,
                      color: palette.foreground,
                      size: 23,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_outward_rounded,
                    color: palette.foreground,
                    size: 19,
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF2D2E40),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$words từ vựng',
                style: const TextStyle(color: Color(0xFF777989), fontSize: 12),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: palette.background,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.foreground,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${(progress * 100).round()}%',
                    style: TextStyle(
                      color: palette.foreground,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.auto_stories_rounded, size: 42, color: Color(0xFF696FC1)),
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
              color: Color(0xFFE8EAFE),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 44, color: const Color(0xFF565BB0)),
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
            style: const TextStyle(color: Color(0xFF777989), height: 1.45),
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
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEAEAF1))),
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
            color: selected ? const Color(0xFF565BB0) : const Color(0xFF9A9BA8),
            size: 23,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? const Color(0xFF565BB0)
                  : const Color(0xFF777989),
            ),
          ),
        ],
      ),
    ),
  );
}
