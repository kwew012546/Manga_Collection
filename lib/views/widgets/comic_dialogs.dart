import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
import '../../services/update_service.dart';
import '../../theme/app_theme.dart';

Future<bool> openExternalUrl(String url) async {
  try {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint("Error opening url: $e");
    return false;
  }
}

/// Shared confirmation dialog for deleting a comic
void confirmDeleteComicDialog(
  BuildContext context,
  Comic comic,
  ComicController controller, {
  VoidCallback? onDeleted,
}) {
  final p = MangaPrintPalette.of(context);
  Get.dialog(
    AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border, width: 1.5),
      ),
      title: Text(
        "ยืนยันการลบ",
        style: TextStyle(fontWeight: FontWeight.w900, color: p.text),
      ),
      content: Text(
        "คุณแน่ใจหรือไม่ว่าต้องการลบ \"${comic.title}\" ออกจากคลังหนังสือ?",
        style: TextStyle(color: p.muted, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: Text("ยกเลิก", style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: p.accent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: p.border, width: 1.5),
            ),
          ),
          onPressed: () {
            Get.back();
            controller.deleteComic(comic.id);
            if (onDeleted != null) {
              onDeleted();
            }
          },
          child: const Text("ลบรายการ", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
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
  final p = MangaPrintPalette.of(context);
  String newTitle = comic.title;
  String newNote = comic.note;

  Get.bottomSheet(
    Material(
      color: p.surface,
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
                  decoration: BoxDecoration(color: p.muted.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                "แก้ไขรายละเอียด",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: p.text),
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
                  backgroundColor: p.accent,
                  minimumSize: const Size(double.infinity, 52),
                ),
                onPressed: () {
                  if (newTitle.trim().isNotEmpty) {
                    controller.updateComicDetails(comic, newTitle.trim(), newNote.trim());
                    Get.back();
                  }
                },
                child: const Text("บันทึกการแก้ไข", style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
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
  UpdateInfo? _updateResult;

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
        fileName: 'koma_manga_backup.json',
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
      _statusMessage = "คัดลอกข้อมูล ${widget.controller.totalComics} เรื่องแล้ว (ข้อมูลขนาดใหญ่แนะนำบันทึกเป็นไฟล์ .json)";
    });
  }

  Future<void> _checkUpdateManually() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _isError = false;
      _statusMessage = "กำลังเช็กเวอร์ชันใหม่จาก GitHub...";
    });
    final info = await widget.controller.checkAppUpdate(auto: false);
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _updateResult = info;
      if (info.status == UpdateStatus.updateAvailable) {
        _isError = false;
        _statusMessage = "พบเวอร์ชันใหม่ v${info.latestVersion}! กดปุ่ม \"ดาวน์โหลดอัปเดต\" ด้านล่างเพื่ออัปเดตทับได้เลย";
      } else if (info.status == UpdateStatus.upToDate) {
        _isError = false;
        _statusMessage = "คุณใช้เวอร์ชันล่าสุดแล้ว (v${UpdateService.currentVersion}) ✓";
      } else {
        _isError = true;
        _statusMessage = info.errorMessage;
      }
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
        _statusMessage = "ข้อความ JSON ไม่สมบูรณ์ แนะนำใช้ปุ่ม \"เลือกไฟล์ .json เพื่อกู้คืน\" ด้านบนครับ";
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
      title: Row(
        children: [
          Icon(Icons.backup_outlined, color: p.accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "สำรอง / กู้คืนข้อมูล",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: p.text),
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
                  color: (_isError ? p.accent : p.success).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (_isError ? p.accent : p.success).withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _statusMessage,
                  style: TextStyle(
                    color: _isError ? p.accent : p.success,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              "นำเข้าหรือส่งออกคลังมังงะเป็นไฟล์ .json รองรับข้อมูลขนาดใหญ่ไม่จำกัด",
              style: TextStyle(color: p.muted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: p.accent,
                minimumSize: const Size(double.infinity, 48),
              ),
              icon: const Icon(Icons.folder_open_rounded, size: 19),
              label: const Text("เลือกไฟล์ .json เพื่อกู้คืน", style: TextStyle(fontWeight: FontWeight.w800)),
              onPressed: _isBusy ? null : _importFromFile,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: p.text,
                side: BorderSide(color: p.border, width: 1.5),
                minimumSize: const Size(double.infinity, 46),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.save_alt_rounded, size: 18),
              label: const Text("บันทึกไฟล์สำรอง (.json)", style: TextStyle(fontWeight: FontWeight.w700)),
              onPressed: _isBusy ? null : _exportToFile,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: _copied ? p.success : p.muted,
                side: BorderSide(color: _copied ? p.success : p.border.withValues(alpha: 0.4)),
                minimumSize: const Size(double.infinity, 44),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: Icon(_copied ? Icons.check : Icons.copy_outlined, size: 17),
              label: Text(_copied ? "คัดลอกข้อความ JSON แล้ว" : "คัดลอกเป็นข้อความ (ชุดเล็ก)"),
              onPressed: _isBusy ? null : _copyBackup,
            ),
            const SizedBox(height: 16),
            Divider(color: p.border.withValues(alpha: 0.2), height: 1),
            const SizedBox(height: 12),
            Text("หรือวางข้อความ JSON ด้านล่าง:", style: TextStyle(color: p.muted, fontSize: 12)),
            const SizedBox(height: 6),
            TextField(
              controller: _importController,
              maxLines: 2,
              style: TextStyle(fontSize: 12, color: p.text),
              decoration: const InputDecoration(
                hintText: '{"version": 1, "comics": [...]}',
                contentPadding: EdgeInsets.all(10),
              ),
            ),
            const SizedBox(height: 16),
            Divider(color: p.border.withValues(alpha: 0.2), height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "KOMA v${UpdateService.currentVersion}",
                    style: TextStyle(
                      color: p.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _isBusy ? null : _checkUpdateManually,
                  icon: Icon(Icons.system_update_outlined, size: 16, color: p.accent),
                  label: Text("เช็กอัปเดต", style: TextStyle(color: p.accent, fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
              ],
            ),
            if (_updateResult?.status == UpdateStatus.updateAvailable) ...[
              const SizedBox(height: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: p.success,
                  minimumSize: const Size(double.infinity, 44),
                ),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: Text(
                  "ดาวน์โหลดอัปเดต v${_updateResult!.latestVersion}",
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                onPressed: () => openExternalUrl(_updateResult!.downloadUrl),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: Text("ปิด", style: TextStyle(color: p.muted, fontWeight: FontWeight.w700)),
        ),
        TextButton(
          onPressed: _isBusy ? null : _importFromText,
          child: Text("กู้คืนจากข้อความ", style: TextStyle(color: p.accent, fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}
