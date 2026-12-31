import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:spanish_app/models.dart';
import 'package:spanish_app/progress.dart';
import 'package:spanish_app/reminders.dart';
import 'package:spanish_app/speech.dart';

class MapStore implements Store {
  final Map<String, int> data = {};
  @override
  int? getInt(String key) => data[key];
  @override
  Future<void> setInt(String key, int value) async => data[key] = value;
  @override
  Iterable<String> get keys => data.keys;
}

class Sim {
  final store = MapStore();
  DateTime now = DateTime(2027, 1, 4, 22);
  late final Progress p = Progress(store, now: () => now);
  void nextDay([int n = 1]) =>
      now = DateTime(now.year, now.month, now.day + n, 22);

  /// Does all of today's cards. Returns how many there were.
  Future<int> study(List<String> ids, {bool Function(String)? right}) async {
    final q = p.queueToday(ids);
    for (final id in q) {
      if (!(right?.call(id) ?? true)) await p.answer(id, false);
      await p.answer(id, true);
    }
    if (q.isNotEmpty) await p.completeDay(ids);
    return q.length;
  }
}

void main() {
  final content = Content.fromJson(
    jsonDecode(File('assets/content.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final ids = content.wordIds;

  test('a perfect student never loses the streak', () async {
    final s = Sim();
    final some = ids.take(200).toList(); // small enough to have days off
    var before = 0;
    final load = <int>[];
    for (var d = 0; d < 90; d++) {
      expect(s.p.streak >= before, true);
      final n = await s.study(some);
      load.add(n);
      expect(s.p.streak, n > 0 ? before + 1 : before);
      before = s.p.streak;
      s.nextDay();
    }
    print('cards per day: ${load.take(30).join(' ')}');
    expect(load.first, 10);
    expect(load.reduce(max) <= 50, true);
    expect(load.contains(0), true); // the case that used to break it
  });

  test('the daily load stays reasonable with all the cards', () async {
    final s = Sim();
    for (var d = 0; d < 90; d++) {
      expect(await s.study(ids) <= 50, true);
      s.nextDay();
    }
    expect(s.p.learned(ids), ids.length); // all of them before the trip
  });

  test('one missed day uses the freeze, two reset the streak', () async {
    final s = Sim();
    await s.study(ids);
    s.nextDay();
    await s.study(ids);
    s.nextDay(2);
    expect(s.p.streak, 2);
    await s.study(ids);
    expect(s.p.streak, 3);
    expect(s.p.freezeAvailable, false);
    s.nextDay(2);
    expect(s.p.streak, 0);
    await s.study(ids);
    expect(s.p.streak, 1);
    expect(s.p.bestStreak, 3);
    final t = Sim();
    await t.study(ids);
    t.nextDay(3);
    expect(t.p.streak, 0);
  });

  test('new lessons never break the streak for days that are over', () async {
    final s = Sim();
    final few = ids.take(5).toList();
    await s.study(few);
    s.nextDay();
    await s.study(few); // next review in 3 days
    s.nextDay(2);
    expect(s.p.queueToday(few).length, 0);
    expect(s.p.queueToday(ids).length, 10); // a new lesson arrived
    expect(s.p.streak, 2);
    await s.study(ids);
    expect(s.p.streak, 3);
  });

  test('missed cards stay due, and an unfinished day does not count', () async {
    final s = Sim();
    final q = s.p.queueToday(ids);
    for (final id in q) {
      await s.p.answer(id, false);
    }
    expect(s.p.queueToday(ids).length, 10); // no extra new cards either
    await s.p.completeDay(ids);
    expect(s.p.doneToday, false);
    await s.study(ids);
    expect(s.p.doneToday, true);
    expect(s.p.queueToday(ids).length, 0);
  });

  test('after midnight is still the same evening', () async {
    final s = Sim();
    await s.study(ids);
    s.now = DateTime(2027, 1, 6, 3, 30); // 3:30 am, the evening of Jan 5
    await s.study(ids);
    expect(s.p.streak, 2);
    expect(s.p.freezeAvailable, true);
  });

  test('listening: ten phrases, misheard ones come back', () async {
    final s = Sim();
    await s.p.answerListening(ids[40], false);
    for (var k = 0; k < 50; k++) {
      final r = s.p.pickListening(ids, rng: Random(k));
      expect(r.length, 10);
      expect(r.toSet().length, 10);
      expect(r.contains(ids[40]), true);
    }
    expect(s.p.pickListening(ids.take(3).toList()).length, 3);
    expect(s.p.pickListening([]).length, 0);
  });

  test('drill: covers every topic, more of the weak one', () async {
    final s = Sim();
    final weak = content.drills[2];
    for (final q in weak.items) {
      await s.p.answerDrill(weak.id, q.prompt, false);
    }
    for (var k = 0; k < 50; k++) {
      final r = s.p.pickDrill(content.drills, rng: Random(k));
      expect(r.length, 9);
      expect(r.map((e) => e.item.prompt).toSet().length, 9);
      expect(r.where((e) => e.topic == weak).length >= 3, true);
      for (final t in content.drills) {
        expect(r.where((e) => e.topic == t).length >= 2, true);
      }
    }
  });

  test('backup keeps everything', () async {
    final s = Sim();
    await s.study(ids);
    await s.p.answerListening(ids.first, false);
    await s.p.answerDrill('un_una', 'x', false);
    final t = Sim();
    expect(await t.p.importJson(s.p.exportJson()), s.store.data.length);
    expect(t.store.data.toString().length, s.store.data.toString().length);
    expect(t.p.streak, 1);
  });

  test('every question has a valid answer', () {
    final all = [
      for (final d in content.drills) ...d.items,
      for (final r in content.rules) ...r.quiz,
      for (final st in content.stories) ...st.questions,
      for (final v in content.videos) ...[...v.questions, ...?v.rule?.quiz],
    ];
    for (final q in all) {
      expect(q.answer >= 0 && q.answer < q.options.length, true);
      expect(q.options.toSet().length, q.options.length);
    }
  });

  test('speech: accents, digits and small words are forgiven', () {
    expect(checkSpeech(['¿Dónde está el baño?'], ['donde esta el baño']).perfect,
        true);
    expect(checkSpeech(['Una mesa para dos'], ['una mesa para 2']).perfect, true);
    final half = checkSpeech(['Quiero un café con leche'], ['quiero un té']);
    expect(half.perfect, false);
    expect(half.words.where((w) => w.ok).length, 2);
    expect(checkSpeech(['La cuenta, por favor'], ['']).score, 0);
    for (final r in content.rolePlays) {
      for (final t in r.turns) {
        expect(checkSpeech(t.answers, [t.answers.first]).perfect, true);
      }
    }
  });

  test('every word has a topic and a full lesson exists', () {
    final topics = {for (final t in content.topics) t.id};
    for (final w in content.words) {
      expect(topics.contains(w.topic), true);
    }
    expect(ids.toSet().length, ids.length);
  });

  test('videos: help in English, times inside the video, and saved', () async {
    expect(content.videos.length, 5);
    final s = Sim();
    for (final v in content.videos) {
      expect(v.id.length, 11);
      expect(v.rule != null, true);
      for (final q in v.questions) {
        expect(q.promptEn.isNotEmpty, true);
        expect(q.optionsEn.length, q.options.length);
        expect(q.at! < v.minutes * 60, true);
      }
      expect(s.p.videoDone(v), false);
      await s.p.finishVideo(v);
      expect(s.p.videoDone(v), true);
    }
    final t = Sim();
    await t.p.importJson(s.p.exportJson());
    expect(t.p.videoDone(content.videos.first), true);
  });

  test('reminder: 10 pm, one a day, none when you studied', () {
    List<Reminder> plan(DateTime now, {bool done = false, int streak = 0}) =>
        planReminders(
          now: now,
          minuteOfDay: 22 * 60,
          doneToday: done,
          streak: streak,
        );
    final evening = plan(DateTime(2027, 1, 4, 18), streak: 3);
    expect(evening.length, 14);
    expect(evening.first.when, DateTime(2027, 1, 4, 22));
    expect(evening.first.title.contains('3'), true);
    expect(evening[1].title.contains('3'), false);
    expect(plan(DateTime(2027, 1, 4, 18), done: true).first.when,
        DateTime(2027, 1, 5, 22));
    expect(plan(DateTime(2027, 1, 4, 23)).first.when,
        DateTime(2027, 1, 5, 22));
    // You studied at 1 am: that was last night, so tonight still counts.
    expect(plan(DateTime(2027, 1, 5, 1), done: true).first.when,
        DateTime(2027, 1, 5, 22));
    // The clocks change on March 28.
    final spring = plan(DateTime(2027, 3, 26, 12));
    expect(spring.every((r) => r.when.hour == 22), true);
  });
}
