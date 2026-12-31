import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

import 'services.dart';

/// The phone's own speech recognition, set to Spanish (Spain).
class Mic {
  static final SpeechToText _stt = SpeechToText();
  static bool _ready = false;
  static void Function()? _onEnd;
  static Timer? _guard;

  /// Asks for the microphone the first time. False if it can't be used.
  static Future<bool> prepare() async {
    if (_ready) return true;
    try {
      _ready = await _stt.initialize(
        onError: (_) => _end(),
        onStatus: (s) {
          if (s.startsWith('done')) _end();
        },
        options: [SpeechToText.androidNoBluetooth],
      );
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  /// [onWords] gets every version the phone heard, best first.
  /// [onEnd] is called once, when the phone stops listening.
  static Future<void> listen({
    required void Function(List<String> heard) onWords,
    required void Function() onEnd,
  }) async {
    await Speaker.stop();
    _onEnd = onEnd;
    _guard?.cancel();
    _guard = Timer(const Duration(seconds: 16), stop);
    try {
      await _stt.listen(
        onResult: (r) =>
            onWords([for (final a in r.alternates) a.recognizedWords]),
        listenOptions: SpeechListenOptions(
          localeId: 'es_ES',
          listenFor: const Duration(seconds: 14),
          pauseFor: const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      _end();
    }
  }

  static Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
    // Gives the last words a moment to arrive.
    Timer(const Duration(milliseconds: 700), _end);
  }

  static Future<void> cancel() async {
    _onEnd = null;
    _guard?.cancel();
    try {
      await _stt.cancel();
    } catch (_) {}
  }

  static void _end() {
    _guard?.cancel();
    final f = _onEnd;
    _onEnd = null;
    f?.call();
  }
}
