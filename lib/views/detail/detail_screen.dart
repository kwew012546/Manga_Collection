import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
import '../../theme/app_theme.dart';
import '../widgets/comic_dialogs.dart';

class DetailScreen extends StatefulWidget {
  final Comic comic;

  const DetailScreen({super.key, required this.comic});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final controller = Get.find<ComicController>();
  bool _onlyMissing = false;
  int _rangeChunk = 0;

  void _showSetTotalVolumesDialog(BuildContext context, Comic liveComic) {
    Get.dialog(_SetTotalVolumesDialog(comic: liveComic, controller: controller));
  }

  @override
  Widget build(BuildContext context) {
    final p = MangaPrintPalette.of(context);

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: "แก้ไขรายละเอียด",
            icon: Icon(Icons.edit_outlined, color: p.text),
            onPressed: () {
              final liveComic = controller.comicList.firstWhereOrNull((c) => c.id == widget.comic.id) ?? widget.comic;
              showEditComicDetailsSheet(context, liveComic, controller);
            },
          ),
          IconButton(
            tooltip: "ลบรายการ",
            icon: Icon(Icons.delete_outline, color: p.accent),
            onPressed: () => confirmDeleteComicDialog(context, widget.comic, controller, onDeleted: () => Get.back()),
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
              final liveComic = controller.comicList.firstWhereOrNull((c) => c.id == widget.comic.id) ?? widget.comic;
              final imgWidth = constraints.maxWidth > 500 ? 168.0 : constraints.maxWidth * 0.35;
              final totalCount = liveComic.volumes.length;
              final ownedCount = liveComic.volumes.where((v) => v.isOwned).length;
              final missingCount = totalCount - ownedCount;
              final progress = totalCount == 0 ? 0.0 : ownedCount / totalCount;
              final isComplete = totalCount > 0 && ownedCount == totalCount;

              // Build 50-volume chunks for long series (e.g. 1–50, 51–100, 101–142)
              final chunks = <(int, int)>[];
              for (int start = 0; start < totalCount; start += 50) {
                final end = (start + 50).clamp(0, totalCount);
                chunks.add((start, end));
              }
              final safeChunk = chunks.isEmpty ? 0 : _rangeChunk.clamp(0, chunks.length - 1);

              final List<Volume> visibleVolumes;
              if (_onlyMissing) {
                visibleVolumes = liveComic.volumes.where((v) => !v.isOwned).toList();
              } else if (chunks.length > 1) {
                final (s, e) = chunks[safeChunk];
                visibleVolumes = liveComic.volumes.sublist(s, e);
              } else {
                visibleVolumes = liveComic.volumes;
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Manga Print Hero Header Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: p.cardDecoration(radius: 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => controller.updateCoverImage(liveComic),
                            child: Stack(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: p.border, width: 1.5),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10.5),
                                    child: Hero(
                                      tag: 'cover_${liveComic.id}',
                                      child: liveComic.coverPath.isEmpty
                                          ? Container(
                                              width: imgWidth,
                                              height: imgWidth * 1.45,
                                              color: p.surface2,
                                              child: Icon(Icons.add_a_photo_outlined, color: p.muted),
                                            )
                                          : Image.file(
                                              File(liveComic.coverPath),
                                              width: imgWidth,
                                              height: imgWidth * 1.45,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Container(
                                                width: imgWidth,
                                                height: imgWidth * 1.45,
                                                color: p.surface2,
                                                child: Icon(Icons.broken_image, color: p.muted),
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
                                      color: Colors.black.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.camera_alt_outlined, size: 13, color: Colors.white),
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
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    color: p.text,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  liveComic.note.isEmpty ? "ไม่มีหมายเหตุ" : liveComic.note,
                                  style: TextStyle(color: p.muted, fontSize: 13, height: 1.4),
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
                                      color: p.bg,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: p.border, width: 1.5),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: Icon(
                                            Icons.remove_rounded,
                                            size: 18,
                                            color: totalCount > 0 ? p.accent : p.muted,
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
                                              color: p.surface,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(color: p.border, width: 1.2),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  "$totalCount",
                                                  style: TextStyle(
                                                    color: p.text,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 15,
                                                    fontFeatures: const [FontFeature.tabularFigures()],
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Text("เล่ม", style: TextStyle(color: p.muted, fontSize: 12, fontWeight: FontWeight.w600)),
                                                const SizedBox(width: 4),
                                                Icon(Icons.edit_rounded, size: 12, color: p.muted),
                                              ],
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: Icon(
                                            Icons.add_rounded,
                                            size: 18,
                                            color: totalCount < Comic.maxVolumes ? p.success : p.muted,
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

                    const SizedBox(height: 14),

                    // Progress Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: p.surface2,
                        valueColor: AlwaysStoppedAnimation<Color>(isComplete ? p.success : p.accent),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Volumes Header & Owned Count
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            "VOLUMES CHECKLIST",
                            style: TextStyle(
                              color: p.muted,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            "สะสมแล้ว $ownedCount จาก $totalCount เล่ม",
                            style: TextStyle(
                              color: isComplete ? p.success : p.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Toggle: All Volumes vs Missing Only
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _onlyMissing = false),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: p.cardDecoration(
                                radius: 12,
                                color: !_onlyMissing ? p.accent : p.surface,
                                withShadow: !_onlyMissing,
                              ),
                              child: Text(
                                "ทุกเล่ม ($totalCount)",
                                style: TextStyle(
                                  color: !_onlyMissing ? Colors.white : p.text,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _onlyMissing = true),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              alignment: Alignment.center,
                              decoration: p.cardDecoration(
                                radius: 12,
                                color: _onlyMissing ? p.accent : p.surface,
                                withShadow: _onlyMissing,
                              ),
                              child: Text(
                                "เฉพาะที่ขาด ($missingCount)",
                                style: TextStyle(
                                  color: _onlyMissing ? Colors.white : p.text,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Range Chunk Tabs (for 51+ volume series)
                    if (!_onlyMissing && chunks.length > 1) ...[
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: List.generate(chunks.length, (idx) {
                            final (s, e) = chunks[idx];
                            final active = safeChunk == idx;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text("${s + 1}–$e"),
                                selected: active,
                                onSelected: (_) => setState(() => _rangeChunk = idx),
                                selectedColor: p.text,
                                backgroundColor: p.surface,
                                side: BorderSide(color: p.border, width: 1.5),
                                showCheckmark: false,
                                labelStyle: TextStyle(
                                  color: active ? p.bg : p.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],

                    const SizedBox(height: 12),

                    // Bulk Action Buttons
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: p.text,
                            backgroundColor: p.surface,
                            side: BorderSide(color: p.border, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: Icon(Icons.done_all_rounded, size: 16, color: p.success),
                          label: const Text("เลือกทั้งหมด", style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          onPressed: () => controller.setAllVolumesOwned(liveComic, true),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: p.text,
                            backgroundColor: p.surface,
                            side: BorderSide(color: p.border, width: 1.5),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          icon: Icon(Icons.remove_done_rounded, size: 16, color: p.warning),
                          label: const Text("ยกเลิกทั้งหมด", style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                          onPressed: () => controller.setAllVolumesOwned(liveComic, false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Volumes Wrap Grid or All Complete Notice
                    if (_onlyMissing && visibleVolumes.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                        decoration: p.cardDecoration(radius: 14),
                        child: Column(
                          children: [
                            Icon(Icons.check_circle_outline_rounded, size: 36, color: p.success),
                            const SizedBox(height: 8),
                            Text(
                              "สะสมครบทุกเล่มแล้ว!",
                              style: TextStyle(color: p.success, fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                          ],
                        ),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 10,
                        children: visibleVolumes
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
                                    selectedColor: p.accent,
                                    backgroundColor: p.surface,
                                    side: BorderSide(color: p.border, width: 1.5),
                                    showCheckmark: false,
                                    labelStyle: TextStyle(
                                      color: vol.isOwned ? Colors.white : p.text,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    final p = MangaPrintPalette.of(context);
    return AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border, width: 1.5),
      ),
      title: Text(
        "กำหนดจำนวนเล่มทั้งหมด",
        style: TextStyle(fontWeight: FontWeight.w900, color: p.text, fontSize: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "ระบุจำนวนเล่มทั้งหมดที่ต้องการ (ปัจจุบันมี $_currentCount เล่ม):",
              style: TextStyle(color: p.muted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _textController,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: p.text,
                fontFeatures: const [FontFeature.tabularFigures()],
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
                  color: (_isWarningError ? p.accent : p.success).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (_isWarningError ? p.accent : p.success).withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _warningText,
                  style: TextStyle(
                    color: _isWarningError ? p.accent : p.success,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: Text("ยกเลิก", style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isConfirmEnabled ? p.accent : p.surface2,
            disabledBackgroundColor: p.surface2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: p.border, width: 1.5),
            ),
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
              color: _isConfirmEnabled ? Colors.white : p.muted,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
