/// Compares what the phone heard with the sentence you wanted to say.
/// Plain Dart, so it can be tested without a phone.
class CheckedWord {
  final String text;
  final bool ok;
  const CheckedWord(this.text, this.ok);
}

class SpeechCheck {
  final List<CheckedWord> words;
  final double score; // 0 to 1
  final String heard;
  const SpeechCheck(this.words, this.score, this.heard);

  bool get perfect => score >= 0.999;
  bool get almost => !perfect && score >= 0.6;
}

const _accents = {'á': 'a', 'é': 'e', 'í': 'i', 'ó': 'o', 'ú': 'u', 'ü': 'u'};

/// The phone often writes numbers as digits.
const _numbers = {
  '1': 'un',
  '2': 'dos',
  '3': 'tres',
  '4': 'cuatro',
  '5': 'cinco',
  '6': 'seis',
  '7': 'siete',
  '8': 'ocho',
  '9': 'nueve',
  '10': 'diez',
  '12': 'doce',
  '20': 'veinte',
  '40': 'cuarenta',
  '50': 'cincuenta',
};

/// Names and small polite words that don't make an answer wrong.
const _optional = {'limo', 'hola', 'favor', 'si', 'gracias', 'perdon'};

final _token = RegExp(r'[\p{L}\d]+', unicode: true);

String normalWord(String w) {
  final s = w.toLowerCase().split('').map((c) => _accents[c] ?? c).join();
  final n = _numbers[s] ?? s;
  return n == 'uno' ? 'un' : n;
}

List<String> _tokens(String s) =>
    [for (final m in _token.allMatches(s)) m.group(0)!];

/// Best match between any accepted answer and anything the phone heard.
SpeechCheck checkSpeech(List<String> answers, List<String> heard) {
  SpeechCheck? best;
  for (final h in heard.isEmpty ? const [''] : heard) {
    for (final a in answers) {
      final c = _check(a, h);
      if (best == null || c.score > best.score) best = c;
    }
  }
  return best ?? const SpeechCheck([], 0, '');
}

SpeechCheck _check(String answer, String heard) {
  final shown = _tokens(answer);
  final want = shown.map(normalWord).toList();
  final got = _tokens(heard).map(normalWord).toList();

  // Longest common run of words, in order.
  final t = List.generate(
    want.length + 1,
    (_) => List.filled(got.length + 1, 0),
  );
  for (var i = want.length - 1; i >= 0; i--) {
    for (var j = got.length - 1; j >= 0; j--) {
      t[i][j] = want[i] == got[j]
          ? t[i + 1][j + 1] + 1
          : (t[i + 1][j] >= t[i][j + 1] ? t[i + 1][j] : t[i][j + 1]);
    }
  }
  final ok = List.filled(want.length, false);
  var i = 0, j = 0;
  while (i < want.length && j < got.length) {
    if (want[i] == got[j]) {
      ok[i++] = true;
      j++;
    } else if (t[i + 1][j] >= t[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }

  var needed = 0, right = 0;
  final words = <CheckedWord>[];
  for (var k = 0; k < want.length; k++) {
    final polite = _optional.contains(want[k]) ||
        (want[k] == 'por' && k + 1 < want.length && want[k + 1] == 'favor');
    if (!polite) {
      needed++;
      if (ok[k]) right++;
    }
    words.add(CheckedWord(shown[k], ok[k] || (polite && got.isNotEmpty)));
  }
  final score = got.isEmpty ? 0.0 : (needed == 0 ? 1.0 : right / needed);
  return SpeechCheck(words, score, heard);
}
