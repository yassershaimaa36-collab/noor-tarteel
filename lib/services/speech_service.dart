import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Abstraction for Quran recitation speech recognition.
/// Default implementation uses on-device/OS Arabic speech_to_text (`ar-SA`),
/// and can be swapped with a fine-tuned Whisper / Tarteel AI backend later.
abstract class RecitationAsrEngine {
  bool get isListening;
  bool get isAvailable;

  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  });

  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    String localeId = 'ar_SA',
  });

  Future<void> stopListening();
}

class DeviceArabicSpeechService implements RecitationAsrEngine {
  final SpeechToText _speech = SpeechToText();
  bool _available = false;
  String? _preferredLocaleId;

  @override
  bool get isListening => _speech.isListening;

  @override
  bool get isAvailable => _available;

  String? get activeLocaleId => _preferredLocaleId;

  @override
  Future<bool> initialize({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    try {
      final micStatus = await Permission.microphone.request();
      if (!micStatus.isGranted) {
        onError?.call('يرجى السماح بصلاحية الميكروفون للتسميع الصوتي.');
        return false;
      }

      _available = await _speech.initialize(
        onStatus: (status) => onStatus?.call(status),
        onError: (SpeechRecognitionError e) => onError?.call(e.errorMsg),
        debugLogging: kDebugMode,
      );

      if (_available) {
        final locales = await _speech.locales();
        final arMatches = locales.where(
          (l) => l.localeId.toLowerCase().startsWith('ar'),
        );
        if (arMatches.isNotEmpty) {
          // Prefer Arabic Saudi / Egypt / MSA if present
          final preferred = arMatches.firstWhere(
            (l) =>
                l.localeId.toLowerCase().contains('sa') ||
                l.localeId.toLowerCase().contains('eg'),
            orElse: () => arMatches.first,
          );
          _preferredLocaleId = preferred.localeId;
        }
      }
      return _available;
    } catch (e) {
      debugPrint('Speech init error: $e');
      onError?.call('تعذر تشغيل التعرف على الصوت على هذا الجهاز.');
      return false;
    }
  }

  @override
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    String localeId = 'ar_SA',
  }) async {
    if (!_available) {
      final ok = await initialize();
      if (!ok) return;
    }
    await _speech.listen(
      onResult: (SpeechRecognitionResult res) {
        onResult(res.recognizedWords, res.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: _preferredLocaleId ?? localeId,
        partialResults: true,
        cancelOnError: false,
        listenMode: ListenMode.dictation,
        listenFor: const Duration(seconds: 35),
        pauseFor: const Duration(seconds: 4),
      ),
    );
  }

  @override
  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }
}
