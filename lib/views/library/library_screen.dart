import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
import '../../theme/app_theme.dart';
import '../detail/detail_screen.dart';
import '../widgets/add_comic_sheet.dart';
import '../widgets/comic_dialogs.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final controller = Get.find<ComicController>();
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: controller.searchQuery.value);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showQuickActionSheet(BuildContext context, Comic comic) {
    final ownedCount = comic.volumes.where((v) => v.isOwned).length;

    Get.bottomSheet(
      Material(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 18),

              // Header with thumbnail and info
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.imageOutline),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: comic.coverPath.isEmpty
                          ? Container(
                              width: 48,
                              height: 68,
                              color: AppColors.surfaceElevated,
                              child: const Icon(Icons.menu_book_rounded, color: AppColors.textMuted),
                            )
                          : Image.file(
                              File(comic.coverPath),
                              width: 48,
                              height: 68,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: 48,
                                height: 68,
                                color: AppColors.surfaceElevated,
                                child: const Icon(Icons.broken_image, color: AppColors.textMuted, size: 20),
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
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "สะสมแล้ว $ownedCount จาก ${comic.volumes.length} เล่ม",
                          style: const TextStyle(
                            color: AppColors.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (comic.note.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            comic.note,
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: AppColors.border, height: 1),
              const SizedBox(height: 8),

              // Action Tiles
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: AppColors.textPrimary),
                title: const Text(
                  "แก้ไขรายละเอียด",
                  style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () {
                  Get.back();
                  showEditComicDetailsSheet(context, comic, controller);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.accent),
                title: const Text(
                  "ลบเรื่องนี้ออกจากคลัง",
                  style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () {
                  Get.back();
                  confirmDeleteComicDialog(context, comic, controller);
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
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                "MY COLLECTION",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  fontSize: 18,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Obx(() => Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      "${controller.comicList.length} เรื่อง",
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              )),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showAddComicSheet(context),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, size: 26),
      ),
      body: Column(
        children: [
          // Search Field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: Obx(() => TextField(
                  controller: _searchController,
                  onChanged: (value) => controller.searchQuery.value = value,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: "ค้นหาชื่อเรื่อง...",
                    prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted),
                    suffixIcon: controller.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
                            onPressed: () {
                              _searchController.clear();
                              controller.searchQuery.value = "";
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                )),
          ),

          // Filter Chips Row
          Obx(() => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                child: Row(
                  children: [
                    _buildFilterChip("ทั้งหมด", 0),
                    const SizedBox(width: 8),
                    _buildFilterChip("สะสมไม่ครบ", 1),
                    const SizedBox(width: 8),
                    _buildFilterChip("สะสมครบแล้ว", 2),
                  ],
                ),
              )),

          const SizedBox(height: 4),

          // Library Grid
          Expanded(
            child: Obx(() => controller.filteredComics.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(Icons.library_books_outlined, size: 36, color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            controller.comicList.isEmpty
                                ? "ยังไม่มีหนังสือในคลัง"
                                : controller.searchQuery.value.trim().isNotEmpty
                                    ? "ไม่พบรายการที่ค้นหา"
                                    : "ไม่พบรายการในหมวดหมู่นี้",
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 185,
                          childAspectRatio: 0.62,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: controller.filteredComics.length,
                        itemBuilder: (context, index) {
                          final comic = controller.filteredComics[index];
                          final total = comic.volumes.length;
                          final owned = comic.volumes.where((v) => v.isOwned).length;
                          final progress = total == 0 ? 0.0 : owned / total;
                          final isComplete = total > 0 && owned == total;

                          return GestureDetector(
                            onTap: () {
                              controller.addToRecent(comic);
                              Get.to(() => DetailScreen(comic: comic));
                            },
                            onLongPress: () => _showQuickActionSheet(context, comic),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: AppColors.imageOutline),
                                      color: AppColors.surface,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(13),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Hero(
                                            tag: 'cover_${comic.id}',
                                            child: comic.coverPath.isEmpty
                                                ? Container(
                                                    color: AppColors.surfaceElevated,
                                                    child: const Icon(Icons.menu_book_rounded, color: AppColors.textMuted, size: 36),
                                                  )
                                                : Image.file(
                                                    File(comic.coverPath),
                                                    fit: BoxFit.cover,
                                                    width: double.infinity,
                                                    height: double.infinity,
                                                    errorBuilder: (context, error, stackTrace) => Container(
                                                      color: AppColors.surfaceElevated,
                                                      child: const Icon(Icons.broken_image, color: AppColors.textMuted, size: 34),
                                                    ),
                                                  ),
                                          ),

                                          // Subtle bottom scrim for crisp progress bar readability
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 0,
                                            height: 36,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.7)],
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Top-right status pill badge
                                          Positioned(
                                            top: 8,
                                            right: 8,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: isComplete
                                                    ? AppColors.success.withValues(alpha: 0.9)
                                                    : Colors.black.withValues(alpha: 0.72),
                                                borderRadius: BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: Colors.white.withValues(alpha: isComplete ? 0.2 : 0.14),
                                                ),
                                              ),
                                              child: Text(
                                                isComplete ? "ครบ" : "$owned/$total",
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: [FontFeature.tabularFigures()],
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Bottom thin progress bar
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 0,
                                            child: LinearProgressIndicator(
                                              value: progress,
                                              minHeight: 3,
                                              backgroundColor: Colors.white.withValues(alpha: 0.16),
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                isComplete ? AppColors.success : AppColors.accent,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(2, 8, 2, 0),
                                  child: Text(
                                    comic.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
                                  child: Text(
                                    "$owned / $total เล่ม",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textMuted,
                                      fontFeatures: [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  )),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    final isSelected = controller.filterIndex.value == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) controller.filterIndex.value = index;
      },
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.surface,
      side: BorderSide(color: isSelected ? AppColors.accent : AppColors.border),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
