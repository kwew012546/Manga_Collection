import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/comic_controller.dart';
import '../../models/comic_model.dart';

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
      color: const Color(0xFF1A1A1A),
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey[800], borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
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
                      height: 140,
                      width: 100,
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[900]!),
                      ),
                      child: path.value.isEmpty
                          ? const Icon(Icons.add_a_photo, color: Colors.grey)
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                File(path.value),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Icon(
                                  Icons.broken_image,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                    )),
              ),
              TextField(onChanged: (v) => name = v, decoration: const InputDecoration(labelText: "ชื่อเรื่อง")),
              TextField(
                onChanged: (v) => volInput = v,
                decoration: const InputDecoration(labelText: "จำนวนเล่ม", hintText: "เช่น '50' หรือ '1-50'"),
              ),
              TextField(onChanged: (v) => note = v, decoration: const InputDecoration(labelText: "หมายเหตุ"), maxLines: 2),
              const SizedBox(height: 30),
              Obx(() => ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      disabledBackgroundColor: Colors.grey[850],
                      minimumSize: const Size(double.infinity, 55),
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
