import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:manga_library/controllers/comic_controller.dart';
import 'package:manga_library/main.dart';
import 'package:manga_library/models/comic_model.dart';
import 'package:manga_library/services/update_service.dart';
import 'package:manga_library/views/detail/detail_screen.dart';
import 'package:manga_library/views/widgets/add_comic_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('manga_collection_test_');
    const MethodChannel channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (MethodCall methodCall) async => tempDir.path,
    );
    await GetStorage.init();
  });

  tearDownAll(() {
    try {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {
      // Windows may keep GetStorage file handle open until test process exits
    }
  });

  setUp(() async {
    Get.reset();
    await GetStorage().erase();
  });

  group('Unit Tests: Volume Parser Edge Cases', () {
    test('parses single numbers, ranges, and reversed ranges', () {
      expect(parseVolumes('50'), 50);
      expect(parseVolumes('1-50'), 50);
      expect(parseVolumes('10-15'), 6);
      expect(parseVolumes('50-1'), 50);
    });

    test('clamps zero, invalid, and huge inputs safely', () {
      expect(parseVolumes('0'), 1);
      expect(parseVolumes('abc'), 1);
      expect(parseVolumes(''), 1);
      expect(parseVolumes('999999'), Comic.maxVolumes);
      expect(parseVolumes('1-50000'), Comic.maxVolumes);
    });
  });

  group('Unit Tests: Model Legacy & Malformed Data Safety', () {
    test('handles missing optional fields and mixed types from v1', () {
      final comic = Comic.fromJson({
        'id': 12345,
        'title': 'Legacy Manga',
        'volumes': [
          {'number': '1', 'isOwned': true},
          {'number': 2},
          'corrupted_entry',
        ],
      });

      expect(comic.id, '12345');
      expect(comic.title, 'Legacy Manga');
      expect(comic.note, '');
      expect(comic.coverPath, '');
      expect(comic.volumes.length, 2);
      expect(comic.volumes[0].number, 1);
      expect(comic.volumes[0].isOwned, true);
      expect(comic.volumes[1].number, 2);
      expect(comic.volumes[1].isOwned, false);
    });
  });

  group('Unit Tests: ComicController Resilience & Logic', () {
    test('preserves valid comics when storage contains a corrupted entry', () async {
      final box = GetStorage();
      await box.write('comics', [
        {
          'id': 'valid_1',
          'title': 'One Piece',
          'note': '',
          'coverPath': '/non/existent/cache/old.jpg',
          'volumes': [
            {'number': 1, 'isOwned': true},
            {'number': 2, 'isOwned': false},
          ],
        },
        'this_entry_is_corrupted',
        null,
      ]);
      await box.write('recent_ids', ['valid_1', 'missing_id']);

      final controller = Get.put(ComicController());
      expect(controller.comicList.length, 1);
      expect(controller.comicList.first.title, 'One Piece');
      expect(controller.recentlyOpened.length, 1);
      expect(controller.totalComics, 1);
      expect(controller.totalVolumes, 2);
      expect(controller.totalOwnedVolumes, 1);
      expect(controller.completionPercentage, 50.0);
    });

    test('enforces volume bounds and unique IDs on rapid addComic calls', () async {
      final controller = Get.put(ComicController());

      await controller.addComic('Huge Manga', 5000, '', '');
      await controller.addComic('Zero Manga', 0, '', '');

      expect(controller.comicList.length, 2);
      expect(controller.comicList[0].id, isNot(controller.comicList[1].id));
      expect(controller.comicList[0].volumes.length, Comic.maxVolumes);
      expect(controller.comicList[1].volumes.length, 1);

      // setTotalVolumes ignores <= 0 and > maxVolumes
      final zeroComic = controller.comicList[1];
      controller.setTotalVolumes(zeroComic, 0);
      expect(zeroComic.volumes.length, 1);
      controller.setTotalVolumes(zeroComic, Comic.maxVolumes + 1);
      expect(zeroComic.volumes.length, 1);
      controller.setTotalVolumes(zeroComic, 5);
      expect(zeroComic.volumes.length, 5);
    });

    test('filters comics by search query and completion status', () async {
      final controller = Get.put(ComicController());
      await controller.addComic('One Piece', 2, '', '');
      await controller.addComic('Naruto', 2, '', '');

      // Make Naruto incomplete
      controller.toggleVolumeOwned(controller.comicList[1], controller.comicList[1].volumes[1], false);

      controller.filterIndex.value = 1; // สะสมไม่ครบ
      expect(controller.filteredComics.map((c) => c.title), ['Naruto']);

      controller.filterIndex.value = 2; // สะสมครบแล้ว
      expect(controller.filteredComics.map((c) => c.title), ['One Piece']);

      controller.filterIndex.value = 0; // ทั้งหมด
      controller.searchQuery.value = 'one';
      expect(controller.filteredComics.map((c) => c.title), ['One Piece']);
    });

    test('exports and imports collection JSON cleanly without data loss', () async {
      final controller = Get.put(ComicController());
      await controller.addComic('Chainsaw Man', 11, '', 'Part 1');
      final exported = controller.exportToJson();

      controller.comicList.clear();
      expect(controller.comicList.length, 0);

      expect(controller.importFromJson('not valid json'), -1);
      final importedCount = controller.importFromJson(exported);
      expect(importedCount, 1);
      expect(controller.comicList.first.title, 'Chainsaw Man');
      expect(controller.comicList.first.volumes.length, 11);
    });

    test('builds missing wishlist text sorted by fewest missing and toggles theme', () async {
      final controller = Get.put(ComicController());
      await controller.addComic('Sakamoto', 5, '', '');
      await controller.addComic('Slime', 5, '', '');
      controller.toggleVolumeOwned(controller.comicList[0], controller.comicList[0].volumes[1], false);
      controller.toggleVolumeOwned(controller.comicList[0], controller.comicList[0].volumes[3], false);
      controller.toggleVolumeOwned(controller.comicList[1], controller.comicList[1].volumes[2], false);

      expect(controller.incompleteComics.first.title, 'Slime');
      final wishlist = controller.buildMissingWishlistText();
      expect(wishlist, contains('Slime: เล่ม 3'));
      expect(wishlist, contains('Sakamoto: เล่ม 2, 4'));

      expect(controller.isDarkMode.value, false);
      controller.toggleTheme();
      expect(controller.isDarkMode.value, true);
    });
  });

  group('Unit Tests: UpdateService Semver & GitHub Release Parsing', () {
    test('compares semver versions numerically including v-prefix and multi-digit minors', () {
      expect(UpdateService.isNewerVersion('v1.5.0', '1.4.0'), true);
      expect(UpdateService.isNewerVersion('v1.10.0', '1.9.0'), true);
      expect(UpdateService.isNewerVersion('1.4.1+7', '1.4.0+6'), true);
      expect(UpdateService.isNewerVersion('1.4.0', '1.4.0'), false);
      expect(UpdateService.isNewerVersion('1.3.9', '1.4.0'), false);
      expect(UpdateService.isNewerVersion('invalid', '1.4.0'), false);
      expect(UpdateService.isNewerVersion('', '1.4.0'), false);
    });

    test('parses GitHub release JSON preferring APK asset and handles malformed JSON', () {
      const releaseWithApk = '''
      {
        "tag_name": "v1.5.0",
        "html_url": "https://github.com/kwew012546/Manga_Collection/releases/tag/v1.5.0",
        "body": "New features",
        "assets": [
          {"name": "checksum.sha1", "browser_download_url": "https://example.com/a.sha1"},
          {"name": "app-release.apk", "browser_download_url": "https://example.com/app-release.apk"}
        ]
      }
      ''';

      final info = UpdateService.parseReleaseJson(releaseWithApk, current: '1.4.0');
      expect(info.status, UpdateStatus.updateAvailable);
      expect(info.latestVersion, '1.5.0');
      expect(info.downloadUrl, 'https://example.com/app-release.apk');

      final upToDate = UpdateService.parseReleaseJson(releaseWithApk, current: '1.5.0');
      expect(upToDate.status, UpdateStatus.upToDate);

      final malformed = UpdateService.parseReleaseJson('{broken json');
      expect(malformed.status, UpdateStatus.error);
    });
  });

  group('Widget Tests: Broken Images, Narrow Screen Overflow & Dialogs', () {
    testWidgets('renders broken v1 image paths without overflow on Home, Library, and Detail', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = Get.put(ComicController());
      final legacyComic = Comic.create(
        id: 'v1_broken',
        title: 'One Piece Very Long Title Edition Special',
        note: 'Broken cache cover from v1',
        coverPath: '/data/user/0/com.example.manga_library/cache/missing_image.jpg',
        totalVol: 100,
      );
      controller.comicList.add(legacyComic);
      controller.addToRecent(legacyComic);

      await tester.pumpWidget(MangaPlusApp());
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      // HomeScreen shows Dashboard + broken image icon with NO overflow
      expect(find.text('COLLECTION STATS'), findsOneWidget);
      expect(find.byIcon(Icons.broken_image), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Library tab -> NO overflow, broken image icon rendered
      await tester.tap(find.text('LIBRARY'));
      await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.broken_image), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Filter "สะสมไม่ครบ" shows category empty state (NOT "ยังไม่มีหนังสือในคลัง")
      await tester.tap(find.text('สะสมไม่ครบ'));
      await tester.pumpAndSettle();
      expect(find.text('ไม่พบรายการในหมวดหมู่นี้'), findsOneWidget);
      expect(find.text('ยังไม่มีหนังสือในคลัง'), findsNothing);
    });

    testWidgets('DetailScreen handles narrow 360px screen + 1.4x text scale + volume dialog bounds', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = Get.put(ComicController());
      final comic = Comic.create(
        id: 'narrow_test',
        title: 'Detective Conan',
        note: '100+ volumes test',
        coverPath: '/non/existent/path.jpg',
        totalVol: 100,
      );
      controller.comicList.add(comic);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.4)),
          child: GetMaterialApp(
            theme: ThemeData.dark(),
            home: DetailScreen(comic: comic),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('สะสมแล้ว 100 จาก 100 เล่ม'), findsOneWidget);

      // Open Set Total Volumes dialog
      await tester.tap(find.text('เล่ม'));
      await tester.pumpAndSettle();
      expect(find.text('กำหนดจำนวนเล่มทั้งหมด'), findsOneWidget);

      // Confirm button initially disabled
      ElevatedButton saveButton = tester.widget(find.widgetWithText(ElevatedButton, 'บันทึก'));
      expect(saveButton.onPressed, isNull);

      // Enter > maxVolumes (1500) -> shows limit warning and keeps button disabled
      await tester.enterText(find.byType(TextField), '1500');
      await tester.pumpAndSettle();
      expect(find.textContaining('สูงสุดไม่เกิน ${Comic.maxVolumes} เล่ม'), findsOneWidget);
      saveButton = tester.widget(find.widgetWithText(ElevatedButton, 'บันทึก'));
      expect(saveButton.onPressed, isNull);

      // Enter valid lower number (10) -> enables button and updates comic
      await tester.enterText(find.byType(TextField), '10');
      await tester.pumpAndSettle();
      saveButton = tester.widget(find.widgetWithText(ElevatedButton, 'บันทึก'));
      expect(saveButton.onPressed, isNotNull);

      await tester.tap(find.text('บันทึก'));
      await tester.pumpAndSettle();

      expect(comic.volumes.length, 10);
      expect(find.text('สะสมแล้ว 10 จาก 10 เล่ม'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('HomeScreen displays dismissible Update Banner & toggles Dark Ink mode cleanly on 360px', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = Get.put(ComicController());
      controller.availableUpdate.value = const UpdateInfo(
        status: UpdateStatus.updateAvailable,
        latestVersion: '1.5.0',
        downloadUrl: 'https://example.com/app-release.apk',
      );

      await tester.pumpWidget(const MangaPlusApp());
      await tester.pumpAndSettle();

      // Update banner is visible with 0 overflow
      expect(find.text('มีเวอร์ชันใหม่ v1.5.0 พร้อมให้อัปเดต'), findsOneWidget);
      expect(find.text('อัปเดตเลย'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Dismiss update banner
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('มีเวอร์ชันใหม่ v1.5.0 พร้อมให้อัปเดต'), findsNothing);

      // Toggle Light Paper -> Dark Ink mode cleanly
      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await tester.pumpAndSettle();
      expect(controller.isDarkMode.value, true);
      expect(find.byIcon(Icons.light_mode_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
