import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
import '../../theme/app_theme.dart';
import '../widgets/comic_dialogs.dart';

class DetailScreen extends StatelessWidget {
  final Comic comic;
  final controller = Get.find<ComicController>();

  DetailScreen({super.key, required this.comic});

  void _showSetTotalVolumesDialog(BuildContext context, Comic liveComic) {
    Get.dialog(_SetTotalVolumesDialog(comic: liveComic, controller: controller));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: "แก้ไขรายละเอียด",
            icon: const Icon(Icons.edit_outlined, color: AppColors.textSecondary),
            onPressed: () {
              final liveComic = controller.comicList.firstWhereOrNull((c) => c.id == comic.id) ?? comic;
              showEditComicDetailsSheet(context, liveComic, controller);
            },
          ),
          IconButton(
            tooltip: "ลบรายการ",
            icon: const Icon(Icons.delete_outline, color: AppColors.accent),
            onPressed: () => confirmDeleteComicDialog(context, comic, controller, onDeleted: () => Get.back()),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: LayoutBuilder(builder: (context, constraints) {
            final chipWidth = constraints.maxWidth > 600
                ? 82.0
                : ((constraints.maxWidth - 64) / 4).clamp(62.0, 96.0);

            return Obx(() {
              final liveComic = controller.comicList.firstWhereOrNull((c) => c.id == comic.id) ?? comic;
              final imgWidth = constraints.maxWidth > 500 ? 172.0 : constraints.maxWidth * 0.36;
              final totalCount = liveComic.volumes.length;
              final ownedCount = liveComic.volumes.where((v) => v.isOwned).length;
              final progress = totalCount == 0 ? 0.0 : ownedCount / totalCount;
              final isComplete = totalCount > 0 && ownedCount == totalCount;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Editorial Hero Header Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: AppColors.border),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1F1216), AppColors.surface],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => controller.updateCoverImage(liveComic),
                            child: Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: AppColors.imageOutline),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(13),
                                    child: Hero(
                                      tag: 'cover_${liveComic.id}',
                                      child: liveComic.coverPath.isEmpty
                                          ? Container(
                                              width: imgWidth,
                                              height: imgWidth * 1.45,
                                              color: AppColors.surfaceElevated,
                                              child: const Icon(Icons.add_a_photo_outlined, color: AppColors.textMuted),
                                            )
                                          : Image.file(
                                              File(liveComic.coverPath),
                                              width: imgWidth,
                                              height: imgWidth * 1.45,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Container(
                                                width: imgWidth,
                                                height: imgWidth * 1.45,
                                                color: AppColors.surfaceElevated,
                                                child: const Icon(Icons.broken_image, color: AppColors.textMuted),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 6,
                                  bottom: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.imageOutline),
                                    ),
                                    child: const Icon(Icons.camera_alt_outlined, size: 13, color: Colors.white70),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  liveComic.title,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  liveComic.note.isEmpty ? "ไม่มีหมายเหตุ" : liveComic.note,
                                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 14),

                                // Unified Volume Stepper & Direct Setter (overflow-safe)
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.canvas,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            Icons.remove_rounded,
                                            size: 18,
                                            color: totalCount > 0 ? AppColors.accent : AppColors.textMuted,
                                          ),
                                          onPressed: totalCount > 0 ? () => controller.removeVolume(liveComic) : null,
                                          tooltip: "ลด 1 เล่ม",
                                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                          padding: EdgeInsets.zero,
                                        ),
                                        InkWell(
                                          onTap: () => _showSetTotalVolumesDialog(context, liveComic),
                                          borderRadius: BorderRadius.circular(8),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: AppColors.surfaceElevated,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: AppColors.border),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "$totalCount",
                                                  style: const TextStyle(
                                                    color: AppColors.textPrimary,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 15,
                                                    fontFeatures: [FontFeature.tabularFigures()],
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                const Text("เล่ม", style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                                                const SizedBox(width: 4),
                                                const Icon(Icons.edit_rounded, size: 12, color: AppColors.textMuted),
                                              ],
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                            color: totalCount < Comic.maxVolumes ? AppColors.success : AppColors.textMuted,
                                          ),
                                          onPressed: totalCount < Comic.maxVolumes
                                              ? () => controller.addVolume(liveComic)
                                              : null,
                                          tooltip: "เพิ่ม 1 เล่ม",
                                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                          padding: EdgeInsets.zero,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Clean Collection Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(isComplete ? AppColors.success : AppColors.accent),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Volumes Header & Owned Count
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          const Text(
                            "VOLUMES CHECKLIST",
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.3,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            "สะสมแล้ว $ownedCount จาก $totalCount เล่ม",
                            style: TextStyle(
                              color: isComplete ? AppColors.success : AppColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Bulk Action Buttons
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: const Icon(Icons.done_all_rounded, size: 16, color: AppColors.success),
                          label: const Text("เลือกทั้งหมด", style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          onPressed: () => controller.setAllVolumesOwned(liveComic, true),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.textPrimary,
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: const Icon(Icons.remove_done_rounded, size: 16, color: AppColors.warning),
                          label: const Text("ยกเลิกทั้งหมด", style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                          onPressed: () => controller.setAllVolumesOwned(liveComic, false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Volumes Wrap Grid
                    Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: liveComic.volumes
                          .map((vol) => SizedBox(
                                width: chipWidth,
                                child: ChoiceChip(
                                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
                                  label: Container(
                                    width: double.infinity,
                                    alignment: Alignment.center,
                                    child: Text(
                                      "${vol.number}",
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontFeatures: [FontFeature.tabularFigures()],
                                      ),
                                    ),
                                  ),
                                  selected: vol.isOwned,
                                  onSelected: (val) {
                                    controller.toggleVolumeOwned(liveComic, vol, val);
                                  },
                                  selectedColor: AppColors.accent,
                                  backgroundColor: AppColors.surface,
                                  side: BorderSide(
                                    color: vol.isOwned ? AppColors.accent : AppColors.border,
                                  ),
                                  showCheckmark: false,
                                  labelStyle: TextStyle(
                                    color: vol.isOwned ? Colors.white : AppColors.textSecondary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              );
            });
          }),
        ),
      ),
    );
  }
}

class _SetTotalVolumesDialog extends StatefulWidget {
  final Comic comic;
  final ComicController controller;

  const _SetTotalVolumesDialog({required this.comic, required this.controller});

  @override
  State<_SetTotalVolumesDialog> createState() => _SetTotalVolumesDialogState();
}

class _SetTotalVolumesDialogState extends State<_SetTotalVolumesDialog> {
  late final int _currentCount;
  late final TextEditingController _textController;
  int _targetCount = 0;
  bool _isConfirmEnabled = false;
  String _warningText = "";
  bool _isWarningError = false;

  @override
  void initState() {
    super.initState();
    _currentCount = widget.comic.volumes.length;
    _targetCount = _currentCount;
    _textController = TextEditingController(text: "$_currentCount");
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    final parsed = int.tryParse(val.trim());
    setState(() {
      if (parsed != null && parsed > Comic.maxVolumes) {
        _targetCount = parsed;
        _isConfirmEnabled = false;
        _isWarningError = true;
        _warningText = "⚠️ รองรับจำนวนเล่มสูงสุดไม่เกิน ${Comic.maxVolumes} เล่ม";
      } else if (parsed != null && parsed > 0 && parsed != _currentCount) {
        _targetCount = parsed;
        _isConfirmEnabled = true;
        if (_targetCount < _currentCount) {
          final diff = _currentCount - _targetCount;
          _isWarningError = true;
          _warningText = "⚠️ จะตัดเล่มที่ ${_targetCount + 1} - $_currentCount (รวม $diff เล่ม) ออกจากคลัง";
        } else {
          final diff = _targetCount - _currentCount;
          _isWarningError = false;
          _warningText = "✨ จะเพิ่มเล่มที่ ${_currentCount + 1} - $_targetCount (เพิ่ม $diff เล่ม) เข้าคลัง";
        }
      } else {
        _targetCount = parsed ?? 0;
        _isConfirmEnabled = false;
        _isWarningError = false;
        _warningText = "";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      title: const Text(
        "กำหนดจำนวนเล่มทั้งหมด",
        style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary, fontSize: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "ระบุจำนวนเล่มทั้งหมดที่ต้องการ (ปัจจุบันมี $_currentCount เล่ม):",
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _textController,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              decoration: const InputDecoration(
                labelText: "จำนวนเล่มทั้งหมด",
                suffixText: "เล่ม",
              ),
              onChanged: _onChanged,
            ),
            if (_warningText.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (_isWarningError ? AppColors.accent : AppColors.success).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (_isWarningError ? AppColors.accent : AppColors.success).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _warningText,
                  style: TextStyle(
                    color: _isWarningError ? AppColors.accent : AppColors.success,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text("ยกเลิก", style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isConfirmEnabled ? AppColors.accent : AppColors.surfaceElevated,
            disabledBackgroundColor: AppColors.surfaceElevated,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: _isConfirmEnabled
              ? () {
                  setState(() => _isConfirmEnabled = false);
                  widget.controller.setTotalVolumes(widget.comic, _targetCount);
                  Get.back();
                }
              : null,
          child: Text(
            "บันทึก",
            style: TextStyle(
              color: _isConfirmEnabled ? Colors.white : AppColors.textMuted,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
