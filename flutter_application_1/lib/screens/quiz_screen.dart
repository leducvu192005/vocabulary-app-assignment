import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/app_colors.dart';
import '../providers/quiz_provider.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key, required this.topicName});

  final String topicName;

  @override
  Widget build(BuildContext context) {
    final quiz = context.watch<QuizProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(topicName),
        backgroundColor: AppColors.background,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.record_voice_over_outlined),
            tooltip: 'Chọn giọng đọc',
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'default',
                child: Row(
                  children: [
                    Icon(Icons.check, color: AppColors.primary),
                    SizedBox(width: 8),
                    Text('Giọng mặc định'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: switch (quiz.status) {
          QuizStatus.insufficientData => _EmptyQuiz(
            onBack: () => Navigator.of(context).pop(),
          ),
          QuizStatus.completed => _QuizComplete(quiz: quiz),
          QuizStatus.ready => _QuestionBody(quiz: quiz),
        },
      ),
    );
  }
}

class _QuestionBody extends StatelessWidget {
  const _QuestionBody({required this.quiz});

  final QuizProvider quiz;

  @override
  Widget build(BuildContext context) {
    final question = quiz.currentQuestion!;
    final progress = quiz.questionNumber / quiz.questionCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Câu ${quiz.questionNumber} / ${quiz.questionCount}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.primaryLight,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Text(
                  'CHỌN NGHĨA ĐÚNG',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      question.word.word,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(
                        Icons.volume_up_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                if (question.word.example?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  Text(
                    question.word.example!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: ListView.separated(
              itemCount: question.options.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _AnswerTile(
                label: String.fromCharCode(65 + index),
                answer: question.options[index],
                selected: quiz.selectedAnswer == question.options[index],
                answered: quiz.hasAnswered,
                correct: question.isCorrect(question.options[index]),
                onTap: () => quiz.selectAnswer(question.options[index]),
              ),
            ),
          ),
          if (quiz.hasAnswered) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Text(
                quiz.isSelectedAnswerCorrect(quiz.selectedAnswer!)
                    ? 'Chính xác, bạn làm tốt lắm!'
                    : 'Đáp án đúng được đánh dấu bên trên.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: quiz.isSelectedAnswerCorrect(quiz.selectedAnswer!)
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: quiz.nextQuestion,
              icon: const Icon(Icons.arrow_forward_rounded),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              label: Text(
                quiz.questionNumber == quiz.questionCount
                    ? 'Xem kết quả'
                    : 'Tiếp tục',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.label,
    required this.answer,
    required this.selected,
    required this.answered,
    required this.correct,
    required this.onTap,
  });

  final String label;
  final String answer;
  final bool selected;
  final bool answered;
  final bool correct;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showCorrect = answered && correct;
    final showWrongSelected = answered && selected && !correct;
    final color = showCorrect
        ? AppColors.success
        : showWrongSelected
        ? AppColors.error
        : AppColors.primary;
    final background = showCorrect
        ? AppColors.success.withValues(alpha: 0.10)
        : showWrongSelected
        ? AppColors.error.withValues(alpha: 0.08)
        : AppColors.surface;
    return Semantics(
      button: true,
      selected: selected,
      label:
          '$label. $answer${showCorrect
              ? ', đáp án đúng'
              : showWrongSelected
              ? ', đáp án bạn chọn, chưa đúng'
              : ''}',
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: answered ? null : onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected || showCorrect ? color : AppColors.border,
                width: selected || showCorrect ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    answer,
                    style: const TextStyle(
                      fontSize: 16,
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (showCorrect)
                  Icon(Icons.check_circle_rounded, color: color)
                else if (showWrongSelected)
                  Icon(Icons.cancel_rounded, color: color),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyQuiz extends StatelessWidget {
  const _EmptyQuiz({required this.onBack});
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.menu_book_rounded,
            size: 56,
            color: AppColors.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Chưa đủ dữ liệu để tạo quiz',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Cần ít nhất bốn nghĩa khác nhau để tạo một câu hỏi.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          OutlinedButton(
            onPressed: onBack,
            child: const Text('Quay lại chủ đề'),
          ),
        ],
      ),
    ),
  );
}

class _QuizComplete extends StatelessWidget {
  const _QuizComplete({required this.quiz});

  final QuizProvider quiz;

  @override
  Widget build(BuildContext context) {
    final percentage = (quiz.accuracy * 100).round();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          '$percentage%',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 6),

        Text(
          '${quiz.score} câu đúng · ${quiz.incorrectCount} câu sai',
          style: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
        ),

        const SizedBox(height: 24),

        Text(
          'Từ cần ôn lại',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 4),

        if (quiz.mistakes.isEmpty)
          const Text(
            'Không có từ sai.',
            style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
          )
        else ...[
          for (final mistake in quiz.mistakes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                mistake.question.word.word,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(mistake.question.correctMeaning),
            ),
        ],

        const SizedBox(height: 20),

        FilledButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.replay),
          label: const Text('Làm bài tiếp'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),

        const SizedBox(height: 8),

        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text('Về danh sách chủ đề'),
        ),
      ],
    );
  }
}

class _QuizResultStat extends StatelessWidget {
  const _QuizResultStat({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }
}

class _QuizMistakeAnswer extends StatelessWidget {
  const _QuizMistakeAnswer({
    required this.label,
    required this.answer,
    required this.color,
    required this.icon,
  });

  final String label;
  final String answer;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 3),
              Text(
                answer,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 9),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _MistakeAnswer extends StatelessWidget {
  const _MistakeAnswer({
    required this.label,
    required this.answer,
    required this.color,
    required this.icon,
  });

  final String label;
  final String answer;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                answer,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
