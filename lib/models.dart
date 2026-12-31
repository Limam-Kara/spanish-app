// ---------------------------------------------------------------- models

class QuizItem {
  final String prompt;
  final List<String> options;
  final int answer;
  final String explain;
  final String promptEn; // English help, only for questions in Spanish
  final List<String> optionsEn;
  final int? at; // the second in the video where the answer is

  QuizItem.fromJson(Map<String, dynamic> j)
      : prompt = j['prompt'] as String,
        promptEn = (j['promptEn'] ?? '') as String,
        optionsEn = List<String>.from((j['optionsEn'] ?? []) as List),
        at = j['at'] as int?,
        options = List<String>.from(j['options'] as List),
        answer = j['answer'] as int,
        explain = (j['explain'] ?? '') as String;
}

class Word {
  final String es;
  final String en;
  final String note;
  final String topic;
  final String img; // an emoji, shown as a picture
  final int session;

  Word.fromJson(Map<String, dynamic> j)
      : es = j['es'] as String,
        en = j['en'] as String,
        note = (j['note'] ?? '') as String,
        topic = (j['topic'] ?? '') as String,
        img = (j['img'] ?? '') as String,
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
  final String img;
  final Map<String, String> glossary;
  final List<QuizItem> questions;
  final int session;

  Story.fromJson(Map<String, dynamic> j)
      : title = j['title'] as String,
        text = j['text'] as String,
        img = (j['img'] ?? '') as String,
        glossary = Map<String, String>.from((j['glossary'] ?? {}) as Map),
        questions = ((j['questions'] ?? []) as List)
            .map((e) => QuizItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        session = (j['session'] ?? 0) as int;
}

/// A group of words, such as Food or City. Words point to it by id.
class Topic {
  final String id;
  final String title;
  final String img;

  Topic.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        title = j['title'] as String,
        img = (j['img'] ?? '') as String;
}

/// One exchange in a conversation: the other person speaks, you answer.
class Turn {
  final String say;
  final String sayEn;
  final String task;
  final String en;
  final List<String> answers; // the first one is shown, the others also count

  Turn.fromJson(Map<String, dynamic> j)
      : say = j['say'] as String,
        sayEn = j['sayEn'] as String,
        task = j['task'] as String,
        en = j['en'] as String,
        answers = List<String>.from(j['answers'] as List);
}

class RolePlay {
  final String id;
  final String title;
  final String place;
  final String img;
  final List<Turn> turns;

  RolePlay.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        title = j['title'] as String,
        place = (j['place'] ?? '') as String,
        img = (j['img'] ?? '') as String,
        turns = (j['turns'] as List)
            .map((e) => Turn.fromJson(e as Map<String, dynamic>))
            .toList();
}

/// A YouTube video with questions and one grammar rule from it.
class Video {
  final String id; // the part after v= in the link
  final String title;
  final String channel;
  final String level;
  final int minutes;
  final String about;
  final Map<String, String> words; // Spanish to English, to read first
  final List<QuizItem> questions;
  final Rule? rule;

  Video.fromJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        title = j['title'] as String,
        channel = j['channel'] as String,
        level = j['level'] as String,
        minutes = j['minutes'] as int,
        about = (j['about'] ?? '') as String,
        words = Map<String, String>.from((j['words'] ?? {}) as Map),
        questions = ((j['questions'] ?? []) as List)
            .map((e) => QuizItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        rule = j['rule'] == null
            ? null
            : Rule.fromJson(j['rule'] as Map<String, dynamic>);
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
  final List<Topic> topics;
  final List<RolePlay> rolePlays;
  final List<Video> videos;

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
            .toList(),
        topics = ((j['topics'] ?? []) as List)
            .map((e) => Topic.fromJson(e as Map<String, dynamic>))
            .toList(),
        rolePlays = ((j['roleplays'] ?? []) as List)
            .map((e) => RolePlay.fromJson(e as Map<String, dynamic>))
            .toList(),
        videos = ((j['videos'] ?? []) as List)
            .map((e) => Video.fromJson(e as Map<String, dynamic>))
            .toList();

  /// Card ids, in lesson order. The Spanish text is the id.
  List<String> get wordIds => [for (final w in words) w.es];
}
