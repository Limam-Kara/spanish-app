/// The daily reminder: which days, and what it says. Plain Dart, tested.
class Reminder {
  final DateTime when;
  final String title;
  final String body;
  const Reminder(this.when, this.title, this.body);
}

/// Friendly, and each one teaches a phrase.
const _lines = [
  ('¡Vamos!', 'Let’s go! Ten minutes of Spanish tonight.'),
  ('Poco a poco', 'Little by little. One small lesson is enough tonight.'),
  ('¿Tienes diez minutos?', 'Do you have ten minutes? Your cards are ready.'),
  ('Barcelona te espera', 'Barcelona is waiting for you. Learn one phrase now.'),
  ('¡Tú puedes!', 'You can do it! Say one sentence out loud.'),
  ('Un día más', 'One more day. That is how people learn.'),
  ('¿Qué tal hoy?', 'How was your day? Tell the app in Spanish.'),
  ('Paso a paso', 'Step by step. Start with five cards.'),
  ('¡Ánimo!', 'Come on, you’re doing well! Watch one short video.'),
  ('Hoy es un buen día', 'Today is a good day to order a coffee in Spanish.'),
  ('¿Hablamos?', 'Shall we talk? Try one conversation.'),
  ('Más vale tarde que nunca', 'Better late than never. It still counts!'),
  ('¡Casi listo!', 'Almost ready! Every phrase helps you in Barcelona.'),
  ('Te echamos de menos', 'We miss you. Come back for five minutes.'),
];

/// One reminder a day for the next two weeks. Nothing today if you studied.
/// They are planned again every time you open the app.
List<Reminder> planReminders({
  required DateTime now,
  required int minuteOfDay,
  required bool doneToday,
  required int streak,
  int days = 14,
}) {
  final out = <Reminder>[];
  // Before 5 am the study day is still yesterday.
  final skipToday = doneToday && now.hour >= 5;
  for (var d = 0; d < days; d++) {
    final when = DateTime(
      now.year,
      now.month,
      now.day + d,
      minuteOfDay ~/ 60,
      minuteOfDay % 60,
    );
    if (!when.isAfter(now) || (d == 0 && skipToday)) continue;
    final (title, body) = _lines[(when.day + when.month) % _lines.length];
    // Only the first one knows your streak: later it may have changed.
    if (out.isEmpty && streak > 1) {
      out.add(
        Reminder(when, 'Tu racha: $streak días', 'Your streak: $streak days. Keep it going, ten minutes is enough.'),
      );
    } else {
      out.add(Reminder(when, title, body));
    }
  }
  return out;
}
