import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'data/click_tracker.dart';
import 'features/profile/edit_profile_page.dart';
import 'firebase_options.dart';
import 'navigation/main_scaffold.dart';
import 'services/app_storage_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppStorageService.instance.init();
  await NotificationService.instance.init();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Mulai sinkronisasi real-time koleksi restaurants, trending, dan category_clicks
    ClickTracker.initFirebaseSync();
  } catch (e) {
    debugPrint('Firebase gagal diinisialisasi (pakai data lokal): $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: UserProfileData.settingsNotifier,
      builder: (context, _, _) {
        final isDark = UserProfileData.isDarkMode;
        return MaterialApp(
          title: 'Bandung Foodies',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: const MainScaffold(),
        );
      },
    );
  }
}
