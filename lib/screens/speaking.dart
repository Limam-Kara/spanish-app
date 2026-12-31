import 'package:material_ui/material_ui.dart';

import '../mic.dart';
import '../models.dart';
import '../progress.dart';
import '../services.dart';
import '../speech.dart';
import '../theme.dart';
import '../widgets.dart';

// ------------------------------------------------------- the Speak tab

class SpeakScreen extends StatelessWidget {
  final Content content;
  final Progress progress;
  final VoidCallback onChanged;
  const SpeakScreen({
    super.key,
    required this.content,
    required this.progress,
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      children: [
        Text('Speak', style: t.displaySmall),
        const SizedBox(height: 16),
        PictureTile(
          img: '🎙️',
          title: 'Repeat after me',
          detail: 'Hear a phrase, then say it. 8 phrases.',
          onTap: () => _open(
            context,
            SpeakingPage(content: content, progress: progress),
          ),
        ),
        const SizedBox(height: 24),
        Text('Conversations', style: t.titleLarge),
        const SizedBox(height: 4),
        Text(
          'First you repeat your lines. Then you say them from memory.',
          style: t.bodyMedium?.copyWith(color: p.soft),
        ),
        const SizedBox(height: 14),
        for (final r in content.rolePlays) ...[
          PictureTile(
            img: r.img,
            title: r.title,
            detail: r.place,
            done: progress.timesPlayed(r) > 0,
            onTap: () => _open(
              context,
              SpeakingPage(content: content, progress: progress, rolePlay: r),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        Text(
          "Your phone's speech service turns your voice into text. It may need "
          'internet. It checks your words, not your accent.',
          style: t.bodyMedium?.copyWith(color: p.soft),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------- a session

class _Line {
  final String es, en, img;
  const _Line(this.es, this.en, this.img);
}

/// Repeat after me, then (with a [rolePlay]) the same lines from memory.
class SpeakingPage extends StatefulWidget {
  final Content content;
  final Progress progress;
  final RolePlay? rolePlay;
  final List<Word>? words; // practise only these words
  const SpeakingPage({
    super.key,
    required this.content,
    required this.progress,
    this.rolePlay,
    this.words,
  });

  @override
  State<SpeakingPage> createState() => _SpeakingPageState();
}

class _SpeakingPageState extends State<SpeakingPage> {
  late List<_Line> lines;
  int i = 0; // the repeat part, then the conversation
  int right = 0;
  int round = 0;
  bool english = false; // translation of the other person's line
  bool hint = false;

  List<Turn> get turns => widget.rolePlay?.turns ?? const [];
  int get total => lines.length + turns.length;
  bool get repeating => i < lines.length;

  @override
  void initState() {
    super.initState();
    _newRound();
    _play();
  }

  void _newRound() {
    final r = widget.rolePlay;
    if (r != null) {
      lines = [for (final x in r.turns) _Line(x.answers.first, x.en, r.img)];
    } else {
      final words = widget.words ?? widget.content.words;
      final byId = {for (final w in words) w.es: w};
      lines = [
        for (final id in widget.progress.pickSpeaking(byId.keys.toList()))
          _Line(byId[id]!.es, byId[id]!.en, byId[id]!.img),
      ];
    }
    i = 0;
    right = 0;
    english = false;
    hint = false;
  }

  void _play() {
    if (repeating) {
      Speaker.say(lines[i].es);
    } else if (i < total) {
      Speaker.say(turns[i - lines.length].say, pitch: 0.85);
    }
  }

  Future<void> _done(bool ok) async {
    final counted = turns.isEmpty || !repeating;
    if (repeating) await widget.progress.answerSpeaking(lines[i].es, ok);
    if (ok && counted) right++;
    if (i + 1 >= total) {
      final r = widget.rolePlay;
      r == null
          ? await widget.progress.finishSpeaking()
          : await widget.progress.finishRolePlay(r);
    }
    if (!mounted) return;
    setState(() {
      i++;
      english = false;
      hint = false;
    });
    _play();
  }

  @override
  void dispose() {
    Mic.cancel();
    Speaker.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (i >= total) {
      final n = turns.isEmpty ? lines.length : turns.length;
      return SessionScaffold(
        progress: 1,
        child: SessionEnd(
          icon: Icons.record_voice_over,
          title: '¡Bien hablado!',
          message: turns.isEmpty
              ? 'You said $right of $n phrases well.'
              : 'You said $right of $n lines from memory.',
          againLabel: turns.isEmpty ? 'Another round' : 'Play it again',
          onAgain: () {
            setState(() {
              _newRound();
              round++;
            });
            _play();
          },
        ),
      );
    }
    return SessionScaffold(
      progress: i / total,
      child: repeating ? _repeat(context) : _talk(context),
    );
  }

  Widget _repeat(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final l = lines[i];
    return Center(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (l.img.isNotEmpty) Center(child: Picture(l.img, size: 104)),
            const SizedBox(height: 16),
            SpanishText(l.es, style: t.headlineMedium),
            const SizedBox(height: 6),
            Text(
              l.en,
              style: t.bodyLarge?.copyWith(color: p.soft),
              textAlign: TextAlign.center,
            ),
            Center(child: SpeakButton(text: l.es)),
            const SizedBox(height: 20),
            SpeakBox(
              key: ValueKey('r$round-$i'),
              answers: [l.es],
              onDone: _done,
            ),
          ],
        ),
      ),
    );
  }

  Widget _talk(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final k = i - lines.length;
    final turn = turns[k];
    final first = turn.answers.first.split(' ').take(2).join(' ');
    // Reversed, so the newest line is always next to your thumb.
    return ListView(
      reverse: true,
      children: [
        SpeakBox(
          key: ValueKey('t$round-$i'),
          answers: turn.answers,
          onDone: _done,
        ),
        const SizedBox(height: 18),
        if (hint)
          Text(
            'It starts with: $first…',
            style: t.titleMedium,
            textAlign: TextAlign.center,
          )
        else
          TextButton(
            onPressed: () => setState(() => hint = true),
            child: const Text('Give me a hint'),
          ),
        const SizedBox(height: 6),
        Text(turn.task, style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: 22),
        _Bubble(
          text: turn.say,
          translation: english ? turn.sayEn : null,
          img: widget.rolePlay!.img,
          onPlay: () => Speaker.say(turn.say, pitch: 0.85),
          onTranslate: () => setState(() => english = !english),
        ),
        for (var b = k - 1; b >= 0; b--) ...[
          const SizedBox(height: 10),
          _Bubble(text: turns[b].answers.first, mine: true),
          const SizedBox(height: 10),
          _Bubble(text: turns[b].say),
        ],
        const SizedBox(height: 8),
        Text(
          widget.rolePlay!.place,
          style: t.bodyMedium?.copyWith(color: p.soft),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// A line in the conversation. Yours are green, on the right.
class _Bubble extends StatelessWidget {
  final String text;
  final String? translation;
  final String img;
  final bool mine;
  final VoidCallback? onPlay;
  final VoidCallback? onTranslate;
  const _Bubble({
    required this.text,
    this.translation,
    this.img = '',
    this.mine = false,
    this.onPlay,
    this.onTranslate,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    return Padding(
      padding: EdgeInsets.only(left: mine ? 48 : 0, right: mine ? 0 : 48),
      child: Material(
        color: mine ? p.goodFill : p.panel,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(text, style: t.titleMedium),
              if (translation != null)
                Text(
                  translation!,
                  style: t.bodyMedium?.copyWith(color: p.soft),
                ),
              if (onPlay != null)
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Listen again',
                      color: p.accent,
                      icon: const Icon(Icons.volume_up),
                      onPressed: onPlay,
                    ),
                    TextButton(
                      onPressed: onTranslate,
                      child: Text(
                        translation == null ? 'Show English' : 'Hide English',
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

// ------------------------------------------------------ the microphone

enum _Step { ready, listening, checked, noMic }

/// Microphone button, then the check. Without a microphone you say the
/// sentence, look at the answer and mark yourself.
class SpeakBox extends StatefulWidget {
  final List<String> answers;
  final void Function(bool ok) onDone;
  const SpeakBox({super.key, required this.answers, required this.onDone});

  @override
  State<SpeakBox> createState() => _SpeakBoxState();
}

class _SpeakBoxState extends State<SpeakBox> {
  _Step step = _Step.ready;
  List<String> heard = const [];
  SpeechCheck? check;
  bool sent = false; // ignores a double tap

  Future<void> _start() async {
    final ok = await Mic.prepare();
    if (!mounted) return;
    if (!ok) {
      setState(() => step = _Step.noMic);
      return;
    }
    setState(() {
      heard = const [];
      step = _Step.listening;
    });
    await Mic.listen(
      onWords: (w) {
        if (mounted && step == _Step.listening) setState(() => heard = w);
      },
      onEnd: () {
        if (!mounted || step != _Step.listening) return;
        final c = checkSpeech(widget.answers, heard);
        setState(() {
          check = c;
          step = _Step.checked;
        });
        if (!c.perfect) Speaker.say(widget.answers.first);
      },
    );
  }

  void _send(bool ok) {
    if (sent) return;
    sent = true;
    widget.onDone(ok);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    switch (step) {
      case _Step.ready:
      case _Step.listening:
        final on = step == _Step.listening;
        return Column(
          children: [
            Material(
              color: on ? p.bad : p.accent,
              shape: const CircleBorder(),
              child: IconButton(
                iconSize: 44,
                padding: const EdgeInsets.all(24),
                color: on ? p.badFill : p.onAccent,
                tooltip: on ? 'Stop' : 'Speak',
                icon: Icon(on ? Icons.stop : Icons.mic),
                onPressed: on ? Mic.stop : _start,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              on
                  ? (heard.isEmpty || heard.first.isEmpty
                      ? 'Listening…'
                      : heard.first)
                  : 'Tap and speak',
              style: t.bodyLarge?.copyWith(color: p.soft),
              textAlign: TextAlign.center,
            ),
          ],
        );
      case _Step.noMic:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              "The microphone isn't available. Allow it for Español in your "
              'phone settings. For now, say it out loud and mark yourself.',
              style: t.bodyMedium?.copyWith(color: p.soft),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            SpanishText(widget.answers.first, style: t.titleLarge),
            const SizedBox(height: 14),
            AnswerButtons(
              no: 'Not yet',
              yes: 'I said it right',
              onAnswer: _send,
            ),
          ],
        );
      case _Step.checked:
        final c = check!;
        final silent = c.heard.isEmpty;
        return Material(
          color: c.perfect ? p.goodFill : p.panel,
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  c.perfect
                      ? '¡Perfecto!'
                      : silent
                          ? "I didn't hear anything"
                          : c.almost
                              ? '¡Casi! Look at the marked words.'
                              : 'Listen and try again.',
                  style: t.titleMedium?.copyWith(
                    color: c.perfect ? p.good : p.ink,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    style: t.titleLarge,
                    children: [
                      for (final w in c.words) ...[
                        TextSpan(
                          text: w.text,
                          style: w.ok || silent
                              ? null
                              : TextStyle(
                                  color: p.bad,
                                  decoration: TextDecoration.underline,
                                ),
                        ),
                        const TextSpan(text: ' '),
                      ],
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                if (!c.perfect && !silent) ...[
                  const SizedBox(height: 6),
                  Text(
                    'The phone heard: ${c.heard}',
                    style: t.bodyMedium?.copyWith(color: p.soft),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 16),
                if (c.perfect)
                  FilledButton(
                    onPressed: () => _send(true),
                    child: const Text('Continue'),
                  )
                else ...[
                  FilledButton(
                    onPressed: _start,
                    child: const Text('Try again'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => _send(true),
                          child: const Text('I said it right'),
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: () => _send(false),
                          child: const Text('Skip'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
    }
  }
}
