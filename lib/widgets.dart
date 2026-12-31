import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'services.dart';
import 'theme.dart';

final RegExp wordTokens = RegExp(r'\p{L}+|[^\p{L}]+', unicode: true);

/// Blue for un / el, pink for una / la, nothing for other words.
TextStyle? genderStyle(String token, Palette p) {
  switch (token.toLowerCase()) {
    case 'un':
    case 'el':
      return TextStyle(color: p.masculine, fontWeight: FontWeight.w600);
    case 'una':
    case 'la':
      return TextStyle(color: p.feminine, fontWeight: FontWeight.w600);
  }
  return null;
}

/// Spanish text with the articles coloured by gender.
class SpanishText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign align;
  const SpanishText(
    this.text, {
    super.key,
    this.style,
    this.align = TextAlign.center,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          for (final m in wordTokens.allMatches(text))
            TextSpan(text: m.group(0), style: genderStyle(m.group(0)!, p)),
        ],
      ),
      textAlign: align,
    );
  }
}

/// A picture for an emoji. Lessons can use any emoji: if the picture is not
/// in the app, the phone's own emoji is shown.
class Picture extends StatelessWidget {
  final String emoji;
  final double size;
  const Picture(this.emoji, {super.key, required this.size});

  static String assetFor(String emoji) {
    final code = emoji.runes
        .where((r) => r != 0xfe0f)
        .map((r) => r.toRadixString(16).padLeft(4, '0'))
        .join('-');
    return 'assets/pictures/$code.webp';
  }

  @override
  Widget build(BuildContext context) {
    if (emoji.isEmpty) return const SizedBox();
    return Image.asset(
      assetFor(emoji),
      width: size,
      height: size,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stack) =>
          Text(emoji, style: TextStyle(fontSize: size * 0.8, height: 1.1)),
    );
  }
}

/// A large row with a picture.
class PictureTile extends StatelessWidget {
  final String img;
  final String title;
  final String detail;
  final bool done;
  final VoidCallback onTap;
  const PictureTile({
    super.key,
    required this.img,
    required this.title,
    required this.detail,
    this.done = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final radius = BorderRadius.circular(22);
    return Material(
      color: p.panel,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Picture(img, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: t.titleMedium),
                    Text(
                      detail,
                      style: t.bodyMedium?.copyWith(color: p.soft),
                    ),
                  ],
                ),
              ),
              Icon(
                done ? Icons.check_circle : Icons.chevron_right,
                color: done ? p.accent : p.soft,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explains the two grammar colours.
class GenderKey extends StatelessWidget {
  const GenderKey({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Text.rich(
      TextSpan(
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: p.soft),
        children: [
          TextSpan(text: 'un, el', style: genderStyle('un', p)),
          const TextSpan(text: ' masculine      '),
          TextSpan(text: 'una, la', style: genderStyle('una', p)),
          const TextSpan(text: ' feminine'),
        ],
      ),
    );
  }
}

class SpeakButton extends StatelessWidget {
  final String text;
  final double rate;
  const SpeakButton({super.key, required this.text, this.rate = 0.45});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Listen',
        color: Palette.of(context).accent,
        icon: const Icon(Icons.volume_up),
        onPressed: () => Speaker.say(text, rate: rate),
      );
}

/// A full-screen exercise: a close button, a progress bar and nothing else.
class SessionScaffold extends StatelessWidget {
  final double progress;
  final List<Widget> actions;
  final Widget child;
  const SessionScaffold({
    super.key,
    required this.progress,
    this.actions = const [],
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        titleSpacing: 0,
        title: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            color: p.accent,
            backgroundColor: p.rule,
            semanticsLabel: 'Progress',
          ),
        ),
        actions: [...actions, const SizedBox(width: 20)],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: child,
        ),
      ),
    );
  }
}

/// The end of an exercise: what happened, then one clear way out.
class SessionEnd extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? againLabel;
  final VoidCallback? onAgain;
  const SessionEnd({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.againLabel,
    this.onAgain,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Icon(icon, size: 72, color: p.accent),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: t.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    style: t.bodyLarge?.copyWith(color: p.soft),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (againLabel != null) ...[
          OutlinedButton(onPressed: onAgain, child: Text(againLabel!)),
          const SizedBox(height: 12),
        ],
        FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Back to today'),
        ),
      ],
    );
  }
}

/// Two side-by-side answers, in reach of the thumb.
class AnswerButtons extends StatelessWidget {
  final String no;
  final String yes;
  final void Function(bool ok) onAnswer;
  const AnswerButtons({
    super.key,
    required this.no,
    required this.yes,
    required this.onAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => onAnswer(false),
            child: Text(no),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(
            onPressed: () => onAnswer(true),
            child: Text(yes),
          ),
        ),
      ],
    );
  }
}

class QuizView extends StatefulWidget {
  final List<QuizItem> items;
  final void Function(int index, bool correct)? onAnswer;
  final VoidCallback? onDone;
  final bool canRetry;

  /// Plays the part of the video where the answer is.
  final void Function(int second)? onReplay;
  const QuizView({
    super.key,
    required this.items,
    this.onAnswer,
    this.onDone,
    this.canRetry = true,
    this.onReplay,
  });

  @override
  State<QuizView> createState() => _QuizViewState();
}

class _QuizViewState extends State<QuizView> {
  int i = 0;
  int? picked;
  int score = 0;
  bool english = false;

  void _pick(int k) {
    if (picked != null) return;
    final ok = k == widget.items[i].answer;
    setState(() {
      picked = k;
      if (ok) score++;
    });
    widget.onAnswer?.call(i, ok);
  }

  void _next() {
    setState(() {
      i++;
      picked = null;
      english = false;
    });
    if (i >= widget.items.length) widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final n = widget.items.length;

    if (i >= n) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('You got $score of $n', style: t.headlineSmall),
          if (widget.canRetry) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() {
                i = 0;
                picked = null;
                score = 0;
              }),
              child: const Text('Try again'),
            ),
          ],
        ],
      );
    }

    final q = widget.items[i];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Question ${i + 1} of $n',
          style: t.bodyMedium?.copyWith(color: p.soft),
        ),
        const SizedBox(height: 8),
        Text(q.prompt, style: t.headlineSmall),
        if (english) ...[
          const SizedBox(height: 4),
          Text(q.promptEn, style: t.bodyLarge?.copyWith(color: p.soft)),
        ],
        if (q.promptEn.isNotEmpty || q.at != null)
          Wrap(
            children: [
              if (q.promptEn.isNotEmpty) ...[
                TextButton.icon(
                  onPressed: () => Speaker.say(q.prompt, rate: 0.4),
                  icon: const Icon(Icons.volume_up),
                  label: const Text('Listen'),
                ),
                TextButton.icon(
                  onPressed: () => setState(() => english = !english),
                  icon: const Icon(Icons.translate),
                  label: Text(english ? 'Hide English' : 'In English'),
                ),
              ],
              if (q.at != null && widget.onReplay != null)
                TextButton.icon(
                  onPressed: () => widget.onReplay!(q.at!),
                  icon: const Icon(Icons.replay),
                  label: const Text('Watch this part'),
                ),
            ],
          ),
        const SizedBox(height: 20),
        for (var k = 0; k < q.options.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _Option(
              text: english && k < q.optionsEn.length
                  ? '${q.options[k]}\n${q.optionsEn[k]}'
                  : q.options[k],
              right: picked != null && k == q.answer,
              wrong: picked == k && k != q.answer,
              onTap: picked == null ? () => _pick(k) : null,
            ),
          ),
        if (picked != null) ...[
          const SizedBox(height: 6),
          Text(
            picked == q.answer
                ? '¡Correcto!'
                : 'The answer is: ${q.options[q.answer]}',
            style: t.titleMedium?.copyWith(
              color: picked == q.answer ? p.good : p.bad,
            ),
          ),
          if (q.explain.isNotEmpty) Text(q.explain, style: t.bodyLarge),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _next,
            child: Text(i + 1 < n ? 'Next' : 'See my score'),
          ),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  final String text;
  final bool right;
  final bool wrong;
  final VoidCallback? onTap;
  const _Option({
    required this.text,
    required this.right,
    required this.wrong,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final mark = right ? p.good : (wrong ? p.bad : p.rule);
    final radius = BorderRadius.circular(16);
    return Material(
      color: right ? p.goodFill : (wrong ? p.badFill : p.panel),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: mark, width: 2),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (right) Icon(Icons.check, color: p.good),
              if (wrong) Icon(Icons.close, color: p.bad),
            ],
          ),
        ),
      ),
    );
  }
}
