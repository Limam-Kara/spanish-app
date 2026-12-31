import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../progress.dart';
import '../theme.dart';
import '../widgets.dart';
import 'library.dart';
import 'sessions.dart';
import 'settings.dart';
import 'speaking.dart';

class _Stop {
  final String img;
  final String title;
  final String detail;
  final String action;
  final bool done;
  final Widget Function() page;
  const _Stop(
    this.img,
    this.title,
    this.detail,
    this.action,
    this.done,
    this.page,
  );
}

/// Tonight's study drawn as a metro line. Only the next stop has a button.
class TodayScreen extends StatelessWidget {
  final Content content;
  final Progress progress;
  final Future<void> Function() onRefresh;
  final VoidCallback onChanged;

  const TodayScreen({
    super.key,
    required this.content,
    required this.progress,
    required this.onRefresh,
    required this.onChanged,
  });

  Future<void> _open(BuildContext context, Widget page) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => page),
    );
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final due = progress.queueToday(content.wordIds).length;
    final learned = progress.learned(content.wordIds);
    final total = content.words.length;
    final streak = progress.streak;
    final talk = progress.nextRolePlay(content.rolePlays);

    final stops = <_Stop>[
      _Stop(
        '🃏',
        'Cards',
        due > 0
            ? (due == 1 ? '1 card to review' : '$due cards to review')
            : (progress.doneToday
                ? 'Finished'
                : 'No cards today, your streak is safe'),
        'Start cards',
        due == 0,
        () => CardsPage(content: content, progress: progress),
      ),
      _Stop(
        '🎧',
        'Listening',
        progress.listeningDone
            ? 'Finished'
            : 'Hear a phrase, guess the meaning',
        'Start listening',
        progress.listeningDone,
        () => ListeningPage(content: content, progress: progress),
      ),
      if (content.drills.isNotEmpty)
        _Stop(
          '🎯',
          'Weak points',
          progress.drillDone
              ? 'Finished'
              : 'Un or una, es or está, cuánto or cuenta',
          'Start weak points',
          progress.drillDone,
          () => DrillPage(content: content, progress: progress),
        ),
      if (talk != null)
        _Stop(
          '🎙️',
          'Speaking',
          progress.speakingDone ? 'Finished' : talk.title,
          'Start speaking',
          progress.speakingDone,
          () => SpeakingPage(
              content: content, progress: progress, rolePlay: talk),
        ),
      if (content.stories.isNotEmpty)
        _Stop(
          '📖',
          'Story',
          progress.storyDone ? 'Finished' : content.stories.last.title,
          'Read the story',
          progress.storyDone,
          () => StoryPage(story: content.stories.last, progress: progress),
        ),
    ];
    final next = stops.indexWhere((s) => !s.done);

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Row(
            children: [
              Expanded(child: Text('Hoy', style: t.displaySmall)),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings),
                onPressed: () => _open(
                  context,
                  SettingsPage(
                    content: content,
                    progress: progress,
                    onRefresh: onRefresh,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.local_fire_department,
                color: streak > 0 ? p.accent : p.rule,
                size: 26,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  streak == 0
                      ? streakMessage(0)
                      : 'Racha: $streak ${streak == 1 ? 'día' : 'días'}. ${streakMessage(streak)}',
                  style: t.bodyLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          for (var i = 0; i < stops.length; i++)
            _StopRow(
              stop: stops[i],
              first: i == 0,
              last: i == stops.length - 1,
              reached: next == -1 || i <= next,
              passed: next == -1 || i < next,
              isNext: i == next,
              onOpen: () => _open(context, stops[i].page()),
            ),
          if (next == -1) ...[
            const SizedBox(height: 12),
            Text('Done for today. ¡Hasta mañana!', style: t.titleLarge),
          ],
          const SizedBox(height: 32),
          Text('$learned of $total phrases learned', style: t.bodyMedium),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : learned / total,
              minHeight: 8,
              color: p.accent,
              backgroundColor: p.rule,
              semanticsLabel: 'Phrases learned',
            ),
          ),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  final _Stop stop;
  final bool first, last, reached, passed, isNext;
  final VoidCallback onOpen;
  const _StopRow({
    required this.stop,
    required this.first,
    required this.last,
    required this.reached,
    required this.passed,
    required this.isNext,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    const none = Color(0x00000000);

    final station = Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: stop.done ? p.accent : p.panel,
        border: Border.all(
          color: stop.done || isNext ? p.accent : p.rule,
          width: isNext ? 7 : 5,
        ),
      ),
      child: stop.done ? Icon(Icons.check, size: 18, color: p.onAccent) : null,
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                Container(
                  width: 6,
                  height: 10,
                  color: first ? none : (reached ? p.accent : p.rule),
                ),
                station,
                Expanded(
                  child: Container(
                    width: 6,
                    color: last ? none : (passed ? p.accent : p.rule),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stop.title,
                                style: t.titleLarge?.copyWith(
                                  color: isNext || stop.done ? p.ink : p.soft,
                                ),
                              ),
                              Text(
                                stop.detail,
                                style: t.bodyMedium?.copyWith(color: p.soft),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Picture(stop.img, size: isNext ? 56 : 40),
                      ],
                    ),
                    if (isNext) ...[
                      const SizedBox(height: 14),
                      FilledButton(onPressed: onOpen, child: Text(stop.action)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
