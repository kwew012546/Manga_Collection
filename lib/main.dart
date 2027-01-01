import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'controllers/comic_controller.dart';
import 'theme/app_theme.dart';
import 'views/home/home_screen.dart';
import 'views/library/library_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  Get.put(ComicController());
  runApp(const MangaPlusApp());
}

class MangaPlusApp extends StatelessWidget {
  const MangaPlusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ComicController>();
    return Obx(() => GetMaterialApp(
          title: 'KOMA',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: controller.isDarkMode.value ? ThemeMode.dark : ThemeMode.light,
          home: MainNavigation(),
        ));
  }
}

class MainNavigation extends StatelessWidget {
  MainNavigation({super.key});

  final List<Widget> pages = const [HomeScreen(), LibraryScreen()];
  final currentIndex = 0.obs;

  @override
  Widget build(BuildContext context) {
    final p = MangaPrintPalette.of(context);
    return Obx(() {
      final isWide = MediaQuery.of(context).size.width >= 600;
      return Scaffold(
        body: Row(
          children: [
            if (isWide) ...[
              NavigationRail(
                selectedIndex: currentIndex.value,
                onDestinationSelected: (index) => currentIndex.value = index,
                backgroundColor: p.surface,
                indicatorColor: p.accent.withValues(alpha: p.isDark ? 0.22 : 0.14),
                selectedIconTheme: IconThemeData(color: p.accent),
                selectedLabelTextStyle: TextStyle(color: p.accent, fontWeight: FontWeight.w800),
                unselectedIconTheme: IconThemeData(color: p.muted),
                unselectedLabelTextStyle: TextStyle(color: p.muted, fontWeight: FontWeight.w600),
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history),
                    label: Text("RECENT"),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.grid_view_outlined),
                    selectedIcon: Icon(Icons.grid_view_rounded),
                    label: Text("LIBRARY"),
                  ),
                ],
              ),
              VerticalDivider(thickness: 1.5, width: 1.5, color: p.border),
            ],
            Expanded(child: pages[currentIndex.value]),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            : Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: p.border, width: 1.5)),
                ),
                child: NavigationBar(
                  height: 68,
                  selectedIndex: currentIndex.value,
                  onDestinationSelected: (index) => currentIndex.value = index,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.history_outlined),
                      selectedIcon: Icon(Icons.history),
                      label: "RECENT",
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.grid_view_outlined),
                      selectedIcon: Icon(Icons.grid_view_rounded),
                      label: "LIBRARY",
                    ),
                  ],
                ),
              ),
      );
    });
  }
}
