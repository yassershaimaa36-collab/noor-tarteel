import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/quran_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/progress_chart.dart';

class ParentDashboardScreen extends StatefulWidget {
  const ParentDashboardScreen({super.key});

  @override
  State<ParentDashboardScreen> createState() => _ParentDashboardScreenState();
}

class _ParentDashboardScreenState extends State<ParentDashboardScreen> {
  bool _unlocked = false;
  late int _a;
  late int _b;
  final TextEditingController _gateController = TextEditingController();
  String? _gateError;

  @override
  void initState() {
    super.initState();
    _generateQuestion();
  }

  void _generateQuestion() {
    final rng = Random();
    _a = 5 + rng.nextInt(7);
    _b = 4 + rng.nextInt(6);
    _gateController.clear();
    _gateError = null;
  }

  @override
  void dispose() {
    _gateController.dispose();
    super.dispose();
  }

  void _checkGate() {
    final val = int.tryParse(_gateController.text.trim());
    if (val == _a + _b) {
      setState(() {
        _unlocked = true;
        _gateError = null;
      });
    } else {
      setState(() {
        _gateError = 'إجابة غير صحيحة، حاول مرة أخرى.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_unlocked) {
      return SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.family_restroom_rounded,
                        size: 38,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'بوابة الوالدين',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'لحماية الإعدادات من العبث، أجب عن السؤال البسيط:',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.inkMuted),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '$_a + $_b = ؟',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _gateController,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        hintText: 'اكتب الناتج هنا',
                        errorText: _gateError,
                        filled: true,
                        fillColor: AppColors.surfaceSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _checkGate(),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _checkGate,
                        child: const Text('دخول لوحة الوالدين'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final controller = context.watch<AppController>();
    final progress = controller.progress;
    final settings = controller.settings;
    final cacheMb = (controller.cacheBytes / (1024 * 1024)).toStringAsFixed(1);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'لوحة تحكم الوالدين',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                IconButton(
                  tooltip: 'قفل اللوحة',
                  onPressed: () {
                    setState(() {
                      _unlocked = false;
                      _generateQuestion();
                    });
                  },
                  icon: const Icon(Icons.lock_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Summary KPIs
            Row(
              children: [
                Expanded(
                  child: _KpiBox(
                    label: 'سور مكتملة',
                    value: '${progress.completedSurahsCount}',
                    color: AppColors.correct,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiBox(
                    label: 'جلسات التسميع',
                    value: '${progress.totalRecitations}',
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiBox(
                    label: 'إجمالي الأخطاء',
                    value: '${progress.totalMistakes}',
                    color: AppColors.mistake,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Daily practice chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الالتزام اليومي (آخر 7 أيام)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'الخط الذهبي يمثل الهدف اليومي (${settings.dailyGoalMinutes} جلسات).',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    WeeklyPracticeChart(
                      dailyMinutes: progress.dailyMinutes,
                      goalMinutes: settings.dailyGoalMinutes,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tajweed mistakes analysis
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'أكثر أحكام التجويد التي تحتاج لمراجعة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (progress.tajweedMistakes.isEmpty)
                      const Text(
                        'لا توجد أخطاء تجويد مسجلة بعد. سيظهر هنا تحليل تلقائي مع استمرار التسميع.',
                        style: TextStyle(color: AppColors.inkMuted),
                      )
                    else
                      ...progress.tajweedMistakes.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                entry.key,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.mistakeBg,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${entry.value} ملاحظات',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.mistake,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Surah-by-surah progress & error counts
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تقدم السور وعدد الأخطاء',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (progress.surahProgress.isEmpty)
                      const Text(
                        'لم يبدأ الطفل التسميع في أي سورة بعد.',
                        style: TextStyle(color: AppColors.inkMuted),
                      )
                    else
                      ...progress.surahProgress.values.map((sp) {
                        final surah =
                            controller.repository.surahByNumber(sp.surahNumber);
                        if (surah == null) return const SizedBox.shrink();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'سورة ${surah.shortName}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            'أتقن ${sp.masteredAyahs.length}/${surah.numberOfAyahs} آيات • محاولات: ${sp.attempts}',
                          ),
                          trailing: Text(
                            '${sp.mistakeCount} أخطاء',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: sp.mistakeCount == 0
                                  ? AppColors.correct
                                  : AppColors.mistake,
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Settings Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'إعدادات الطفل والتطبيق',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Reciter dropdown
                    const Text(
                      'القارئ المعتمد:',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: settings.reciterId,
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surfaceSoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: ReciterInfo.available
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.id,
                              child: Text(r.name),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          controller.updateSettings(
                            settings.copyWith(reciterId: val),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('التصحيح الصوتي الفوري للخطأ'),
                      subtitle: const Text(
                        'نطق الكلمة الصحيحة وتنبيه التجويد عند الخطأ',
                      ),
                      value: settings.voiceCorrectionEnabled,
                      onChanged: (v) => controller.updateSettings(
                        settings.copyWith(voiceCorrectionEnabled: v),
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('التجويد الملون في المصحف'),
                      subtitle: const Text('إبراز المدود والغنة والقلقلة والتفخيم'),
                      value: settings.tajweedColorsEnabled,
                      onChanged: (v) => controller.updateSettings(
                        settings.copyWith(tajweedColorsEnabled: v),
                      ),
                    ),
                    const Divider(height: 22),

                    // Child name edit
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.child_care_rounded),
                      title: const Text('اسم الطفل'),
                      subtitle: Text(progress.childName),
                      trailing: const Icon(Icons.edit_outlined),
                      onTap: () => _showRenameDialog(context, controller),
                    ),

                    // Offline storage management
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.storage_rounded),
                      title: const Text('المساحة المستخدمة دون إنترنت'),
                      subtitle: Text('$cacheMb ميجابايت من الملفات الصوتية'),
                      trailing: TextButton(
                        onPressed: () async {
                          await controller.clearAudioCache();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم مسح الملفات الصوتية المؤقتة.'),
                            ),
                          );
                        },
                        child: const Text('تفريغ'),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Reset progress
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.mistake,
                          side: const BorderSide(color: AppColors.mistake),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('تأكيد إعادة التعيين'),
                              content: const Text(
                                'هل تريد مسح جميع النجوم وسجل الحفظ والأخطاء؟',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('إلغاء'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text(
                                    'نعم، إعادة التعيين',
                                    style: TextStyle(color: AppColors.mistake),
                                  ),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await controller.resetAllProgress();
                          }
                        },
                        icon: const Icon(Icons.restart_alt_rounded),
                        label: const Text('إعادة تعيين تقدم الطفل'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    AppController controller,
  ) async {
    final ctrl = TextEditingController(text: controller.progress.childName);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل اسم الطفل'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(hintText: 'مثال: عمر، مريم...'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () async {
              await controller.updateChildName(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }
}

class _KpiBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _KpiBox({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
