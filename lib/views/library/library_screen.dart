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
    final p = MangaPrintPalette.of(context);
    final ownedCount = comic.volumes.where((v) => v.isOwned).length;

    Get.bottomSheet(
      Material(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: p.muted.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: p.border, width: 1.5),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8.5),
                      child: comic.coverPath.isEmpty
                          ? Container(
                              width: 48,
                              height: 68,
                              color: p.surface2,
                              child: Icon(Icons.menu_book_rounded, color: p.muted),
                            )
                          : Image.file(
                              File(comic.coverPath),
                              width: 48,
                              height: 68,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: 48,
                                height: 68,
                                color: p.surface2,
                                child: Icon(Icons.broken_image, color: p.muted, size: 20),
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
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.text),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "สะสมแล้ว $ownedCount จาก ${comic.volumes.length} เล่ม",
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (comic.note.isNotEmpty) ...[
                          const SizedBox(height: 2),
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
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: p.border.withValues(alpha: 0.2), height: 1),
              const SizedBox(height: 8),
              ListTile(
                leading: Icon(Icons.edit_outlined, color: p.text),
                title: Text("แก้ไขรายละเอียด", style: TextStyle(color: p.text, fontWeight: FontWeight.w700)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () {
                  Get.back();
                  showEditComicDetailsSheet(context, comic, controller);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: p.accent),
                title: Text("ลบเรื่องนี้ออกจากคลัง", style: TextStyle(color: p.accent, fontWeight: FontWeight.w800)),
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
    final p = MangaPrintPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "MY COLLECTION",
          style: TextStyle(color: p.text, fontWeight: FontWeight.w900, letterSpacing: 0.8, fontSize: 19),
        ),
        actions: [
          Obx(() => Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: p.cardDecoration(radius: 10, withShadow: false),
                    child: Text(
                      "${controller.comicList.length} เรื่อง",
                      style: TextStyle(
                        color: p.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              )),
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
      body: Column(
        children: [
          // Search Field
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Obx(() => TextField(
                  controller: _searchController,
                  onChanged: (value) => controller.searchQuery.value = value,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: "ค้นหาชื่อเรื่อง...",
                    prefixIcon: Icon(Icons.search_rounded, color: p.muted),
                    suffixIcon: controller.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close_rounded, size: 18, color: p.muted),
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
                    _buildFilterChip(p, "ทั้งหมด", 0),
                    const SizedBox(width: 8),
                    _buildFilterChip(p, "สะสมไม่ครบ", 1),
                    const SizedBox(width: 8),
                    _buildFilterChip(p, "สะสมครบแล้ว", 2),
                  ],
                ),
              )),

          const SizedBox(height: 6),

          // Library Grid
          Expanded(
            child: Obx(() => controller.filteredComics.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 28),
                        decoration: p.cardDecoration(radius: 18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.library_books_outlined, size: 40, color: p.muted),
                            const SizedBox(height: 12),
                            Text(
                              controller.comicList.isEmpty
                                  ? "ยังไม่มีหนังสือในคลัง"
                                  : controller.searchQuery.value.trim().isNotEmpty
                                      ? "ไม่พบรายการที่ค้นหา"
                                      : "ไม่พบรายการในหมวดหมู่นี้",
                              style: TextStyle(color: p.text, fontWeight: FontWeight.w700, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 185,
                          childAspectRatio: 0.60,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: controller.filteredComics.length,
                        itemBuilder: (context, index) {
                          final comic = controller.filteredComics[index];
                          final total = comic.volumes.length;
                          final owned = comic.volumes.where((v) => v.isOwned).length;
                          final missing = total - owned;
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
                                    decoration: p.cardDecoration(radius: 12),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10.5),
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          Hero(
                                            tag: 'cover_${comic.id}',
                                            child: comic.coverPath.isEmpty
                                                ? Container(
                                                    color: p.surface2,
                                                    child: Icon(Icons.menu_book_rounded, color: p.muted, size: 34),
                                                  )
                                                : Image.file(
                                                    File(comic.coverPath),
                                                    fit: BoxFit.cover,
                                                    width: double.infinity,
                                                    height: double.infinity,
                                                    errorBuilder: (context, error, stackTrace) => Container(
                                                      color: p.surface2,
                                                      child: Icon(Icons.broken_image, color: p.muted, size: 32),
                                                    ),
                                                  ),
                                          ),
                                          Positioned(
                                            top: 7,
                                            right: 7,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: isComplete ? p.success : Colors.black.withValues(alpha: 0.78),
                                                borderRadius: BorderRadius.circular(7),
                                                border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                                              ),
                                              child: Text(
                                                isComplete ? "ครบ!" : "ขาด $missing",
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: [FontFeature.tabularFigures()],
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            left: 0,
                                            right: 0,
                                            bottom: 0,
                                            child: LinearProgressIndicator(
                                              value: progress,
                                              minHeight: 4,
                                              backgroundColor: Colors.black.withValues(alpha: 0.35),
                                              valueColor: AlwaysStoppedAnimation<Color>(
                                                isComplete ? p.success : p.accent,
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
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: p.text,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(2, 2, 2, 0),
                                  child: Text(
                                    "$owned / $total เล่ม",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: p.muted,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _buildFilterChip(MangaPrintPalette p, String label, int index) {
    final isSelected = controller.filterIndex.value == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) controller.filterIndex.value = index;
      },
      selectedColor: p.accent,
      backgroundColor: p.surface,
      side: BorderSide(color: p.border, width: 1.5),
      showCheckmark: false,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : p.text,
        fontWeight: FontWeight.w800,
        fontSize: 12.5,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
