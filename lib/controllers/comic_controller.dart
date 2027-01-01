import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:manga_library/models/comic_model.dart';
import 'package:manga_library/services/update_service.dart';

class ComicController extends GetxController {
  static const int maxVolumes = Comic.maxVolumes;

  var comicList = <Comic>[].obs;
  var recentlyOpened = <Comic>[].obs;
  final GetStorage box;

  // Search & Filter State
  var searchQuery = "".obs;
  var filterIndex = 0.obs; // 0: ทั้งหมด, 1: สะสมไม่ครบ, 2: สะสมครบแล้ว

  // Theme Mode (false = Warm Washi Paper Light, true = Deep Sumi Dark Ink)
  var isDarkMode = false.obs;

  // GitHub Releases Update State
  final availableUpdate = Rxn<UpdateInfo>();
  final isCheckingUpdate = false.obs;
  final updateBannerDismissed = false.obs;
  bool _hasAutoCheckedUpdate = false;

  int _idSequence = 0;

  ComicController({GetStorage? storage}) : box = storage ?? GetStorage();

  @override
  void onInit() {
    super.onInit();

    // Per-item safe loading so 1 corrupted entry never wipes the entire library
    try {
      final storedComics = box.read<List>('comics');
      if (storedComics != null) {
        final loaded = <Comic>[];
        for (final entry in storedComics) {
          try {
            if (entry is Map) {
              loaded.add(Comic.fromJson(Map<String, dynamic>.from(entry)));
            }
          } catch (e) {
            debugPrint("Skipping malformed comic entry: $e");
          }
        }
        comicList.assignAll(loaded);
      }
    } catch (e) {
      debugPrint("Error loading stored comics list: $e");
    }

    // Safe loading for recently opened IDs
    try {
      final storedRecentIds = box.read<List>('recent_ids');
      if (storedRecentIds != null) {
        for (final rawId in storedRecentIds) {
          final id = rawId?.toString();
          if (id == null) continue;
          final found = comicList.firstWhereOrNull((c) => c.id == id);
          if (found != null && !recentlyOpened.any((c) => c.id == found.id)) {
            recentlyOpened.add(found);
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading stored recent list: $e");
    }

    // Load theme preference safely
    try {
      final savedDark = box.read<bool>('is_dark_mode');
      if (savedDark != null) isDarkMode.value = savedDark;
    } catch (e) {
      debugPrint("Error loading theme mode: $e");
    }

    ever(comicList, (_) => _saveToDisk());
    ever(recentlyOpened, (_) => _saveRecentToDisk());
  }

  void toggleTheme() {
    isDarkMode.value = !isDarkMode.value;
    try {
      box.write('is_dark_mode', isDarkMode.value);
    } catch (e) {
      debugPrint("Error saving theme mode: $e");
    }
    Get.changeThemeMode(isDarkMode.value ? ThemeMode.dark : ThemeMode.light);
  }

  /// Checks GitHub Releases for a newer APK. Safe to call offline (never throws).
  Future<UpdateInfo> checkAppUpdate({bool auto = false}) async {
    if (auto && _hasAutoCheckedUpdate) {
      return availableUpdate.value ??
          const UpdateInfo(
            status: UpdateStatus.upToDate,
            latestVersion: UpdateService.currentVersion,
            downloadUrl: UpdateService.releasesPageUrl,
          );
    }
    if (auto) _hasAutoCheckedUpdate = true;
    if (isCheckingUpdate.value) {
      return availableUpdate.value ??
          const UpdateInfo(
            status: UpdateStatus.upToDate,
            latestVersion: UpdateService.currentVersion,
            downloadUrl: UpdateService.releasesPageUrl,
          );
    }

    isCheckingUpdate.value = true;
    try {
      final info = await UpdateService.checkForUpdate();
      if (info.status == UpdateStatus.updateAvailable) {
        availableUpdate.value = info;
        updateBannerDismissed.value = false;
      } else if (!auto) {
        availableUpdate.value = null;
      }
      return info;
    } finally {
      isCheckingUpdate.value = false;
    }
  }

  /// Incomplete comics sorted by fewest missing volumes first (great for WANTED card)
  List<Comic> get incompleteComics {
    final list = comicList.where((c) => c.volumes.any((v) => !v.isOwned)).toList();
    list.sort((a, b) {
      final missA = a.volumes.where((v) => !v.isOwned).length;
      final missB = b.volumes.where((v) => !v.isOwned).length;
      return missA.compareTo(missB);
    });
    return list;
  }

  /// Build clean formatted text of all missing volumes for 1-tap bookstore wishlist copy
  String buildMissingWishlistText() {
    final incomplete = incompleteComics;
    if (incomplete.isEmpty) return '';
    final buffer = StringBuffer('📋 รายการมังงะที่ยังขาด (KOMA)\n');
    for (final comic in incomplete) {
      final missingNums = comic.volumes.where((v) => !v.isOwned).map((v) => v.number).toList();
      if (missingNums.isEmpty) continue;
      buffer.writeln('• ${comic.title}: เล่ม ${missingNums.join(', ')}');
    }
    return buffer.toString().trim();
  }

  void _saveToDisk() {
    try {
      box.write('comics', comicList.map((e) => e.toJson()).toList());
    } catch (e) {
      debugPrint("Error saving comics list to disk: $e");
    }
  }

  void _saveRecentToDisk() {
    try {
      box.write('recent_ids', recentlyOpened.map((e) => e.id).toList());
    } catch (e) {
      debugPrint("Error saving recent IDs to disk: $e");
    }
  }

  // Collection Statistics Getters
  int get totalComics => comicList.length;
  int get totalVolumes => comicList.fold(0, (sum, c) => sum + c.volumes.length);
  int get totalOwnedVolumes => comicList.fold(0, (sum, c) => sum + c.volumes.where((v) => v.isOwned).length);
  double get completionPercentage => totalVolumes == 0 ? 0.0 : (totalOwnedVolumes / totalVolumes) * 100;

  // Getter for filtered comics
  List<Comic> get filteredComics {
    return comicList.where((comic) {
      final matchesSearch = comic.title.toLowerCase().contains(searchQuery.value.toLowerCase());
      if (!matchesSearch) return false;

      if (filterIndex.value == 1) {
        // สะสมไม่ครบ (มีอย่างน้อย 1 เล่มที่ยังไม่มี)
        return comic.volumes.any((v) => !v.isOwned);
      } else if (filterIndex.value == 2) {
        // สะสมครบแล้ว (มีอย่างน้อย 1 เล่ม และมีครบทุกเล่ม)
        return comic.volumes.isNotEmpty && comic.volumes.every((v) => v.isOwned);
      }
      return true; // ทั้งหมด
    }).toList();
  }

  // Copy cover image permanently to app documents directory
  Future<String> _saveImagePermanently(String tempPath, String comicId) async {
    if (tempPath.isEmpty || kIsWeb) return tempPath;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final fileExt = tempPath.contains('.') ? tempPath.split('.').last : 'jpg';
      final permanentFile = File('${appDir.path}/cover_${comicId}_${DateTime.now().millisecondsSinceEpoch}.$fileExt');
      await File(tempPath).copy(permanentFile.path);
      return permanentFile.path;
    } catch (e) {
      debugPrint("Error saving permanent image: $e");
      return tempPath; // fallback to original path if copy fails
    }
  }

  // Clean up old cover file only if it is managed inside our app documents directory
  Future<void> _deleteManagedImageIfExists(String path) async {
    if (path.isEmpty || kIsWeb) return;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final normalizedAppDir = appDir.path.replaceAll('\\', '/');
      final normalizedPath = path.replaceAll('\\', '/');
      final fileName = normalizedPath.split('/').last;
      if (normalizedPath.startsWith(normalizedAppDir) && fileName.startsWith('cover_')) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (e) {
      debugPrint("Error cleaning up old cover image: $e");
    }
  }

  Future<void> addComic(String title, int volCount, String imagePath, String note) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return;

    final safeVolCount = volCount.clamp(1, maxVolumes);
    _idSequence++;
    final id = '${DateTime.now().microsecondsSinceEpoch}_$_idSequence';

    String permanentPath = imagePath;
    if (imagePath.isNotEmpty) {
      permanentPath = await _saveImagePermanently(imagePath, id);
    }

    comicList.add(Comic.create(
      id: id,
      title: trimmedTitle,
      totalVol: safeVolCount,
      coverPath: permanentPath,
      note: note.trim(),
    ));
  }

  void deleteComic(String id) {
    final existing = comicList.firstWhereOrNull((c) => c.id == id);
    final oldCoverPath = existing?.coverPath ?? '';

    comicList.removeWhere((c) => c.id == id);
    recentlyOpened.removeWhere((c) => c.id == id);

    if (oldCoverPath.isNotEmpty) {
      _deleteManagedImageIfExists(oldCoverPath);
    }
  }

  void addToRecent(Comic comic) {
    recentlyOpened.removeWhere((item) => item.id == comic.id);
    recentlyOpened.insert(0, comic);
    if (recentlyOpened.length > 8) recentlyOpened.removeLast();
    _saveRecentToDisk();
  }

  void addVolume(Comic comic) {
    if (comic.volumes.length >= maxVolumes) return;
    comic.volumes.add(Volume(number: comic.volumes.length + 1, isOwned: true));
    _saveToDisk();
    comicList.refresh();
    recentlyOpened.refresh();
  }

  void removeVolume(Comic comic) {
    if (comic.volumes.isNotEmpty) {
      comic.volumes.removeLast();
      _saveToDisk();
      comicList.refresh();
      recentlyOpened.refresh();
    }
  }

  // Unified Total Volumes Setter (Add or Remove arbitrary volume count)
  void setTotalVolumes(Comic comic, int targetCount) {
    if (targetCount <= 0 || targetCount > maxVolumes || targetCount == comic.volumes.length) return;

    if (targetCount > comic.volumes.length) {
      int currentLength = comic.volumes.length;
      int toAdd = targetCount - currentLength;
      for (int i = 1; i <= toAdd; i++) {
        comic.volumes.add(Volume(number: currentLength + i, isOwned: true));
      }
    } else {
      comic.volumes.removeRange(targetCount, comic.volumes.length);
    }

    _saveToDisk();
    comicList.refresh();
    recentlyOpened.refresh();
  }

  void toggleVolumeOwned(Comic comic, Volume volume, bool isOwned) {
    volume.isOwned = isOwned;
    _saveToDisk();
    comicList.refresh();
    recentlyOpened.refresh();
  }

  // Bulk Actions for ownership
  void setAllVolumesOwned(Comic comic, bool isOwned) {
    for (var v in comic.volumes) {
      v.isOwned = isOwned;
    }
    _saveToDisk();
    comicList.refresh();
    recentlyOpened.refresh();
  }

  void updateComicDetails(Comic comic, String title, String note) {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return;
    comic.title = trimmedTitle;
    comic.note = note.trim();
    _saveToDisk();
    comicList.refresh();
    recentlyOpened.refresh();
  }

  Future<void> updateCoverImage(Comic comic) async {
    try {
      final img = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (img != null) {
        final oldCoverPath = comic.coverPath;
        final permanentPath = await _saveImagePermanently(img.path, comic.id);
        comic.coverPath = permanentPath;
        _saveToDisk();
        comicList.refresh();
        recentlyOpened.refresh();
        if (oldCoverPath.isNotEmpty && oldCoverPath != permanentPath) {
          _deleteManagedImageIfExists(oldCoverPath);
        }
      }
    } catch (e) {
      debugPrint("Error picking cover image: $e");
    }
  }

  /// Export entire manga collection to a portable JSON string
  String exportToJson() {
    final payload = {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'comics': comicList.map((c) => c.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Import comics from a JSON string (merges new IDs and updates existing ones).
  /// Returns the number of valid comics imported, or -1 if JSON is invalid.
  int importFromJson(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      List<dynamic>? rawList;
      if (decoded is Map && decoded['comics'] is List) {
        rawList = decoded['comics'] as List<dynamic>;
      } else if (decoded is List) {
        rawList = decoded;
      }
      if (rawList == null) return -1;

      int imported = 0;
      for (final item in rawList) {
        if (item is! Map) continue;
        final comic = Comic.fromJson(Map<String, dynamic>.from(item));
        final existingIdx = comicList.indexWhere((c) => c.id == comic.id);
        if (existingIdx >= 0) {
          comicList[existingIdx] = comic;
        } else {
          comicList.add(comic);
        }
        imported++;
      }
      if (imported > 0) {
        _saveToDisk();
        comicList.refresh();
        recentlyOpened.refresh();
      }
      return imported;
    } catch (e) {
      debugPrint("Error importing JSON backup: $e");
      return -1;
    }
  }
}
