import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../progress.dart';
import '../theme.dart';
import '../widgets.dart';
import 'sessions.dart';
import 'speaking.dart';

/// Every word in the app, grouped by topic, for free time.
class TopicsScreen extends StatelessWidget {
  final Content content;
  final Progress progress;
  final VoidCallback onChanged;
  const TopicsScreen({
    super.key,
    required this.content,
    required this.progress,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final topics = [
      for (final x in content.topics)
        if (content.words.any((w) => w.topic == x.id)) x,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text('Topics', style: t.displaySmall),
        const SizedBox(height: 4),
        Text(
          'Practise any topic when you have a free moment.',
          style: t.bodyMedium?.copyWith(color: p.soft),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < topics.length; i += 2) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _tile(context, topics[i])),
                const SizedBox(width: 12),
                Expanded(
                  child: i + 1 < topics.length
                      ? _tile(context, topics[i + 1])
                      : const SizedBox(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _tile(BuildContext context, Topic topic) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final words = content.words.where((w) => w.topic == topic.id).toList();
    final learned = progress.learned([for (final w in words) w.es]);
    final radius = BorderRadius.circular(22);
    return Material(
      color: p.panel,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => TopicPage(
                topic: topic,
                words: words,
                content: content,
                progress: progress,
              ),
            ),
          );
          onChanged();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Picture(topic.img, size: 60),
              const SizedBox(height: 10),
              Text(topic.title, style: t.titleMedium),
              const SizedBox(height: 2),
              Text(
                '$learned of ${words.length} learned',
                style: t.bodyMedium?.copyWith(color: p.soft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class TopicPage extends StatelessWidget {
  final Topic topic;
  final List<Word> words;
  final Content content;
  final Progress progress;
  const TopicPage({
    super.key,
    required this.topic,
    required this.words,
    required this.content,
    required this.progress,
  });

  void _open(BuildContext context, Widget page) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => page),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(topic.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => _open(
                    context,
                    CardsPage(
                      content: content,
                      progress: progress,
                      only: words,
                    ),
                  ),
                  child: const Text('Cards'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _open(
                    context,
                    SpeakingPage(
                      content: content,
                      progress: progress,
                      words: words,
                    ),
                  ),
                  child: const Text('Speak'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final w in words) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 52,
                    child: w.img.isEmpty ? null : Picture(w.img, size: 40),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SpanishText(
                          w.es,
                          style: t.titleMedium,
                          align: TextAlign.start,
                        ),
                        Text(
                          w.en,
                          style: t.bodyMedium?.copyWith(color: p.soft),
                        ),
                      ],
                    ),
                  ),
                  SpeakButton(text: w.es),
                ],
              ),
            ),
            Divider(height: 1, color: p.rule),
          ],
        ],
      ),
    );
  }
}
