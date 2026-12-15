import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app/bindings/initial_binding.dart';
import '../app/controllers/app_controller.dart';
import '../app/routes/app_pages.dart';
import '../app/routes/app_routes.dart';
import '../app/theme/app_theme.dart';

/// Root GetMaterialApp configuring Material 3 dark/light themes, routes, and
/// safe text-scaling bounds across phones and tablets.
class NexhomeApp extends StatelessWidget {
  const NexhomeApp({super.key, this.initialThemeMode = ThemeMode.dark});

  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'NEXHOME',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: Get.isRegistered<AppController>()
          ? Get.find<AppController>().themeMode.value
          : initialThemeMode,
      initialBinding: InitialBinding(),
      initialRoute: AppRoutes.splash,
      getPages: AppPages.pages,
      defaultTransition: Transition.cupertino,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final clampedScaler = media.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.25,
        );
        return MediaQuery(
          data: media.copyWith(textScaler: clampedScaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
