import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lms/core/constants/secrets.dart';
import 'package:lms/core/theme/app_theme.dart';
import 'package:lms/data/datasources/isar_datasource.dart';
import 'package:lms/presentation/auth/splash_screen.dart';
import 'package:lms/presentation/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase conditionally (only if credentials are provided)
  if (SupabaseSecrets.url != 'YOUR_SUPABASE_URL' &&
      SupabaseSecrets.anonKey != 'YOUR_SUPABASE_ANON_KEY') {
    await Supabase.initialize(
      url: SupabaseSecrets.url,
      anonKey: SupabaseSecrets.anonKey,
    );
  }

  // Initialize Isar local database
  final datasource = await IsarDatasource.getInstance();

  // Pre-populate courses from bundled JSON asset (only runs on first launch)
  final coursesJson = await loadCoursesJsonAsset();
  await datasource.prepopulateCourses(coursesJson);
  await datasource.prepopulateUsers();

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
