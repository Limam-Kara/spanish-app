import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../progress.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';

/// A page title, then plain rows with a line between them.
class _LibraryList extends StatelessWidget {
  final String title;
  final Widget? header;
  final String empty;
  final List<Widget> rows;
  const _LibraryList({
    required this.title,
    this.header,
    required this.empty,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text(title, style: t.displaySmall),
        const SizedBox(height: 12),
        if (header != null) header!,
        const SizedBox(height: 8),
        if (rows.isEmpty) Text(empty, style: t.bodyLarge),
        for (final r in rows) ...[r, Divider(height: 1, color: p.rule)],
      ],
    );
  }
}

class _LibraryRow extends StatelessWidget {
  final String title;
  final String preview;
  final Widget Function() page;
  const _LibraryRow({
    required this.title,
    required this.preview,
    required this.page,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 10),
      title: Text(title, style: t.titleLarge),
      subtitle: Text(
        preview,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: t.bodyMedium?.copyWith(color: p.soft),
      ),
      trailing: Icon(Icons.chevron_right, color: p.soft),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => page()),
      ),
    );
  }
}

// --------------------------------------------------------------- stories

class StoriesScreen extends StatelessWidget {
  final Content content;
  final Progress progress;
  const StoriesScreen({
    super.key,
    required this.content,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return _LibraryList(
      title: 'Stories',
      empty: 'Your first story will appear here after a lesson.',
      rows: [
        for (final s in content.stories.reversed)
          _LibraryRow(
            title: s.title,
            preview: s.text.split('\n').first,
            page: () => StoryPage(story: s, progress: progress),
          ),
      ],
    );
  }
}

class StoryPage extends StatefulWidget {
  final Story story;
  final Progress progress;
  const StoryPage({super.key, required this.story, required this.progress});

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  String? word; // the word you tapped last

  void _tap(String w) {
    Speaker.say(w, rate: 0.4);
    setState(() => word = w);
  }

  @override
  void dispose() {
    Speaker.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final story = widget.story;
    final w = word;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Read the whole story',
            icon: const Icon(Icons.volume_up),
            onPressed: () => Speaker.say(story.text, rate: 0.4),
          ),
          const IconButton(
            tooltip: 'Stop reading',
            icon: Icon(Icons.stop),
            onPressed: Speaker.stop,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
        children: [
          Text(story.title, style: t.headlineMedium),
          const SizedBox(height: 8),
          Text(
            'Read it out loud. Tap any word to hear it and see what it means.',
            style: t.bodyMedium?.copyWith(color: p.soft),
          ),
          const SizedBox(height: 4),
          const GenderKey(),
          const SizedBox(height: 20),
          TappableText(text: story.text, onWord: _tap),
          if (story.questions.isNotEmpty) ...[
            const SizedBox(height: 28),
            Divider(height: 1, color: p.rule),
            const SizedBox(height: 24),
            QuizView(
              items: story.questions,
              onDone: widget.progress.finishStory,
            ),
          ],
        ],
      ),
      bottomNavigationBar: w == null
          ? null
          : _WordBar(word: w, meaning: story.glossary[w.toLowerCase()]),
    );
  }
}

/// Stays at the bottom of the story, so the text never jumps.
class _WordBar extends StatelessWidget {
  final String word;
  final String? meaning;
  const _WordBar({required this.word, this.meaning});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    return Material(
      color: p.panel,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word, style: t.titleLarge),
                    Text(meaning ?? 'A name', style: t.bodyLarge),
                  ],
                ),
              ),
              SpeakButton(text: word, rate: 0.4),
            ],
          ),
        ),
      ),
    );
  }
}

class TappableText extends StatefulWidget {
  final String text;
  final void Function(String word) onWord;
  const TappableText({super.key, required this.text, required this.onWord});

  @override
  State<TappableText> createState() => _TappableTextState();
}

class _TappableTextState extends State<TappableText> {
  final _recognizers = <TapGestureRecognizer>[];
  static final _letters = RegExp(r'^\p{L}', unicode: true);

  void _clear() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    final p = Palette.of(context);
    final spans = <TextSpan>[];
    for (final m in wordTokens.allMatches(widget.text)) {
      final tok = m.group(0)!;
      if (!_letters.hasMatch(tok)) {
        spans.add(TextSpan(text: tok));
        continue;
      }
      final r = TapGestureRecognizer()..onTap = () => widget.onWord(tok);
      _recognizers.add(r);
      spans.add(TextSpan(text: tok, recognizer: r, style: genderStyle(tok, p)));
    }
    return Text.rich(
      TextSpan(
        style: Theme.of(context).textTheme.bodyLarge
            ?.copyWith(fontSize: 20, height: 1.65),
        children: spans,
      ),
    );
  }
}

// --------------------------------------------------------------- grammar

class GrammarScreen extends StatelessWidget {
  final Content content;
  const GrammarScreen({super.key, required this.content});

  @override
  Widget build(BuildContext context) {
    return _LibraryList(
      title: 'Grammar',
      header: const GenderKey(),
      empty: 'Your first rule will appear here after a lesson.',
      rows: [
        for (final r in content.rules.reversed)
          _LibraryRow(
            title: r.title,
            preview: r.summary.split('\n').first,
            page: () => RulePage(rule: r),
          ),
      ],
    );
  }
}

class RulePage extends StatelessWidget {
  final Rule rule;
  const RulePage({super.key, required this.rule});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
        children: [
          Text(rule.title, style: t.headlineMedium),
          const SizedBox(height: 14),
          Text(rule.summary, style: t.bodyLarge),
          const SizedBox(height: 20),
          for (final e in rule.examples)
            Row(
              children: [
                Expanded(child: Text(e, style: t.titleMedium)),
                SpeakButton(text: e.split(' (').first),
              ],
            ),
          if (rule.quiz.isNotEmpty) ...[
            const SizedBox(height: 20),
            Divider(height: 1, color: p.rule),
            const SizedBox(height: 24),
            QuizView(items: rule.quiz),
          ],
        ],
      ),
    );
  }
}
