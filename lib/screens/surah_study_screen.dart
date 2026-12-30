import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/quran_models.dart';
import '../models/recitation_models.dart';
import '../services/app_controller.dart';
import '../services/recitation_aligner.dart';
import '../services/speech_service.dart';
import '../services/tajweed_analyzer.dart';
import '../theme/app_theme.dart';
import '../widgets/celebration_dialog.dart';
import '../widgets/mascot_widget.dart';
import '../widgets/tajweed_word_widget.dart';
import '../widgets/word_meaning_sheet.dart';

class SurahStudyScreen extends StatefulWidget {
  final SurahModel surah;
  final int initialAyahIndex;

  const SurahStudyScreen({
    super.key,
    required this.surah,
    this.initialAyahIndex = 0,
  });

  @override
  State<SurahStudyScreen> createState() => _SurahStudyScreenState();
}

class _SurahStudyScreenState extends State<SurahStudyScreen> {
  final DeviceArabicSpeechService _speech = DeviceArabicSpeechService();
  final ScrollController _ayahStripController = ScrollController();

  late int _ayahIndex;
  HideVerseMode _hideMode = HideVerseMode.fullVisible;
  final Set<int> _peekedWordIndices = {};

  bool _isListening = false;
  String _liveTranscript = '';
  RecitationCheckResult? _lastResult;
  String _mascotMessage =
      'اضغط على أي كلمة لمعرفة معناها وتفسير الآية، أو ابدأ التسميع بصوتك!';
  MascotMood _mascotMood = MascotMood.happy;

  AyahModel get _ayah => widget.surah.ayahs[_ayahIndex];

  @override
  void initState() {
    super.initState();
    _ayahIndex = widget.initialAyahIndex.clamp(0, widget.surah.ayahs.length - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctrl = context.read<AppController>();
      ctrl.recordLastOpened(widget.surah.number, _ayahIndex);
      ctrl.repository.ensureTafseerLoaded().catchError((_) {});
      _scrollAyahStripTo(_ayahIndex);
    });
  }

  @override
  void dispose() {
    _speech.stopListening();
    _ayahStripController.dispose();
    context.read<AppController>().audio.stop();
    super.dispose();
  }

  void _scrollAyahStripTo(int index) {
    if (!_ayahStripController.hasClients) return;
    final target = (index * 52.0 - 120).clamp(
      0.0,
      _ayahStripController.position.maxScrollExtent,
    );
    _ayahStripController.animateTo(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  void _changeAyah(int newIndex) {
    final clamped = newIndex.clamp(0, widget.surah.ayahs.length - 1);
    if (clamped == _ayahIndex) return;
    _speech.stopListening();
    context.read<AppController>().audio.stop();
    setState(() {
      _ayahIndex = clamped;
      _isListening = false;
      _liveTranscript = '';
      _lastResult = null;
      _peekedWordIndices.clear();
      _mascotMessage = 'رائع! هيا نستمع لهذه الآية ثم نسمّعها معاً.';
      _mascotMood = MascotMood.happy;
    });
    _scrollAyahStripTo(clamped);
    context.read<AppController>().recordLastOpened(
          widget.surah.number,
          _ayahIndex,
        );
  }

  Future<void> _showJumpToAyahDialog() async {
    double selected = (_ayahIndex + 1).toDouble();
    final total = widget.surah.ayahs.length;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('انتقال سريع — سورة ${widget.surah.shortName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'الآية ${selected.round()} من $total',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
              Slider(
                min: 1,
                max: total.toDouble(),
                divisions: total > 1 ? total - 1 : 1,
                value: selected,
                activeColor: AppColors.primary,
                onChanged: (v) => setDialogState(() => selected = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _changeAyah(selected.round() - 1);
              },
              child: const Text('انتقال'),
            ),
          ],
        ),
      ),
    );
  }

  bool _isWordHidden(int idx) {
    if (_peekedWordIndices.contains(idx)) return false;
    if (_hideMode == HideVerseMode.fullVisible) return false;
    if (_hideMode == HideVerseMode.allHidden) return true;
    return idx.isOdd;
  }

  Future<void> _playCurrentAyah() async {
    final controller = context.read<AppController>();
    if (controller.audio.isPlaying) {
      await controller.audio.stop();
      return;
    }
    await _speech.stopListening();
    if (mounted) setState(() => _isListening = false);

    setState(() {
      _mascotMood = MascotMood.happy;
      _mascotMessage =
          'استمع جيداً لصوت ${controller.currentReciter.name} وردّد معه!';
    });

    await controller.audio.playAyah(
      reciter: controller.currentReciter,
      surahNumber: widget.surah.number,
      ayahNumber: _ayah.number,
      speed: controller.settings.playbackSpeed,
      repeatCount: controller.settings.repeatCount,
      onError: (err) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err)),
        );
      },
    );
  }

  Future<void> _toggleMicrophoneRecitation() async {
    final controller = context.read<AppController>();
    if (_isListening) {
      await _speech.stopListening();
      setState(() => _isListening = false);
      if (_liveTranscript.trim().isNotEmpty) {
        await _evaluateTranscript(_liveTranscript);
      }
      return;
    }

    await controller.audio.stop();
    await controller.tts.stop();

    final ok = await _speech.initialize(
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          if (_isListening) {
            setState(() => _isListening = false);
            if (_liveTranscript.trim().isNotEmpty) {
              _evaluateTranscript(_liveTranscript);
            }
          }
        }
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _mascotMood = MascotMood.encouraging;
          _mascotMessage =
              'لم أستطع سماعك بوضوح ($error). تأكد من إذن الميكروفون أو جرّب وضع المحاكاة للتجربة.';
        });
      },
    );

    if (!ok || !mounted) return;

    setState(() {
      _isListening = true;
      _liveTranscript = '';
      _lastResult = null;
      _mascotMood = MascotMood.listening;
      _mascotMessage = 'اقرأ الآية بصوت واضح وهادئ، أنا أستمع إليك! 🎙️';
    });

    await _speech.startListening(
      onResult: (text, isFinal) {
        if (!mounted) return;
        setState(() => _liveTranscript = text);
        if (isFinal && text.trim().isNotEmpty) {
          setState(() => _isListening = false);
          _evaluateTranscript(text);
        }
      },
    );
  }

  Future<void> _evaluateTranscript(String transcript) async {
    final controller = context.read<AppController>();
    final result = RecitationAligner.evaluate(
      ayah: _ayah,
      spokenTranscript: transcript,
    );

    setState(() {
      _lastResult = result;
      _mascotMessage = result.mascotFeedback;
      _mascotMood = result.isGreat
          ? MascotMood.celebrating
          : MascotMood.encouraging;
    });

    final newBadges = await controller.recordRecitation(
      surah: widget.surah,
      ayah: _ayah,
      result: result,
    );

    if (!mounted) return;

    if (result.mistakes.isNotEmpty &&
        controller.settings.voiceCorrectionEnabled) {
      final firstMistake = result.mistakes.first;
      final tip = TajweedAnalyzer.tipForWord(
        firstMistake.displayWord,
        firstMistake.tajweedRule,
      );
      await controller.tts.speakCorrection(firstMistake.displayWord, tip);
    } else if (result.isMastered) {
      if (controller.settings.voiceCorrectionEnabled) {
        await controller.tts.speakArabic('أحسنت يا بطل! قراءة ممتازة');
      }
      if (!mounted) return;
      await showCelebrationDialog(
        context: context,
        title: 'أحسنت يا بطل! 🌟',
        message:
            'تلاوة الآية رقم ${_ayah.number} من سورة ${widget.surah.shortName} كانت متقنة!',
        starsEarned: 10,
        newBadges: newBadges,
      );
    }
  }

  void _showDemoSimulationMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'تجربة سريعة لمصحح التلاوة الذكي',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'لاختبار ألوان التصحيح (أخضر/أحمر) وتنبيه التجويد بدون الحاجة للتحدث الآن:',
                style: TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                tileColor: AppColors.correctBg,
                leading:
                    const Icon(Icons.check_circle, color: AppColors.correct),
                title: const Text('محاكاة تلاوة متقنة 100%'),
                onTap: () {
                  Navigator.pop(ctx);
                  _evaluateTranscript(_ayah.simpleText);
                },
              ),
              const SizedBox(height: 10),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                tileColor: AppColors.mistakeBg,
                leading:
                    const Icon(Icons.error_outline, color: AppColors.mistake),
                title: const Text('محاكاة نسيان كلمة (تصحيح أحمر + تجويد)'),
                onTap: () {
                  Navigator.pop(ctx);
                  final words = List<String>.from(_ayah.simpleWords);
                  if (words.length >= 2) {
                    words.removeAt(words.length - 1);
                  } else {
                    words.clear();
                  }
                  _evaluateTranscript(words.join(' '));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final settings = controller.settings;
    final audio = controller.audio;
    final isPlayingThis = audio.isPlaying &&
        audio.currentSurah == widget.surah.number &&
        audio.currentAyah == _ayah.number;
    final masteredAyahs =
        controller.progress.surahProgress[widget.surah.number]?.masteredAyahs ??
            {};
    final isCurrentMastered = masteredAyahs.contains(_ayah.number);
    final isDownloaded = controller.isSurahDownloaded(widget.surah.number);
    final dlProgress = controller.downloadProgressFor(widget.surah.number);

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${widget.surah.shortName}'),
        actions: [
          if (widget.surah.ayahs.length > 10)
            IconButton(
              tooltip: 'انتقال سريع إلى آية',
              onPressed: _showJumpToAyahDialog,
              icon: const Icon(Icons.format_list_numbered_rounded),
            ),
          if (dlProgress != null)
            IconButton(
              tooltip: 'إلغاء التحميل',
              onPressed: controller.cancelDownload,
              icon: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  value: dlProgress,
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
              ),
            )
          else
            IconButton(
              tooltip: isDownloaded ? 'محمّلة بدون إنترنت' : 'تحميل الصوت',
              onPressed: isDownloaded
                  ? null
                  : () async {
                      final ok = await controller.downloadSurah(widget.surah);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'تم تحميل صوت السورة للعمل بدون إنترنت ✅'
                                : 'تعذر التحميل حالياً.',
                          ),
                        ),
                      );
                    },
              icon: Icon(
                isDownloaded
                    ? Icons.offline_pin_rounded
                    : Icons.cloud_download_outlined,
                color: isDownloaded ? AppColors.correct : AppColors.primary,
              ),
            ),
          IconButton(
            tooltip: 'تلوين التجويد',
            onPressed: () {
              controller.updateSettings(
                settings.copyWith(
                  tajweedColorsEnabled: !settings.tajweedColorsEnabled,
                ),
              );
            },
            icon: Icon(
              Icons.palette_outlined,
              color: settings.tajweedColorsEnabled
                  ? AppColors.tajweedMadd
                  : AppColors.inkMuted,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
          child: Column(
            children: [
              // Ayah number pill progress selector (auto-scrolls smoothly)
              SizedBox(
                height: 44,
                child: ListView.separated(
                  controller: _ayahStripController,
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.surah.ayahs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, idx) {
                    final num = widget.surah.ayahs[idx].number;
                    final selected = idx == _ayahIndex;
                    final mastered = masteredAyahs.contains(num);
                    return GestureDetector(
                      onTap: () => _changeAyah(idx),
                      child: Container(
                        width: 44,
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primary
                              : (mastered
                                  ? AppColors.correctBg
                                  : AppColors.surface),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : (mastered
                                    ? AppColors.correct
                                    : AppColors.border),
                          ),
                        ),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$num',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : (mastered
                                          ? AppColors.correct
                                          : AppColors.ink),
                                ),
                              ),
                              if (mastered && !selected)
                                const Icon(
                                  Icons.star_rounded,
                                  size: 11,
                                  color: AppColors.accentGold,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              MascotBanner(
                message: _mascotMessage,
                mood: _mascotMood,
              ),
              const SizedBox(height: 14),

              // Hide-verse mode switcher
              Row(
                children: HideVerseMode.values.map((mode) {
                  final active = _hideMode == mode;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() {
                          _hideMode = mode;
                          _peekedWordIndices.clear();
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.secondaryLight
                                : AppColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: active
                                  ? AppColors.secondary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            mode.arabicLabel,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? AppColors.secondary
                                  : AppColors.inkMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Main Quran Ayah Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isCurrentMastered
                        ? AppColors.correct.withValues(alpha: 0.6)
                        : AppColors.border,
                    width: 1.4,
                  ),
                ),
                child: Column(
                  children: [
                    if (_ayahIndex == 0 && widget.surah.showBismillah) ...[
                      const Text(
                        'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 22,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const Divider(height: 22, color: AppColors.surfaceSoft),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'الآية ${_ayah.number}/${widget.surah.numberOfAyahs} • ج${_ayah.juz} • ص${_ayah.page}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const Text(
                          'اضغط على الكلمة للتفسير 💡',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 12,
                      children: List.generate(_ayah.words.length, (i) {
                        final uthWord = _ayah.words[i];
                        final simpWord = _ayah.simpleWords[i];
                        final rule = TajweedAnalyzer.detectPrimaryRule(uthWord);
                        final status = _lastResult != null &&
                                i < _lastResult!.wordResults.length
                            ? _lastResult!.wordResults[i].status
                            : WordCheckStatus.pending;
                        final hasMeaning =
                            controller.repository.hasMeaning(uthWord, simpWord);
                        final hidden = _isWordHidden(i);

                        return TajweedWordChip(
                          uthmaniWord: uthWord,
                          checkStatus: status,
                          tajweedRule: rule,
                          showTajweedColors: settings.tajweedColorsEnabled,
                          isHidden: hidden,
                          hasMeaning: hasMeaning,
                          onTap: () async {
                            if (hidden) {
                              setState(() => _peekedWordIndices.add(i));
                              return;
                            }
                            await controller.repository.ensureTafseerLoaded();
                            if (!context.mounted) return;
                            final meaning = controller.repository
                                .findWordMeaning(uthWord, simpWord);
                            final ayahTafseer = controller.repository
                                .tafseerForAyah(_ayah.globalNumber);
                            showWordMeaningSheet(
                              context: context,
                              displayWord: uthWord,
                              meaning: meaning,
                              ayahTafseer: ayahTafseer,
                              tajweedRule: rule,
                              onListen: () => controller.tts.speakArabic(
                                simpWord,
                                rate: 0.38,
                              ),
                            );
                          },
                        );
                      }),
                    ),

                    if (_liveTranscript.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          'ما سمعناه: $_liveTranscript',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ),
                    ],

                    if (settings.tajweedColorsEnabled) ...[
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        alignment: WrapAlignment.center,
                        children: [
                          TajweedRuleType.madd,
                          TajweedRuleType.ghunnah,
                          TajweedRuleType.qalqalah,
                          TajweedRuleType.tafkheem,
                        ].map((r) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: r.color.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: r.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  r.arabicLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: r.color,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),

              if (_lastResult != null && _lastResult!.mistakes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.mistakeBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.mistake.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.auto_fix_high_rounded,
                              color: AppColors.mistake, size: 20),
                          SizedBox(width: 6),
                          Text(
                            'كلمات نصححها معاً:',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.mistake,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ..._lastResult!.mistakes.take(6).map((m) {
                        final tip = TajweedAnalyzer.tipForWord(
                          m.displayWord,
                          m.tajweedRule,
                        );
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.displayWord,
                                      style: const TextStyle(
                                        fontFamily: 'Amiri',
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.mistake,
                                      ),
                                    ),
                                    Text(
                                      tip,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: AppColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.filledTonal(
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white,
                                ),
                                onPressed: () => controller.tts.speakCorrection(
                                  m.expectedSimpleWord,
                                  tip,
                                ),
                                icon: const Icon(
                                  Icons.volume_up_rounded,
                                  color: AppColors.mistake,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 60,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isListening
                              ? AppColors.mistake
                              : AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: _toggleMicrophoneRecitation,
                        icon: Icon(
                          _isListening
                              ? Icons.stop_circle_rounded
                              : Icons.mic_rounded,
                          size: 26,
                        ),
                        label: Text(
                          _isListening ? 'إيقاف والتصحيح' : 'سمّع الآية بصوتك',
                          style: const TextStyle(fontSize: 16.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    height: 60,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: _showDemoSimulationMenu,
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.science_outlined, size: 20),
                          Text('تجربة', style: TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: _ayahIndex > 0
                                ? () => _changeAyah(_ayahIndex - 1)
                                : null,
                            icon: const Icon(Icons.skip_next_rounded, size: 30),
                          ),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isPlayingThis
                                    ? AppColors.secondary
                                    : AppColors.primaryLight,
                                foregroundColor: isPlayingThis
                                    ? Colors.white
                                    : AppColors.primaryDark,
                                elevation: 0,
                              ),
                              onPressed: _playCurrentAyah,
                              icon: Icon(
                                isPlayingThis
                                    ? Icons.stop_rounded
                                    : Icons.play_arrow_rounded,
                                size: 26,
                              ),
                              label: Text(
                                isPlayingThis
                                    ? 'تشغيل (${audio.currentRepeatIteration}/${audio.targetRepeats})'
                                    : 'استمع للآية بصوت القارئ',
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _ayahIndex < widget.surah.ayahs.length - 1
                                ? () => _changeAyah(_ayahIndex + 1)
                                : null,
                            icon: const Icon(Icons.skip_previous_rounded,
                                size: 30),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Text(
                            'السرعة:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ...[
                            (0.75, 'بطيء 0.75x'),
                            (1.0, 'عادي 1.0x'),
                            (1.25, 'سريع 1.25x'),
                          ].map((pair) {
                            final active =
                                (settings.playbackSpeed - pair.$1).abs() < 0.01;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    controller.updateSettings(
                                      settings.copyWith(playbackSpeed: pair.$1),
                                    );
                                    audio.setSpeed(pair.$1);
                                  },
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 7),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? AppColors.primary
                                          : AppColors.surfaceSoft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      pair.$2,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: active
                                            ? Colors.white
                                            : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Text(
                            'التكرار:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ...[1, 2, 3, 5, 10].map((count) {
                            final active = settings.repeatCount == count;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => controller.updateSettings(
                                    settings.copyWith(repeatCount: count),
                                  ),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 7),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? AppColors.accentGoldLight
                                          : AppColors.surfaceSoft,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: active
                                            ? AppColors.accentGold
                                            : Colors.transparent,
                                      ),
                                    ),
                                    child: Text(
                                      '×$count',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: active
                                            ? const Color(0xFF9C660C)
                                            : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
