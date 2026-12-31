import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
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
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            onPressed: () => confirmDeleteComicDialog(context, comic, controller, onDeleted: () => Get.back()),
          )
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: LayoutBuilder(builder: (context, constraints) {
            double chipWidth = constraints.maxWidth > 600 ? 80 : ((constraints.maxWidth - 60) / 3.5).clamp(64.0, 100.0);

            return Obx(() {
              // Find the live instance of this comic to react to list refreshes
              final liveComic = controller.comicList.firstWhereOrNull((c) => c.id == comic.id) ?? comic;
              double imgWidth = constraints.maxWidth > 500 ? 180 : constraints.maxWidth * 0.38;
              final ownedCount = liveComic.volumes.where((v) => v.isOwned).length;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    GestureDetector(
                      onTap: () => controller.updateCoverImage(liveComic),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Hero(
                          tag: 'cover_${liveComic.id}',
                          child: liveComic.coverPath.isEmpty
                              ? Container(
                                  width: imgWidth,
                                  height: imgWidth * 1.5,
                                  color: const Color(0xFF1A1A1A),
                                  child: const Icon(Icons.add_a_photo, color: Colors.grey),
                                )
                              : Image.file(
                                  File(liveComic.coverPath),
                                  width: imgWidth,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    width: imgWidth,
                                    height: imgWidth * 1.5,
                                    color: const Color(0xFF1A1A1A),
                                    child: Icon(Icons.broken_image, color: Colors.grey[700]),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                liveComic.title,
                                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20, color: Colors.grey),
                              onPressed: () => showEditComicDetailsSheet(context, liveComic, controller),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          liveComic.note.isEmpty ? "ไม่มีหมายเหตุ" : liveComic.note,
                          style: const TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                        const SizedBox(height: 14),

                        // Unified Volume Stepper & Direct Setter (overflow-safe on narrow screens)
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF141414),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.grey[850]!),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.remove,
                                    size: 18,
                                    color: liveComic.volumes.isNotEmpty ? Colors.redAccent : Colors.grey[700],
                                  ),
                                  onPressed: liveComic.volumes.isNotEmpty ? () => controller.removeVolume(liveComic) : null,
                                  tooltip: "ลด 1 เล่ม",
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                ),
                                InkWell(
                                  onTap: () => _showSetTotalVolumesDialog(context, liveComic),
                                  borderRadius: BorderRadius.circular(6),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF222222),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: Colors.grey[800]!),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          "${liveComic.volumes.length}",
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text("เล่ม", style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                                        const SizedBox(width: 4),
                                        Icon(Icons.edit, size: 12, color: Colors.grey[500]),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.add,
                                    size: 18,
                                    color: liveComic.volumes.length < Comic.maxVolumes ? Colors.greenAccent : Colors.grey[700],
                                  ),
                                  onPressed: liveComic.volumes.length < Comic.maxVolumes
                                      ? () => controller.addVolume(liveComic)
                                      : null,
                                  tooltip: "เพิ่ม 1 เล่ม",
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 28),

                  // Volumes Header & Owned Count (overflow-safe Wrap)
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
                          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                        ),
                        Text(
                          "สะสมแล้ว $ownedCount จาก ${liveComic.volumes.length} เล่ม",
                          style: TextStyle(color: Colors.grey[400], fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Bulk Action Buttons for Ownership (overflow-safe Wrap)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.grey[800]!),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        icon: const Icon(Icons.select_all, size: 16, color: Colors.greenAccent),
                        label: const Text("เลือกทั้งหมด", style: TextStyle(fontSize: 12)),
                        onPressed: () => controller.setAllVolumesOwned(liveComic, true),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.grey[800]!),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        icon: const Icon(Icons.deselect_outlined, size: 16, color: Colors.orangeAccent),
                        label: const Text("ยกเลิกทั้งหมด", style: TextStyle(fontSize: 12)),
                        onPressed: () => controller.setAllVolumesOwned(liveComic, false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Volumes Wrap Grid
                  Wrap(
                    spacing: 8,
                    runSpacing: 12,
                    children: liveComic.volumes
                        .map((vol) => SizedBox(
                              width: chipWidth,
                              child: ChoiceChip(
                                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
                                label: Container(
                                  width: double.infinity,
                                  alignment: Alignment.center,
                                  child: Text("${vol.number}", style: const TextStyle(fontSize: 14)),
                                ),
                                selected: vol.isOwned,
                                onSelected: (val) {
                                  controller.toggleVolumeOwned(liveComic, vol, val);
                                },
                                selectedColor: Colors.red,
                                backgroundColor: const Color(0xFF1A1A1A),
                                showCheckmark: false,
                                labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ))
                        .toList(),
                  ),
                ]),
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
      backgroundColor: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        "กำหนดจำนวนเล่มทั้งหมด",
        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "ระบุจำนวนเล่มทั้งหมดที่ต้องการ (ปัจจุบันมี $_currentCount เล่ม):",
              style: TextStyle(color: Colors.grey[400], fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _textController,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              decoration: InputDecoration(
                labelText: "จำนวนเล่มทั้งหมด",
                suffixText: "เล่ม",
                filled: true,
                fillColor: const Color(0xFF141414),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.red, width: 2),
                ),
              ),
              onChanged: _onChanged,
            ),
            if (_warningText.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isWarningError ? Colors.red.withValues(alpha: 0.15) : Colors.green.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isWarningError ? Colors.red.withValues(alpha: 0.4) : Colors.green.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _warningText,
                  style: TextStyle(
                    color: _isWarningError ? Colors.redAccent : Colors.greenAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text("ยกเลิก", style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _isConfirmEnabled ? Colors.red : Colors.grey[800],
            disabledBackgroundColor: Colors.grey[850],
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
              color: _isConfirmEnabled ? Colors.white : Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
