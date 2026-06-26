import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/core/theme/app_theme.dart';
import 'package:lms/data/datasources/isar_datasource.dart';
import 'package:lms/presentation/auth/splash_screen.dart';
import 'package:lms/presentation/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Isar local database
  final datasource = await IsarDatasource.getInstance();

  // Pre-populate courses from bundled JSON asset (only runs on first launch)
  final coursesJson = await loadCoursesJsonAsset();
  await datasource.prepopulateCourses(coursesJson);

  runApp(
    ProviderScope(
      overrides: [
        isarDatasourceProvider.overrideWithValue(datasource),
      ],
      child: const LmsApp(),
    ),
  );
}

class LmsApp extends ConsumerWidget {
  const LmsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'LearnHub LMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: const SplashScreen(),
    );
  }
}
