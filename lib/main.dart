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
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: MainNavigation(),
    );
  }
}

class MainNavigation extends StatelessWidget {
  MainNavigation({super.key});

  final List<Widget> pages = [HomeScreen(), LibraryScreen()];
  final currentIndex = 0.obs;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isWide = MediaQuery.of(context).size.width >= 600;
      return Scaffold(
        body: Row(
          children: [
            if (isWide) ...[
              NavigationRail(
                selectedIndex: currentIndex.value,
                onDestinationSelected: (index) => currentIndex.value = index,
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.accent.withValues(alpha: 0.18),
                selectedIconTheme: const IconThemeData(color: AppColors.accent),
                selectedLabelTextStyle: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700),
                unselectedIconTheme: const IconThemeData(color: AppColors.textSecondary),
                unselectedLabelTextStyle: const TextStyle(color: AppColors.textSecondary),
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
              const VerticalDivider(thickness: 1, width: 1, color: AppColors.border),
            ],
            Expanded(child: pages[currentIndex.value]),
          ],
        ),
        bottomNavigationBar: isWide
            ? null
            : Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.border)),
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
