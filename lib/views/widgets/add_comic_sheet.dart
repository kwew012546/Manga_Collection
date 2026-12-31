import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';
import '../../theme/app_theme.dart';

int parseVolumes(String input) {
  final nums = RegExp(r'\d+')
      .allMatches(input)
      .map((m) => int.tryParse(m.group(0)!))
      .whereType<int>()
      .toList();
  int rawCount;
  if (nums.length >= 2) {
    rawCount = (nums[1] - nums[0]).abs() + 1;
  } else {
    rawCount = nums.isNotEmpty ? nums.first : 1;
  }
  return rawCount.clamp(1, Comic.maxVolumes);
}

void showAddComicSheet(BuildContext context) {
  final controller = Get.find<ComicController>();
  String name = "";
  String volInput = "";
  String note = "";
  var path = "".obs;
  var isSubmitting = false.obs;

  Get.bottomSheet(
    isScrollControlled: true,
    Material(
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              const Text(
                "เพิ่มมังงะเข้าคลัง",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () async {
                  try {
                    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
                    if (img != null) path.value = img.path;
                  } catch (e) {
                    debugPrint("Error picking image in add sheet: $e");
                  }
                },
                child: Obx(() => Container(
                      height: 144,
                      width: 102,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.imageOutline),
                      ),
                      child: path.value.isEmpty
                          ? const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, color: AppColors.textSecondary, size: 26),
                                SizedBox(height: 6),
                                Text("เพิ่มปก", style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                              ],
                            )
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: Image.file(
                                File(path.value),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => const Icon(
                                  Icons.broken_image,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                    )),
              ),
              const SizedBox(height: 18),
              TextField(onChanged: (v) => name = v, decoration: const InputDecoration(labelText: "ชื่อเรื่อง")),
              const SizedBox(height: 12),
              TextField(
                onChanged: (v) => volInput = v,
                decoration: const InputDecoration(labelText: "จำนวนเล่ม", hintText: "เช่น '50' หรือ '1-50'"),
              ),
              const SizedBox(height: 12),
              TextField(onChanged: (v) => note = v, decoration: const InputDecoration(labelText: "หมายเหตุ"), maxLines: 2),
              const SizedBox(height: 24),
              Obx(() => ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      disabledBackgroundColor: AppColors.surfaceElevated,
                      minimumSize: const Size(double.infinity, 54),
                    ),
                    onPressed: isSubmitting.value
                        ? null
                        : () async {
                            if (name.trim().isNotEmpty && volInput.trim().isNotEmpty) {
                              isSubmitting.value = true;
                              final finalVols = parseVolumes(volInput);
                              await controller.addComic(name.trim(), finalVols, path.value, note.trim());
                              Get.back();
                            }
                          },
                    child: Text(
                      isSubmitting.value ? "กำลังบันทึก..." : "ยืนยันเพิ่มเข้าคลังหนังสือ",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  )),
            ],
          ),
        ),
      ),
    ),
  );
}
