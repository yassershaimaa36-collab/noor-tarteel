import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Speaks Arabic words clearly for instant mistake correction,
/// word meanings, and cheerful mascot encouragement.
class TtsService {
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await _tts.setLanguage('ar-SA');
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.05);
      await _tts.setVolume(1.0);
      _initialized = true;
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  Future<void> speakArabic(String text, {double rate = 0.42}) async {
    try {
      await init();
      await _tts.stop();
      await _tts.setSpeechRate(rate);
      await _tts.speak(text);
    } catch (e) {
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> speakCorrection(String word, String? tajweedTip) async {
    final msg = tajweedTip != null && tajweedTip.isNotEmpty
        ? 'الكلمة الصحيحة هي: $word. $tajweedTip'
        : 'الكلمة الصحيحة هي: $word';
    await speakArabic(msg, rate: 0.40);
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void dispose() {
    _tts.stop();
  }
}
