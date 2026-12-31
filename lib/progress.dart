import 'dart:convert';
import 'dart:math';

import 'models.dart';

/// Where the numbers are saved. On the phone this is SharedPreferences;
/// in the tests it is a simple map.
abstract class Store {
  int? getInt(String key);
  Future<void> setInt(String key, int value);
  Iterable<String> get keys;
}

int dayNumber(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

/// A study day starts at 5 am, so a session after midnight still counts
/// for the evening before.
const int dayStartHour = 5;

class Progress {
  final Store p;
  final DateTime Function() _now;

  Progress(this.p, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  int get today =>
      dayNumber(_now().subtract(const Duration(hours: dayStartHour)));

  // ---------------------------------------------------------- flashcards

  /// Days until the next review, by box. Box 0 = missed, still due today.
  static const intervals = [0, 1, 3, 7, 14, 30];
  static const newPerDay = 10;

  int box(String id) => p.getInt('box_$id') ?? 0;
  bool isIntroduced(String id) => p.getInt('box_$id') != null;
  int dueDay(String id) => p.getInt('due_$id') ?? 0;

  int get _newToday =>
      p.getInt('new_day') == today ? (p.getInt('new_count') ?? 0) : 0;

  /// Cards to do today: every review that is due, plus at most
  /// [newPerDay] new cards, oldest lessons first.
  List<String> queueToday(List<String> ids) {
    final left = max(0, newPerDay - _newToday);
    return [
      ...ids.where((id) => isIntroduced(id) && dueDay(id) <= today),
      ...ids.where((id) => !isIntroduced(id)).take(left),
    ];
  }

  Future<void> answer(String id, bool correct) async {
    if (!isIntroduced(id)) {
      final n = _newToday + 1;
      await p.setInt('new_day', today);
      await p.setInt('new_count', n);
    }
    final b = correct ? min(box(id) + 1, 5) : 0;
    await p.setInt('box_$id', b);
    await p.setInt('due_$id', today + intervals[b]);
  }

  int learned(List<String> ids) => ids.where((id) => box(id) >= 3).length;

  // ------------------------------------------------------ streak ("racha")
  // A day counts when you finish all the cards for that day.
  // Days with no cards to do are neutral: they never break the streak.
  // One "freeze" every 7 days covers a single missed day.

  int? get _lastDay => p.getInt('last_day');
  bool get doneToday => _lastDay == today;
  int get bestStreak => p.getInt('best_streak') ?? 0;

  bool get freezeAvailable {
    final f = p.getInt('last_freeze');
    return f == null || today - f >= 7;
  }

  /// Days that had cards waiting and were not finished, before today.
  /// 'next_due' is saved when a day is finished, so lessons added later
  /// can't break the streak for days that are already over.
  int get _missedDays {
    final last = _lastDay;
    if (last == null) return 0;
    return max(0, today - (p.getInt('next_due') ?? last + 1));
  }

  int get streak {
    if (_lastDay == null) return 0;
    final missed = _missedDays;
    if (missed == 0 || (missed == 1 && freezeAvailable)) {
      return p.getInt('streak') ?? 0;
    }
    return 0;
  }

  /// Called when today's cards are finished. Returns the new streak.
  Future<int> completeDay(List<String> ids) async {
    if (queueToday(ids).isNotEmpty) return streak;
    var s = streak;
    if (!doneToday) {
      if (s > 0 && _missedDays == 1) await p.setInt('last_freeze', today - 1);
      s += 1;
      await p.setInt('streak', s);
      await p.setInt('last_day', today);
      if (s > bestStreak) await p.setInt('best_streak', s);
    }
    await p.setInt('next_due', _nextDayWithCards(ids));
    return s;
  }

  int _nextDayWithCards(List<String> ids) {
    if (ids.isEmpty || ids.any((id) => !isIntroduced(id))) return today + 1;
    return ids.map(dueDay).reduce(min);
  }

  // ------------------------------------------- listening and weak points
  // A mistake adds 2 to a score, a right answer takes 1 away. The higher
  // the score, the sooner the phrase or question comes back.

  int listeningMisses(String id) => p.getInt('lm_$id') ?? 0;
  int drillMisses(String topic, String prompt) =>
      p.getInt('dm_$topic|$prompt') ?? 0;

  Future<void> answerListening(String id, bool correct) =>
      _score('lm_$id', correct);
  Future<void> answerDrill(String topic, String prompt, bool correct) =>
      _score('dm_$topic|$prompt', correct);

  Future<void> _score(String key, bool correct) =>
      p.setInt(key, max(0, (p.getInt(key) ?? 0) + (correct ? -1 : 2)));

  bool get listeningDone => p.getInt('listen_day') == today;
  bool get drillDone => p.getInt('drill_day') == today;
  bool get storyDone => p.getInt('story_day') == today;
  bool get speakingDone => p.getInt('speak_day') == today;
  Future<void> finishListening() => p.setInt('listen_day', today);
  Future<void> finishDrill() => p.setInt('drill_day', today);
  Future<void> finishStory() => p.setInt('story_day', today);
  Future<void> finishSpeaking() => p.setInt('speak_day', today);

  // ------------------------------------------------------------ speaking

  int speakingMisses(String id) => p.getInt('sm_$id') ?? 0;
  Future<void> answerSpeaking(String id, bool correct) =>
      _score('sm_$id', correct);

  int timesPlayed(RolePlay r) => p.getInt('rp_${r.id}') ?? 0;
  Future<void> finishRolePlay(RolePlay r) async {
    await p.setInt('rp_${r.id}', timesPlayed(r) + 1);
    await finishSpeaking();
  }

  // ---------------------------------------------------------- reminder

  bool get reminderOn => (p.getInt('remind_on') ?? 1) == 1;
  int get reminderMinute => p.getInt('remind_at') ?? 22 * 60;
  Future<void> setReminder({bool? on, int? minute}) async {
    if (on != null) await p.setInt('remind_on', on ? 1 : 0);
    if (minute != null) await p.setInt('remind_at', minute);
  }

  // -------------------------------------------------------------- videos

  bool videoDone(Video v) => (p.getInt('vw_${v.id}') ?? 0) > 0;
  Future<void> finishVideo(Video v) => p.setInt('vw_${v.id}', 1);

  /// The conversation you have played the least, in lesson order.
  RolePlay? nextRolePlay(List<RolePlay> all) => all.isEmpty
      ? null
      : all.reduce((a, b) => timesPlayed(b) < timesPlayed(a) ? b : a);

  /// Phrases for "Repeat after me": hard ones first, then words you know.
  List<String> pickSpeaking(List<String> ids, {int n = 8, Random? rng}) {
    final all = [...ids]..shuffle(rng);
    int rank(String id) => speakingMisses(id) * 2 + (isIntroduced(id) ? 1 : 0);
    all.sort((a, b) => rank(b).compareTo(rank(a)));
    return all.take(n).toList();
  }

  /// Up to half the round is phrases you misheard before. The rest are
  /// cards you have already met, then other phrases if there aren't enough.
  List<String> pickListening(List<String> ids, {int n = 10, Random? rng}) {
    final all = [...ids]..shuffle(rng);
    final missed = all.where((id) => listeningMisses(id) > 0).toList()
      ..sort((a, b) => listeningMisses(b).compareTo(listeningMisses(a)));
    final out = missed.take(n ~/ 2).toList();
    for (final pool in [
      all.where((id) => listeningMisses(id) == 0 && isIntroduced(id)),
      all.where((id) => listeningMisses(id) == 0),
      missed,
    ]) {
      for (final id in pool) {
        if (out.length >= n) break;
        if (!out.contains(id)) out.add(id);
      }
    }
    return out..shuffle(rng);
  }

  /// Every topic gets two questions. The other places go to the topics
  /// where you make the most mistakes.
  List<DrillPick> pickDrill(List<DrillTopic> topics, {int n = 9, Random? rng}) {
    final pools = <DrillTopic, List<QuizItem>>{
      for (final t in topics)
        t: ([...t.items]..shuffle(rng))
          ..sort(
            (a, b) => drillMisses(
              t.id,
              b.prompt,
            ).compareTo(drillMisses(t.id, a.prompt)),
          ),
    };
    final total = <DrillTopic, int>{
      for (final t in topics)
        t: t.items.fold(0, (sum, q) => sum + drillMisses(t.id, q.prompt)),
    };
    final count = <DrillTopic, int>{for (final t in topics) t: 0};
    final out = <DrillPick>[];

    void take(DrillTopic t) {
      out.add(DrillPick(t, pools[t]!.removeAt(0)));
      count[t] = count[t]! + 1;
    }

    for (var round = 0; round < 2; round++) {
      for (final t in topics) {
        if (out.length < n && pools[t]!.isNotEmpty) take(t);
      }
    }
    while (out.length < n) {
      final open = topics.where((t) => pools[t]!.isNotEmpty).toList()
        ..shuffle(rng);
      if (open.isEmpty) break;
      double need(DrillTopic t) => (total[t]! + 1) / count[t]!;
      take(open.reduce((a, b) => need(b) > need(a) ? b : a));
    }
    return out..shuffle(rng);
  }

  // -------------------------------------------------------------- backup

  static const _exact = {
    'streak',
    'last_day',
    'last_freeze',
    'best_streak',
    'next_due',
    'new_day',
    'new_count',
    'listen_day',
    'drill_day',
    'story_day',
    'speak_day',
  };
  static const _prefixes = ['box_', 'due_', 'lm_', 'dm_', 'sm_', 'rp_', 'vw_'];

  bool _isProgressKey(String k) =>
      _exact.contains(k) || _prefixes.any(k.startsWith);

  String exportJson() {
    final data = <String, int>{};
    for (final k in p.keys.where(_isProgressKey)) {
      final v = p.getInt(k);
      if (v != null) data[k] = v;
    }
    return jsonEncode({'app': 'spanish_app', 'v': 1, 'data': data});
  }

  /// Returns the number of values restored. Throws FormatException on bad input.
  Future<int> importJson(String raw) async {
    final j = jsonDecode(raw.trim());
    if (j is! Map || j['app'] != 'spanish_app' || j['data'] is! Map) {
      throw const FormatException('Not a Spanish app backup');
    }
    var n = 0;
    for (final e in (j['data'] as Map).entries) {
      final k = e.key.toString();
      if (_isProgressKey(k) && e.value is int) {
        await p.setInt(k, e.value as int);
        n++;
      }
    }
    return n;
  }
}

class DrillPick {
  final DrillTopic topic;
  final QuizItem item;
  DrillPick(this.topic, this.item);
}

String streakMessage(int s) {
  if (s == 0) return 'Finish your cards to start a streak.';
  if (s == 1) return '¡Buen comienzo!';
  if (s < 7) return '¡Muy bien! Keep going.';
  if (s < 14) return '¡Fantástico!';
  if (s < 30) return '¡Increíble! Barcelona is getting closer.';
  return '¡Eres una máquina!';
}
