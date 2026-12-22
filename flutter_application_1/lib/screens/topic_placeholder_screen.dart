import 'package:material_ui/material_ui.dart';

class TopicPlaceholderScreen extends StatelessWidget {
  const TopicPlaceholderScreen({super.key, required this.topicName});

  final String topicName;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(topicName)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Bạn đã chọn chủ đề "$topicName". Nội dung học sẽ được bổ sung ở giai đoạn sau.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  }
}
