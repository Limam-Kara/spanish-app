import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';
import 'models.dart';
import 'progress.dart';

// ---------------------------------------------------------- content source

class ContentRepo {
  static const _cacheKey = 'content_cache';

  /// The lessons on GitHub, or null when offline or the file is broken.
  static Future<Content?> fetch() async {
    if (contentUrl.isEmpty) return null;
    try {
      final r = await http
          .get(Uri.parse(contentUrl))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final body = utf8.decode(r.bodyBytes);
      final c = Content.fromJson(jsonDecode(body) as Map<String, dynamic>);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, body);
      return c;
    } catch (_) {
      return null;
    }
  }

  /// The lessons already on the phone, so the app opens at once.
  static Future<Content> local() async {
    final prefs = await SharedPreferences.getInstance();
    final bundled = Content.fromJson(
      jsonDecode(await rootBundle.loadString('assets/content.json'))
          as Map<String, dynamic>,
    );
    final cachedRaw = prefs.getString(_cacheKey);
    if (cachedRaw != null) {
      try {
        final cached = Content.fromJson(
          jsonDecode(cachedRaw) as Map<String, dynamic>,
        );
        if (cached.version >= bundled.version) return cached;
      } catch (_) {}
    }
    return bundled;
  }
}

// ------------------------------------------------ progress on the phone

class PrefsStore implements Store {
  final SharedPreferences prefs;
  PrefsStore(this.prefs);

  @override
  int? getInt(String key) {
    final v = prefs.get(key);
    return v is int ? v : null;
  }

  @override
  Future<void> setInt(String key, int value) async {
    await prefs.setInt(key, value);
  }

  @override
  Iterable<String> get keys => prefs.getKeys();
}

// ------------------------------------------------------- text to speech

class Speaker {
  static final FlutterTts _tts = FlutterTts();
  static bool _ready = false;

  /// Finds a Spanish voice, Spain first. False if the phone has none.
  static Future<bool> prepare() async {
    if (_ready) return true;
    try {
      for (final lang in const ['es-ES', 'es-US', 'es-MX']) {
        if (await _tts.isLanguageAvailable(lang) == true) {
          await _tts.setLanguage(lang);
          _ready = true;
          break;
        }
      }
    } catch (_) {
      // Treated as "no voice".
    }
    return _ready;
  }

  /// 0.5 is normal speed on Android.
  static Future<void> say(
    String text, {
    double rate = 0.45,
    double pitch = 1,
  }) async {
    if (!await prepare()) return;
    try {
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(pitch);
      await _tts.stop();
      await _tts.speak(text.replaceAll('…', ''));
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
