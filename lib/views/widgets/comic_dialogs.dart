import 'dart:convert';
import 'package:file_picker/file_picker.dart';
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

/// Backup & Restore JSON Dialog (supports direct .json file import/export + text fallback)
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
  bool _isBusy = false;
  bool _copied = false;
  String _statusMessage = "";
  bool _isError = false;

  @override
  void dispose() {
    _importController.dispose();
    super.dispose();
  }

  Future<void> _exportToFile() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final jsonText = widget.controller.exportToJson();
      final bytes = Uint8List.fromList(utf8.encode(jsonText));
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'บันทึกไฟล์สำรองข้อมูลมังงะ',
        fileName: 'manga_collection_backup.json',
        bytes: bytes,
        mimeType: 'application/json',
      );
      if (!mounted) return;
      if (savedUri != null) {
        setState(() {
          _isError = false;
          _statusMessage = "บันทึกไฟล์สำรอง ${widget.controller.totalComics} เรื่องเรียบร้อยแล้ว";
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = "ไม่สามารถบันทึกไฟล์ได้ กรุณาลองคัดลอกข้อความแทน";
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _importFromFile() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'เลือกไฟล์สำรองข้อมูล (.json)',
        type: FileType.any,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final jsonStr = utf8.decode(bytes, allowMalformed: true);
      final count = widget.controller.importFromJson(jsonStr);
      if (!mounted) return;
      setState(() {
        if (count > 0) {
          _isError = false;
          _statusMessage = "กู้คืนข้อมูลสำเร็จ $count เรื่อง (${widget.controller.totalVolumes} เล่ม) เรียบร้อยแล้ว!";
        } else if (count == 0) {
          _isError = true;
          _statusMessage = "ไม่พบรายการมังงะในไฟล์ที่เลือก";
        } else {
          _isError = true;
          _statusMessage = "ไฟล์ที่เลือกไม่ใช่ไฟล์สำรอง JSON ที่ถูกต้อง";
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _statusMessage = "เกิดข้อผิดพลาดในการอ่านไฟล์ กรุณาลองเลือกไฟล์ .json ใหม่อีกครั้ง";
      });
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _copyBackup() async {
    final jsonText = widget.controller.exportToJson();
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!mounted) return;
    setState(() {
      _copied = true;
      _isError = false;
      _statusMessage = "คัดลอกข้อมูล ${widget.controller.totalComics} เรื่องแล้ว (หมายเหตุ: ข้อมูลขนาดใหญ่แนะนำให้บันทึกเป็นไฟล์ .json)";
    });
  }

  void _importFromText() {
    final raw = _importController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _isError = true;
        _statusMessage = "กรุณาเลือกไฟล์ .json หรือวางข้อความ JSON ก่อนกดกู้คืน";
      });
      return;
    }
    final count = widget.controller.importFromJson(raw);
    setState(() {
      if (count > 0) {
        _isError = false;
        _statusMessage = "กู้คืนข้อมูลสำเร็จ $count เรื่อง";
        _importController.clear();
      } else {
        _isError = true;
        _statusMessage = "ข้อความ JSON ไม่สมบูรณ์ (มือถือมักตัดข้อความที่ยาวเกิน 5,000 ตัวอักษร) แนะนำใช้ปุ่ม \"เลือกไฟล์ .json เพื่อกู้คืน\" ด้านบนครับ";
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
            if (_statusMessage.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: (_isError ? AppColors.accent : AppColors.success).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (_isError ? AppColors.accent : AppColors.success).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  _statusMessage,
                  style: TextStyle(
                    color: _isError ? AppColors.accent : AppColors.success,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            const Text(
              "นำเข้าหรือส่งออกคลังมังงะเป็นไฟล์ .json รองรับข้อมูลขนาดใหญ่ไม่จำกัด",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: const Icon(Icons.folder_open_rounded, size: 19),
              label: const Text("เลือกไฟล์ .json เพื่อกู้คืน", style: TextStyle(fontWeight: FontWeight.bold)),
              onPressed: _isBusy ? null : _importFromFile,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.save_alt_rounded, size: 18),
              label: const Text("บันทึกไฟล์สำรอง (.json)"),
              onPressed: _isBusy ? null : _exportToFile,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: _copied ? AppColors.success : AppColors.textSecondary,
                side: BorderSide(color: _copied ? AppColors.success : AppColors.border),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(_copied ? Icons.check : Icons.copy_outlined, size: 17),
              label: Text(_copied ? "คัดลอกข้อความ JSON แล้ว" : "คัดลอกเป็นข้อความ (ชุดเล็ก)"),
              onPressed: _isBusy ? null : _copyBackup,
            ),
            const SizedBox(height: 16),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 12),
            const Text(
              "หรือวางข้อความ JSON ด้านล่าง:",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _importController,
              maxLines: 2,
              style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
              decoration: const InputDecoration(
                hintText: '{"version": 1, "comics": [...]}',
                contentPadding: EdgeInsets.all(10),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text("ปิด", style: TextStyle(color: AppColors.textSecondary)),
        ),
        TextButton(
          onPressed: _isBusy ? null : _importFromText,
          child: const Text("กู้คืนจากข้อความ", style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}
