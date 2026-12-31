import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../progress.dart';
import '../services.dart';
import '../theme.dart';
import '../widgets.dart';

// ----------------------------------------------------------------- cards

class CardsPage extends StatefulWidget {
  final Content content;
  final Progress progress;
  final List<Word>? only; // extra practice with one topic
  const CardsPage({
    super.key,
    required this.content,
    required this.progress,
    this.only,
  });

  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  late List<Word> queue;
  int i = 0;
  bool flipped = false;
  bool englishFirst = true; // English to Spanish, like our voice quizzes
  bool practice = false; // extra practice: nothing is saved
  bool busy = false; // ignores a double tap while an answer is saved
  int? finishedStreak; // set when this session completes the day

  @override
  void initState() {
    super.initState();
    if (widget.only != null) {
      queue = List.of(widget.only!)..shuffle();
      practice = true;
      return;
    }
    final ids = widget.progress.queueToday(widget.content.wordIds).toSet();
    queue = widget.content.words.where((w) => ids.contains(w.es)).toList()
      ..shuffle();
  }

  Future<void> _answer(bool ok) async {
    if (busy) return;
    busy = true;
    final w = queue[i];
    if (!practice) await widget.progress.answer(w.es, ok);
    if (!ok) queue.add(w); // see it again before the end
    int? s;
    if (!practice && i + 1 >= queue.length) {
      s = await widget.progress.completeDay(widget.content.wordIds);
    }
    busy = false;
    if (!mounted) return;
    setState(() {
      i++;
      flipped = false;
      if (s != null) finishedStreak = s;
    });
  }

  void _flip() {
    setState(() => flipped = !flipped);
    if (flipped && englishFirst) Speaker.say(queue[i].es); // hear the answer
  }

  void _practise() => setState(() {
        queue = List.of(widget.only ?? widget.content.words)..shuffle();
        i = 0;
        flipped = false;
        practice = true;
        finishedStreak = null;
      });

  @override
  Widget build(BuildContext context) {
    if (i >= queue.length) {
      final s = finishedStreak;
      return SessionScaffold(
        progress: 1,
        child: SessionEnd(
          icon: s == null ? Icons.check_circle : Icons.local_fire_department,
          title: s == null
              ? '¡Muy bien!'
              : '¡Racha de $s ${s == 1 ? 'día' : 'días'}!',
          message: s == null
              ? (widget.only == null
                  ? 'No more cards today.'
                  : 'You practised the whole topic.')
              : '${streakMessage(s)} Your cards are done for today.',
          againLabel: widget.only == null
              ? 'Extra practice with all cards'
              : 'Another round',
          onAgain: _practise,
        ),
      );
    }

    final t = Theme.of(context).textTheme;
    final p = Palette.of(context);
    final w = queue[i];
    final es = SpanishText(w.es, style: t.headlineMedium);
    final en = Text(w.en, style: t.headlineMedium, textAlign: TextAlign.center);

    return SessionScaffold(
      progress: i / queue.length,
      actions: [
        TextButton(
          onPressed: () => setState(() {
            englishFirst = !englishFirst;
            flipped = false;
          }),
          child: Text(englishFirst ? 'English first' : 'Spanish first'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (practice)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                "Extra practice. It doesn't change your schedule.",
                style: t.bodyMedium?.copyWith(color: p.soft),
              ),
            ),
          Expanded(
            child: Material(
              color: p.panel,
              borderRadius: BorderRadius.circular(28),
              child: InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: _flip,
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        if (w.img.isNotEmpty) ...[
                          Picture(w.img, size: 112),
                          const SizedBox(height: 18),
                        ],
                        englishFirst ? en : es,
                        if (!englishFirst) SpeakButton(text: w.es),
                        if (flipped) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 22),
                            child: Container(
                              width: 48,
                              height: 4,
                              color: p.accent,
                            ),
                          ),
                          englishFirst ? es : en,
                          if (englishFirst) SpeakButton(text: w.es),
                          if (w.note.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              w.note,
                              style: t.bodyLarge?.copyWith(color: p.soft),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ] else ...[
                          const SizedBox(height: 22),
                          Text(
                            'Say it out loud, then check.',
                            style: t.bodyMedium?.copyWith(color: p.soft),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (flipped)
            AnswerButtons(no: 'Again', yes: 'Got it', onAnswer: _answer)
          else
            FilledButton(onPressed: _flip, child: const Text('Show answer')),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- listening

class ListeningPage extends StatefulWidget {
  final Content content;
  final Progress progress;
  const ListeningPage({
    super.key,
    required this.content,
    required this.progress,
  });

  @override
  State<ListeningPage> createState() => _ListeningPageState();
}

class _ListeningPageState extends State<ListeningPage> {
  static const _normal = 0.5;
  static const _slow = 0.3;

  List<Word> queue = [];
  int first = 0; // phrases in the round, without the repeats
  int understood = 0; // right the first time
  int i = 0;
  bool shown = false;
  bool busy = false;
  bool? hasVoice; // null while checking

  @override
  void initState() {
    super.initState();
    _newRound();
    _start();
  }

  Future<void> _start() async {
    final ok = await Speaker.prepare();
    if (!mounted) return;
    setState(() => hasVoice = ok);
    if (ok) _play(_normal);
  }

  void _newRound() {
    final byId = {for (final w in widget.content.words) w.es: w};
    queue = [
      for (final id in widget.progress.pickListening(byId.keys.toList()))
        byId[id]!,
    ];
    first = queue.length;
    understood = 0;
    i = 0;
    shown = false;
  }

  void _play(double rate) {
    if (i < queue.length) Speaker.say(queue[i].es, rate: rate);
  }

  Future<void> _answer(bool ok) async {
    if (busy) return;
    busy = true;
    final w = queue[i];
    await widget.progress.answerListening(w.es, ok);
    if (ok && i < first) understood++;
    if (!ok) queue.add(w); // hear it again before the end
    if (i + 1 >= queue.length) await widget.progress.finishListening();
    busy = false;
    if (!mounted) return;
    setState(() {
      i++;
      shown = false;
    });
    _play(_normal);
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

    if (hasVoice == null) {
      return const SessionScaffold(
        progress: 0,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (hasVoice == false) {
      return const SessionScaffold(
        progress: 0,
        child: SessionEnd(
          icon: Icons.volume_off,
          title: 'Your phone has no Spanish voice yet',
          message:
              'Open your phone settings, search for "text-to-speech" and install '
              'Spanish (Spain). Then come back here.',
        ),
      );
    }
    if (i >= queue.length) {
      return SessionScaffold(
        progress: 1,
        child: SessionEnd(
          icon: Icons.hearing,
          title: '¡Buen oído!',
          message: 'You understood $understood of $first the first time.',
          againLabel: 'Another round',
          onAgain: () {
            setState(_newRound);
            _play(_normal);
          },
        ),
      );
    }

    final w = queue[i];
    return SessionScaffold(
      progress: i / queue.length,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Material(
                      color: p.accent,
                      shape: const CircleBorder(),
                      child: IconButton(
                        iconSize: 64,
                        padding: const EdgeInsets.all(32),
                        color: p.onAccent,
                        tooltip: 'Play again',
                        icon: const Icon(Icons.volume_up),
                        onPressed: () => _play(_normal),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => _play(_slow),
                      child: const Text('Play slower'),
                    ),
                    const SizedBox(height: 20),
                    if (shown) ...[
                      if (w.img.isNotEmpty) Picture(w.img, size: 72),
                      SpanishText(w.es, style: t.headlineMedium),
                      const SizedBox(height: 8),
                      Text(
                        w.en,
                        style: t.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      if (w.note.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          w.note,
                          style: t.bodyLarge?.copyWith(color: p.soft),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ] else
                      Text(
                        'What does it mean? Say it in English, then check.',
                        style: t.bodyLarge?.copyWith(color: p.soft),
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (shown)
            AnswerButtons(
              no: 'I missed it',
              yes: 'I understood',
              onAnswer: _answer,
            )
          else
            FilledButton(
              onPressed: () => setState(() => shown = true),
              child: const Text('Show meaning'),
            ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------- weak points

class DrillPage extends StatefulWidget {
  final Content content;
  final Progress progress;
  const DrillPage({super.key, required this.content, required this.progress});

  @override
  State<DrillPage> createState() => _DrillPageState();
}

class _DrillPageState extends State<DrillPage> {
  late List<DrillPick> picks;
  int round = 0;
  int answered = 0;
  int score = 0;
  bool done = false;

  @override
  void initState() {
    super.initState();
    picks = widget.progress.pickDrill(widget.content.drills);
  }

  void _onAnswer(int i, bool ok) {
    widget.progress.answerDrill(picks[i].topic.id, picks[i].item.prompt, ok);
    setState(() {
      answered = i + 1;
      if (ok) score++;
    });
  }

  Future<void> _onDone() async {
    await widget.progress.finishDrill();
    if (mounted) setState(() => done = true);
  }

  void _again() => setState(() {
        picks = widget.progress.pickDrill(widget.content.drills);
        round++;
        answered = 0;
        score = 0;
        done = false;
      });

  @override
  Widget build(BuildContext context) {
    if (done) {
      return SessionScaffold(
        progress: 1,
        child: SessionEnd(
          icon: Icons.check_circle,
          title: '$score of ${picks.length}',
          message: score == picks.length
              ? '¡Perfecto! No mistakes this time.'
              : 'The ones you missed will come back first next time.',
          againLabel: 'Another round',
          onAgain: _again,
        ),
      );
    }
    return SessionScaffold(
      progress: picks.isEmpty ? 0 : answered / picks.length,
      child: SingleChildScrollView(
        child: QuizView(
          key: ValueKey(round),
          items: [for (final p in picks) p.item],
          canRetry: false,
          onAnswer: _onAnswer,
          onDone: _onDone,
        ),
      ),
    );
  }
}
