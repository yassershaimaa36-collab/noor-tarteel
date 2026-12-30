import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/quran_models.dart';
import '../services/app_controller.dart';
import '../theme/app_theme.dart';
import 'surah_study_screen.dart';

class SurahListScreen extends StatefulWidget {
  const SurahListScreen({super.key});

  @override
  State<SurahListScreen> createState() => _SurahListScreenState();
}

class _SurahListScreenState extends State<SurahListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  String _filterLevel = 'الكل';
  int _tabIndex = 0; // 0 = السور (114), 1 = الأجزاء (30)

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 م.ب';
    final mb = bytes / (1024 * 1024);
    if (mb < 0.1) return '${(bytes / 1024).round()} ك.ب';
    return '${mb.toStringAsFixed(1)} م.ب';
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<AppController>();
    final repo = controller.repository;
    final levels = ['الكل', 'أساسي', 'مبتدئ', 'متوسط', 'متقدم', 'المحمّلة'];

    final isSearching = _query.trim().isNotEmpty;
    final ayahHits =
        isSearching && _query.trim().length >= 2 ? repo.searchAyahs(_query, limit: 25) : <AyahRef>[];

    var filteredSurahs =
        isSearching ? repo.searchSurahs(_query) : controller.surahs;
    if (_filterLevel == 'المحمّلة') {
      filteredSurahs = filteredSurahs
          .where((s) => controller.isSurahDownloaded(s.number))
          .toList();
    } else if (_filterLevel != 'الكل') {
      filteredSurahs =
          filteredSurahs.where((s) => s.level == _filterLevel).toList();
    }

    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'المصحف الكامل (114 سورة)',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 22),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _formatBytes(controller.cacheBytes),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'كل النصوص والتفسير تعمل بدون إنترنت، وحمّل صوت أي سورة أو جزء عند الحاجة.',
                  style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
                ),
                const SizedBox(height: 10),

                // Search Bar (Surahs + full-Quran Ayah search)
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم السورة، رقمها، أو بكلمة داخل آية...',
                    hintStyle: const TextStyle(fontSize: 13.5, color: AppColors.inkMuted),
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 20),
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Switcher between Surahs (114) and Juz (30)
                if (!isSearching) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _ModeTabButton(
                          label: 'السور (114)',
                          icon: Icons.menu_book_rounded,
                          selected: _tabIndex == 0,
                          onTap: () => setState(() => _tabIndex = 0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ModeTabButton(
                          label: 'الأجزاء (30)',
                          icon: Icons.layers_rounded,
                          selected: _tabIndex == 1,
                          onTap: () => setState(() => _tabIndex = 1),
                        ),
                      ),
                    ],
                  ),
                  if (_tabIndex == 0) ...[
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: levels.map((lvl) {
                          final selected = _filterLevel == lvl;
                          return Padding(
                            padding: const EdgeInsets.only(left: 7),
                            child: ChoiceChip(
                              label: Text(lvl),
                              selected: selected,
                              selectedColor: AppColors.primary,
                              backgroundColor: AppColors.surface,
                              labelStyle: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: selected ? Colors.white : AppColors.ink,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: selected ? AppColors.primary : AppColors.border,
                                ),
                              ),
                              onSelected: (_) => setState(() => _filterLevel = lvl),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),

          Expanded(
            child: isSearching
                ? _buildSearchResults(context, filteredSurahs, ayahHits, controller)
                : (_tabIndex == 0
                    ? _buildSurahList(context, filteredSurahs, controller)
                    : _buildJuzList(context, controller)),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults(
    BuildContext context,
    List<SurahModel> surahHits,
    List<AyahRef> ayahHits,
    AppController controller,
  ) {
    if (surahHits.isEmpty && ayahHits.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد نتائج مطابقة للبحث.',
          style: TextStyle(fontSize: 16, color: AppColors.inkMuted),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
      children: [
        if (surahHits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'السور المطابقة (${surahHits.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          ...surahHits.map(
            (s) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildSurahCard(context, s, controller),
            ),
          ),
        ],
        if (ayahHits.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'الآيات المطابقة (${ayahHits.length})',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
          ...ayahHits.map(
            (ref) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SurahStudyScreen(
                        surah: ref.surah,
                        initialAyahIndex: ref.ayahIndex,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'سورة ${ref.surah.shortName} • الآية ${ref.ayah.number}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              'الجزء ${ref.ayah.juz}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ref.ayah.text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 22,
                            height: 1.5,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSurahList(
    BuildContext context,
    List<SurahModel> list,
    AppController controller,
  ) {
    if (list.isEmpty) {
      return const Center(
        child: Text(
          'لا توجد سور في هذا التصنيف حالياً.',
          style: TextStyle(fontSize: 15, color: AppColors.inkMuted),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _buildSurahCard(context, list[index], controller),
    );
  }

  Widget _buildSurahCard(
    BuildContext context,
    SurahModel surah,
    AppController controller,
  ) {
    final sp = controller.progress.surahProgress[surah.number];
    final mastered = sp?.masteredAyahs.length ?? 0;
    final completed = sp?.completed ?? false;
    final downloaded = controller.isSurahDownloaded(surah.number);
    final dlProgress = controller.downloadProgressFor(surah.number);
    final cachedBytes = controller.cachedBytesForSurah(surah.number);
    final ratio = surah.numberOfAyahs == 0
        ? 0.0
        : (mastered / surah.numberOfAyahs).clamp(0.0, 1.0);
    final juzLabel = surah.juzNumbers.length == 1
        ? 'ج${surah.juzNumbers.first}'
        : 'ج${surah.juzNumbers.first}-${surah.juzNumbers.last}';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SurahStudyScreen(surah: surah),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color:
                      completed ? AppColors.correctBg : AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${surah.number}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    Text(surah.emoji, style: const TextStyle(fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'سورة ${surah.shortName}',
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            juzLabel,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ),
                        if (completed) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.verified_rounded,
                            size: 17,
                            color: AppColors.correct,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${surah.revelationType} • ${surah.numberOfAyahs} آية • ${surah.level}${cachedBytes > 0 ? ' • ${_formatBytes(cachedBytes)}' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5.5,
                        backgroundColor: AppColors.surfaceSoft,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          completed ? AppColors.correct : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              if (dlProgress != null)
                GestureDetector(
                  onTap: controller.cancelDownload,
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: dlProgress,
                          strokeWidth: 3,
                          color: AppColors.primary,
                        ),
                        Text(
                          '${(dlProgress * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (downloaded)
                IconButton(
                  tooltip: 'إدارة/حذف صوت السورة المحمّل',
                  onPressed: () => _confirmDeleteSurahCache(context, surah, controller),
                  icon: const Icon(
                    Icons.offline_pin_rounded,
                    color: AppColors.correct,
                    size: 27,
                  ),
                )
              else
                IconButton(
                  tooltip: 'تحميل صوت السورة للاستخدام بدون إنترنت',
                  onPressed: () async {
                    final ok = await controller.downloadSurah(surah);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'تم تحميل صوت سورة ${surah.shortName} ✅'
                              : 'توقف التحميل أو تعذر الاتصال.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.cloud_download_outlined,
                    color: AppColors.primary,
                    size: 27,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJuzList(BuildContext context, AppController controller) {
    final repo = controller.repository;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      itemCount: 30,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final juz = index + 1;
        final ayahs = repo.ayahsInJuz(juz);
        final surahs = repo.surahsInJuz(juz);
        final downloaded = controller.isJuzDownloaded(juz);
        final dlProgress = controller.juzDownloadProgressFor(juz);
        final bytes = controller.cachedBytesForJuz(juz);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: downloaded
                            ? AppColors.correctBg
                            : AppColors.accentGoldLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          '$juz',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: downloaded
                                ? AppColors.correct
                                : const Color(0xFF9C660C),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            JuzInfo.titleFor(juz),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            '${ayahs.length} آية • ${surahs.length} سورة${bytes > 0 ? ' • ${_formatBytes(bytes)}' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (dlProgress != null)
                      TextButton.icon(
                        onPressed: controller.cancelDownload,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: Text('${(dlProgress * 100).round()}%'),
                      )
                    else if (downloaded)
                      IconButton(
                        tooltip: 'حذف صوت الجزء المحمّل',
                        onPressed: () => _confirmDeleteJuzCache(
                          context,
                          juz,
                          controller,
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.mistake,
                        ),
                      )
                    else
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primaryDark,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        onPressed: () async {
                          final ok = await controller.downloadJuz(juz);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'تم تحميل صوت ${JuzInfo.titleFor(juz)} للاستماع بدون إنترنت ✅'
                                    : 'تم إلغاء التحميل أو تعذر الاتصال.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.cloud_download_outlined, size: 18),
                        label: const Text('تحميل', style: TextStyle(fontSize: 12.5)),
                      ),
                  ],
                ),
                if (dlProgress != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: dlProgress,
                      minHeight: 7,
                      backgroundColor: AppColors.surfaceSoft,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: surahs.map((s) {
                    final startIdx = repo.firstAyahIndexInJuz(s, juz);
                    return ActionChip(
                      label: Text(
                        s.shortName,
                        style: const TextStyle(
                          fontFamily: 'Amiri',
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      backgroundColor: AppColors.surfaceSoft,
                      side: BorderSide.none,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SurahStudyScreen(
                            surah: s,
                            initialAyahIndex: startIdx,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteSurahCache(
    BuildContext context,
    SurahModel surah,
    AppController controller,
  ) async {
    final bytes = controller.cachedBytesForSurah(surah.number);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('سورة ${surah.shortName} محمّلة ✅'),
        content: Text(
          'المساحة المحفوظة: ${_formatBytes(bytes)}. هل تريد حذف ملفاتها الصوتية لتوفير المساحة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إبقاء الملفات'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'حذف الكاش',
              style: TextStyle(color: AppColors.mistake),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.deleteSurahCache(surah.number);
    }
  }

  Future<void> _confirmDeleteJuzCache(
    BuildContext context,
    int juz,
    AppController controller,
  ) async {
    final bytes = controller.cachedBytesForJuz(juz);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف صوت ${JuzInfo.titleFor(juz)}؟'),
        content: Text(
          'سيتم تحرير ${_formatBytes(bytes)} من مساحة الجهاز. يمكنك إعادة التحميل في أي وقت.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'حذف',
              style: TextStyle(color: AppColors.mistake),
            ),
          ),
        ],
      ),
    );
    if (ok == true) {
      await controller.deleteJuzCache(juz);
    }
  }
}

class _ModeTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _ModeTabButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : AppColors.inkMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
