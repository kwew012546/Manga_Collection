import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
import '../../theme/app_theme.dart';

/// Shared confirmation dialog for deleting a comic
void confirmDeleteComicDialog(
  BuildContext context,
  Comic comic,
  ComicController controller, {
  VoidCallback? onDeleted,
}) {
  Get.dialog(
    AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      title: const Text(
        "ยืนยันการลบ",
        style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
      ),
      content: Text(
        "คุณแน่ใจหรือไม่ว่าต้องการลบ \"${comic.title}\" ออกจากคลังหนังสือ?",
        style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text("ยกเลิก", style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onPressed: () {
            Get.back(); // close dialog
            controller.deleteComic(comic.id);
            if (onDeleted != null) {
              onDeleted();
            }
          },
          child: const Text("ลบรายการ", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

/// Shared bottom sheet for editing comic details (title and note)
void showEditComicDetailsSheet(
  BuildContext context,
  Comic comic,
  ComicController controller,
) {
  String newTitle = comic.title;
  String newNote = comic.note;

  Get.bottomSheet(
    Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                "แก้ไขรายละเอียด",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              TextFormField(
                initialValue: comic.title,
                onChanged: (v) => newTitle = v,
                decoration: const InputDecoration(labelText: "ชื่อเรื่อง"),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: comic.note,
                onChanged: (v) => newNote = v,
                decoration: const InputDecoration(labelText: "หมายเหตุ"),
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  minimumSize: const Size(double.infinity, 52),
                ),
                onPressed: () {
                  if (newTitle.trim().isNotEmpty) {
                    controller.updateComicDetails(comic, newTitle.trim(), newNote.trim());
                    Get.back();
                  }
                },
                child: const Text("บันทึกการแก้ไข", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

/// Backup & Restore JSON Dialog so user data is always portable across devices/versions
void showBackupRestoreDialog(BuildContext context, ComicController controller) {
  Get.dialog(_BackupRestoreDialog(controller: controller));
}

class _BackupRestoreDialog extends StatefulWidget {
  final ComicController controller;
  const _BackupRestoreDialog({required this.controller});

  @override
  State<_BackupRestoreDialog> createState() => _BackupRestoreDialogState();
}

class _BackupRestoreDialogState extends State<_BackupRestoreDialog> {
  final TextEditingController _importController = TextEditingController();
  bool _copied = false;
  String _statusMessage = "";
  bool _isError = false;

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  Future<void> _copyBackup() async {
    final jsonText = widget.controller.exportToJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!mounted) return;
    setState(() {
      _copied = true;
      _isError = false;
      _statusMessage = "คัดลอกข้อมูล ${widget.controller.totalComics} เรื่องแล้ว นำไปเก็บใน Notes หรือแชทส่วนตัวได้เลย";
    });
  }

  void _importBackup() {
    final raw = _importController.text.trim();
    if (raw.isEmpty) return;
    final count = widget.controller.importFromJson(raw);
    setState(() {
      if (count >= 0) {
        _isError = false;
        _statusMessage = "กู้คืนข้อมูลสำเร็จ $count เรื่อง";
        _importController.clear();
      } else {
        _isError = true;
        _statusMessage = "รูปแบบ JSON ไม่ถูกต้อง กรุณาตรวจสอบข้อความที่วาง";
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
      title: const Row(
        children: [
          Icon(Icons.backup_outlined, color: AppColors.accent, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "สำรอง / กู้คืนข้อมูล",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "สำรองคลังมังงะเป็นข้อความ JSON เก็บไว้ย้ายเครื่องหรือกู้คืนเมื่ออัปเดต",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: _copied ? AppColors.success : AppColors.textPrimary,
                side: BorderSide(color: _copied ? AppColors.success : AppColors.border),
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(_copied ? Icons.check : Icons.copy_outlined, size: 18),
              label: Text(_copied ? "คัดลอกข้อมูล JSON แล้ว" : "คัดลอกข้อมูลสำรอง (JSON)"),
              onPressed: _copyBackup,
            ),
            const SizedBox(height: 18),
            const Text(
              "กู้คืนข้อมูล (วาง JSON ที่สำรองไว้):",
              style: TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _importController,
              maxLines: 3,
              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: '{"version": 1, "comics": [...]}',
                contentPadding: EdgeInsets.all(12),
              ),
            ),
            if (_statusMessage.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                _statusMessage,
                style: TextStyle(
                  color: _isError ? AppColors.accent : AppColors.success,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text("ปิด", style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: _importBackup,
          child: const Text("กู้คืนข้อมูล", style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
