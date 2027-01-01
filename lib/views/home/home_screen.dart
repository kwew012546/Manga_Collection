import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
import '../../services/update_service.dart';
import '../../theme/app_theme.dart';
import '../detail/detail_screen.dart';
import '../widgets/add_comic_sheet.dart';
import '../widgets/comic_dialogs.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final controller = Get.find<ComicController>();
  bool _wishlistCopied = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.checkAppUpdate(auto: true);
      });
    }
  }

  Future<void> _copyWishlist() async {
    final text = controller.buildMissingWishlistText();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _wishlistCopied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _wishlistCopied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = MangaPrintPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "MANGA PRINT",
              style: TextStyle(
                color: p.muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
            Row(
              children: [
                Text(
                  "KOMA",
                  style: TextStyle(
                    color: p.text,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: p.border, width: 1),
                  ),
                  child: const Text(
                    "コマ",
                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Obx(() => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: controller.toggleTheme,
                  borderRadius: BorderRadius.circular(12),
                  child: Tooltip(
                    message: controller.isDarkMode.value ? "สลับเป็นโหมดสว่าง (Paper)" : "สลับเป็นโหมดมืด (Dark Ink)",
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: p.cardDecoration(radius: 12),
                      child: Icon(
                        controller.isDarkMode.value ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                        size: 20,
                        color: p.text,
                      ),
                    ),
                  ),
                ),
              )),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: InkWell(
              onTap: () => showBackupRestoreDialog(context, controller),
              borderRadius: BorderRadius.circular(12),
              child: Tooltip(
                message: "สำรอง / กู้คืนข้อมูล",
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: p.cardDecoration(radius: 12),
                  child: Icon(Icons.backup_outlined, size: 20, color: p.text),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showAddComicSheet(context),
        backgroundColor: p.accent,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border, width: 1.5),
        ),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 0. Quiet Update Available Banner (only shown when a newer GitHub Release exists)
                Obx(() {
                  final update = controller.availableUpdate.value;
                  if (update == null ||
                      update.status != UpdateStatus.updateAvailable ||
                      controller.updateBannerDismissed.value) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: p.cardDecoration(
                        radius: 14,
                        color: p.success.withValues(alpha: p.isDark ? 0.18 : 0.12),
                        borderColor: p.success,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.system_update_rounded, color: p.success, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "มีเวอร์ชันใหม่ v${update.latestVersion} พร้อมให้อัปเดต",
                              style: TextStyle(
                                color: p.text,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => openExternalUrl(update.downloadUrl),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: p.success,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                "อัปเดตเลย",
                                style: TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => controller.updateBannerDismissed.value = true,
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(Icons.close_rounded, size: 16, color: p.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                // 1. Statistics Dashboard Card
                Obx(() => _buildStatisticsCard(p)),
                const SizedBox(height: 18),

                // 2. WANTED Missing Volumes Card (only when there are missing volumes)
                Obx(() {
                  final incomplete = controller.incompleteComics;
                  if (incomplete.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: _buildWantedCard(p, incomplete),
                  );
                }),

                // 3. Recently Read Header
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "RECENTLY READ",
                        style: TextStyle(
                          color: p.muted,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.3,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    Obx(() => Text(
                          "${controller.recentlyOpened.length} เรื่องล่าสุด",
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        )),
                  ],
                ),
                const SizedBox(height: 10),

                // 4. Recently Read List or Empty State
                Obx(() {
                  if (controller.recentlyOpened.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                      decoration: p.cardDecoration(radius: 16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.surface2,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: p.border, width: 1.2),
                            ),
                            child: Icon(Icons.auto_stories_outlined, size: 30, color: p.muted),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "ยังไม่มีประวัติการอ่าน",
                            style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "แตะมังงะในคลังเพื่อเริ่มติดตามการสะสม",
                            style: TextStyle(color: p.muted, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.recentlyOpened.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final comic = controller.recentlyOpened[index];
                      final total = comic.volumes.length;
                      final owned = comic.volumes.where((v) => v.isOwned).length;
                      final missingCount = total - owned;
                      final progress = total == 0 ? 0.0 : owned / total;
                      final isComplete = total > 0 && owned == total;

                      return GestureDetector(
                        onTap: () {
                          controller.addToRecent(comic);
                          Get.to(() => DetailScreen(comic: comic));
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: p.cardDecoration(radius: 16),
                          child: Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: p.border, width: 1.5),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8.5),
                                  child: Hero(
                                    tag: 'cover_${comic.id}',
                                    child: comic.coverPath.isEmpty
                                        ? Container(
                                            width: 56,
                                            height: 80,
                                            color: p.surface2,
                                            child: Icon(Icons.menu_book_rounded, color: p.muted),
                                          )
                                        : Image.file(
                                            File(comic.coverPath),
                                            width: 56,
                                            height: 80,
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) => Container(
                                              width: 56,
                                              height: 80,
                                              color: p.surface2,
                                              child: Icon(Icons.broken_image, color: p.muted, size: 22),
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      comic.title,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w800,
                                        color: p.text,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            "สะสมแล้ว $owned จาก $total เล่ม",
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: isComplete ? p.success : p.accent,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: (isComplete ? p.success : p.accent).withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: (isComplete ? p.success : p.accent).withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Text(
                                            isComplete ? "ครบแล้ว" : "ขาด $missingCount",
                                            style: TextStyle(
                                              color: isComplete ? p.success : p.accent,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              fontFeatures: const [FontFeature.tabularFigures()],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 5,
                                        backgroundColor: p.surface2,
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          isComplete ? p.success : p.accent,
                                        ),
                                      ),
                                    ),
                                    if (comic.note.isNotEmpty) ...[
                                      const SizedBox(height: 5),
                                      Text(
                                        comic.note,
                                        style: TextStyle(color: p.muted, fontSize: 12),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(Icons.chevron_right_rounded, size: 20, color: p.muted),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatisticsCard(MangaPrintPalette p) {
    final totalComics = controller.totalComics;
    final totalOwned = controller.totalOwnedVolumes;
    final totalVols = controller.totalVolumes;
    final pct = controller.completionPercentage;
    final isAllDone = totalVols > 0 && totalOwned == totalVols;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: p.cardDecoration(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "COLLECTION STATS",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.muted,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isAllDone ? p.success : p.accent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.border, width: 1.2),
                ),
                child: Text(
                  "${pct.toStringAsFixed(1)}%",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: p.surface2,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.border.withValues(alpha: p.isDark ? 0.8 : 0.2)),
            ),
            child: Row(
              children: [
                Expanded(child: _buildStatItem(p, "มังงะทั้งหมด", "$totalComics", "เรื่อง")),
                Container(width: 1.2, height: 32, color: p.border.withValues(alpha: 0.25)),
                Expanded(child: _buildStatItem(p, "สะสมแล้ว", "$totalOwned / $totalVols", "เล่ม")),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: totalVols == 0 ? 0.0 : (totalOwned / totalVols),
              backgroundColor: p.surface2,
              valueColor: AlwaysStoppedAnimation<Color>(isAllDone ? p.success : p.accent),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWantedCard(MangaPrintPalette p, List<Comic> incomplete) {
    final topList = incomplete.take(4).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: p.cardDecoration(
        radius: 16,
        color: p.wantedBg,
        borderColor: p.wantedBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "⚡ WANTED • ลิสต์ต้องซื้อ (${incomplete.length} เรื่อง)",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.wantedText,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _copyWishlist,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _wishlistCopied ? p.success : p.accent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.border, width: 1.2),
                  ),
                  child: Text(
                    _wishlistCopied ? "คัดลอกแล้ว ✓" : "คัดลอกลิสต์",
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...topList.map((comic) {
            final missing = comic.volumes.where((v) => !v.isOwned).map((v) => v.number).toList();
            final preview = missing.length > 5
                ? "${missing.take(5).join(', ')} (+${missing.length - 5})"
                : missing.join(', ');
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                onTap: () {
                  controller.addToRecent(comic);
                  Get.to(() => DetailScreen(comic: comic));
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border.withValues(alpha: p.isDark ? 0.9 : 0.28)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          comic.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "เล่ม $preview",
                        style: TextStyle(
                          color: p.accent,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatItem(MangaPrintPalette p, String label, String value, String unit) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: p.muted, fontSize: 11.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: p.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 4),
              Text(unit, style: TextStyle(fontSize: 12, color: p.muted, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
