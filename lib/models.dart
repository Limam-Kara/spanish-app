// ---------------------------------------------------------------- models

class QuizItem {
  final String prompt;
  final List<String> options;
  final int answer;
  final String explain;

  QuizItem.fromJson(Map<String, dynamic> j)
    : prompt = j['prompt'] as String,
      options = List<String>.from(j['options'] as List),
      answer = j['answer'] as int,
      explain = (j['explain'] ?? '') as String;
}

class Word {
  final String es;
  final String en;
  final String note;
  final int session;

  Word.fromJson(Map<String, dynamic> j)
    : es = j['es'] as String,
      en = j['en'] as String,
      note = (j['note'] ?? '') as String,
      session = (j['session'] ?? 0) as int;
}

class Rule {
  final String title;
  final String summary;
  final List<String> examples;
  final List<QuizItem> quiz;
  final int session;

  Rule.fromJson(Map<String, dynamic> j)
    : title = j['title'] as String,
      summary = j['summary'] as String,
      examples = List<String>.from((j['examples'] ?? []) as List),
      quiz = ((j['quiz'] ?? []) as List)
          .map((e) => QuizItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      session = (j['session'] ?? 0) as int;
}

class Story {
  final String title;
  final String text;
  final Map<String, String> glossary;
  final List<QuizItem> questions;
  final int session;

  Story.fromJson(Map<String, dynamic> j)
    : title = j['title'] as String,
      text = j['text'] as String,
      glossary = Map<String, String>.from((j['glossary'] ?? {}) as Map),
      questions = ((j['questions'] ?? []) as List)
          .map((e) => QuizItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      session = (j['session'] ?? 0) as int;
}

/// A weak-points topic (un/una, es/está...). Add new ones in content.json.
class DrillTopic {
  final String id;
  final String title;
  final String tip;
  final List<QuizItem> items;

  DrillTopic.fromJson(Map<String, dynamic> j)
    : id = j['id'] as String,
      title = j['title'] as String,
      tip = (j['tip'] ?? '') as String,
      items = ((j['items'] ?? []) as List)
          .map((e) => QuizItem.fromJson(e as Map<String, dynamic>))
          .toList();
}

class Content {
  final int version;
  final String updated;
  final List<Word> words;
  final List<Rule> rules;
  final List<Story> stories;
  final List<DrillTopic> drills;

  Content.fromJson(Map<String, dynamic> j)
    : version = (j['version'] ?? 0) as int,
      updated = (j['updated'] ?? '') as String,
      words = ((j['words'] ?? []) as List)
          .map((e) => Word.fromJson(e as Map<String, dynamic>))
          .toList(),
      rules = ((j['rules'] ?? []) as List)
          .map((e) => Rule.fromJson(e as Map<String, dynamic>))
          .toList(),
      stories = ((j['stories'] ?? []) as List)
          .map((e) => Story.fromJson(e as Map<String, dynamic>))
          .toList(),
      drills = ((j['drills'] ?? []) as List)
          .map((e) => DrillTopic.fromJson(e as Map<String, dynamic>))
          .toList();

  /// Card ids, in lesson order. The Spanish text is the id.
  List<String> get wordIds => [for (final w in words) w.es];
}
