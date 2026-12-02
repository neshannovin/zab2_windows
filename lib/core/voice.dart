import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'platform.dart';
import 'store.dart';

/// Offline text-to-speech (device engine) + speech recognition wrapper.
/// Works on Android (Google TTS / recogniser) and Windows (WinRT voices / recogniser).
class Voice {
  static final FlutterTts tts = FlutterTts();
  static final SpeechToText stt = SpeechToText();
  static bool _sttReady = false;
  static final ValueNotifier<bool> listening = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> speaking = ValueNotifier<bool>(false);
  static String lastError = '';
  static List<String> _locales = const [];

  /// On Windows the native "await speak completion" path is fragile,
  /// so completion is tracked here instead.
  static Completer<void>? _done;
  static int _startAt = 0;

  /// Word-progress callback used by the read-along (karaoke) reader.
  static void Function(int start, int end)? onProgress;

  static void _finish() {
    speaking.value = false;
    final d = _done;
    _done = null;
    if (d != null && !d.isCompleted) d.complete();
  }

  static Future<void> init() async {
    try {
      await tts.awaitSpeakCompletion(!Plat.isWindows);
      await tts.setLanguage(Store.accent);
      await tts.setSpeechRate(Store.rate);
      await tts.setPitch(1.0);
      tts.setStartHandler(() => speaking.value = true);
      tts.setCompletionHandler(_finish);
      tts.setCancelHandler(() {
        // a late "cancel" from the previous utterance must not end the new one
        if (Plat.isWindows && DateTime.now().millisecondsSinceEpoch - _startAt < 350) return;
        _finish();
      });
      tts.setErrorHandler((dynamic _) => _finish());
      tts.setProgressHandler((String text, int start, int end, String word) {
        final f = onProgress;
        if (f != null) f(start, end);
      });
    } catch (_) {}
  }

  static Future<void> say(String text, {double? rate}) async {
    try {
      await tts.stop();
      await tts.setLanguage(Store.accent);
      await tts.setSpeechRate(rate ?? Store.rate);
      if (Plat.isWindows) {
        _finish();
        await Future.delayed(const Duration(milliseconds: 60));
        final d = Completer<void>();
        _done = d;
        _startAt = DateTime.now().millisecondsSinceEpoch;
        await tts.speak(text);
        // safety net in case the engine never reports completion
        final words = text.split(RegExp(r'\s+')).length;
        final r = (rate ?? Store.rate).clamp(0.1, 1.5);
        final ms = (words * 420 / (r * 2)).round() + 2500;
        await d.future.timeout(Duration(milliseconds: ms), onTimeout: () {
          speaking.value = false;
        });
      } else {
        await tts.speak(text);
      }
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await tts.stop();
    } catch (_) {}
    _finish();
  }

  static Future<bool> ensureStt() async {
    if (_sttReady) return true;
    try {
      _sttReady = await stt.initialize(
        onError: (e) {
          lastError = e.errorMsg;
          listening.value = false;
        },
        onStatus: (s) {
          listening.value = s == 'listening';
        },
      );
      if (_sttReady) {
        try {
          _locales = (await stt.locales()).map((l) => l.localeId).toList();
        } catch (_) {}
      }
    } catch (e) {
      lastError = e.toString();
      _sttReady = false;
    }
    return _sttReady;
  }

  /// Picks the best installed English locale (format differs per platform: en_US / en-US).
  static String _localeId() {
    final want = Store.accent == 'en-GB' ? 'en_gb' : 'en_us';
    String norm(String s) => s.replaceAll('-', '_').toLowerCase();
    for (final l in _locales) {
      if (norm(l) == want) return l;
    }
    for (final l in _locales) {
      if (norm(l).startsWith('en')) return l;
    }
    if (Plat.isWindows) return Store.accent;
    return Store.accent == 'en-GB' ? 'en_GB' : 'en_US';
  }

  /// Listen to English speech. [onResult] receives partial and final text.
  static Future<bool> listen(void Function(String words, bool isFinal) onResult,
      {Duration listenFor = const Duration(seconds: 20), Duration pauseFor = const Duration(seconds: 3)}) async {
    final ok = await ensureStt();
    if (!ok) return false;
    await stop();
    try {
      await stt.listen(
        onResult: (SpeechRecognitionResult r) => onResult(r.recognizedWords, r.finalResult),
        listenFor: listenFor,
        pauseFor: pauseFor,
        localeId: _localeId(),
      );
      listening.value = true;
      return true;
    } catch (e) {
      lastError = e.toString();
      return false;
    }
  }

  static Future<void> stopListening() async {
    try {
      await stt.stop();
    } catch (_) {}
    listening.value = false;
  }
}
