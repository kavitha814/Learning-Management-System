import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lms/core/constants/secrets.dart';
import 'package:lms/data/datasources/isar_datasource.dart';
import 'package:lms/data/repositories/auth_repository_impl.dart';
import 'package:lms/data/repositories/course_repository_impl.dart';
import 'package:lms/data/repositories/mock_api_course_repository_impl.dart';
import 'package:lms/data/repositories/supabase_course_repository_impl.dart';
import 'package:lms/domain/repositories/auth_repository.dart';
import 'package:lms/domain/repositories/course_repository.dart';
import 'package:lms/domain/usecases/auth_usecases.dart';
import 'package:lms/domain/usecases/course_usecases.dart';

// ─── Infrastructure ───────────────────────────────────────────────────────────

final isarDatasourceProvider = Provider<IsarDatasource>((ref) {
  throw UnimplementedError('Override this in main()');
});

final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (SupabaseSecrets.url != 'YOUR_SUPABASE_URL' &&
      SupabaseSecrets.anonKey != 'YOUR_SUPABASE_ANON_KEY') {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }
  return null;
});

// ─── Repositories ─────────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(ref.watch(isarDatasourceProvider));
});

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  final supabaseClient = ref.watch(supabaseClientProvider);
  if (supabaseClient != null) {
    // Option C: Real Supabase Cloud Database (Active when credentials are set)
    return SupabaseCourseRepositoryImpl(
      supabase: supabaseClient,
      isarDataSource: ref.watch(isarDatasourceProvider),
    );
  }

  // Option A: Local Isar Database (Active by Default)
  return CourseRepositoryImpl(ref.watch(isarDatasourceProvider));

  // Option B: Simulated Remote Cloud API (Uncomment to swap)
  // return MockApiCourseRepositoryImpl();
});

// ─── Use Cases ────────────────────────────────────────────────────────────────

final signUpUseCaseProvider = Provider<SignUpUseCase>(
  (ref) => SignUpUseCase(ref.watch(authRepositoryProvider)),
);

final loginUseCaseProvider = Provider<LoginUseCase>(
  (ref) => LoginUseCase(ref.watch(authRepositoryProvider)),
);

final logoutUseCaseProvider = Provider<LogoutUseCase>(
  (ref) => LogoutUseCase(ref.watch(authRepositoryProvider)),
);

final getCurrentUserUseCaseProvider = Provider<GetCurrentUserUseCase>(
  (ref) => GetCurrentUserUseCase(ref.watch(authRepositoryProvider)),
);

final checkSessionUseCaseProvider = Provider<CheckSessionUseCase>(
  (ref) => CheckSessionUseCase(ref.watch(authRepositoryProvider)),
);

final getCoursesUseCaseProvider = Provider<GetCoursesUseCase>(
  (ref) => GetCoursesUseCase(ref.watch(courseRepositoryProvider)),
);

final getCourseByIdUseCaseProvider = Provider<GetCourseByIdUseCase>(
  (ref) => GetCourseByIdUseCase(ref.watch(courseRepositoryProvider)),
);

final toggleLessonCompletionUseCaseProvider =
    Provider<ToggleLessonCompletionUseCase>(
      (ref) =>
          ToggleLessonCompletionUseCase(ref.watch(courseRepositoryProvider)),
    );

// ─── Theme ────────────────────────────────────────────────────────────────────

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

// ─── Asset loader ─────────────────────────────────────────────────────────────

Future<String> loadCoursesJsonAsset() async {
  return await rootBundle.loadString('assets/courses.json');
}
