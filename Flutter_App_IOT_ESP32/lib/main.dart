import 'package:flutter/material.dart';
import 'app/app.dart';
import 'core/storage/settings_storage.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SettingsStorage.init();
  final storage = SettingsStorage();
  final savedThemeMode = storage.getThemeMode();

  runApp(NexhomeApp(initialThemeMode: savedThemeMode));
}
