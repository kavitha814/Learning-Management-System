import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:lms/data/datasources/isar_datasource.dart';
import 'package:lms/data/models/course_model.dart';
import 'package:lms/data/models/lesson_model.dart';
import 'package:lms/core/utils/secure_storage_helper.dart';
import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/entities/lesson.dart';
import 'package:lms/domain/repositories/course_repository.dart';

/// A production-grade implementation of [CourseRepository] using Supabase.
///
/// Follows a **Local-First Sync Strategy**:
/// - Tries to load courses/lessons online from Supabase.
/// - Stores a local replica in the Isar database for offline usage.
/// - If offline or the network request fails, automatically falls back to Isar.
/// - Completion progress is tracked locally in Isar for instant offline response.
class SupabaseCourseRepositoryImpl implements CourseRepository {
  final SupabaseClient supabase;
  final IsarDatasource isarDataSource;

  SupabaseCourseRepositoryImpl({
    required this.supabase,
    required this.isarDataSource,
  });

  Future<String> _getOrThrowUserId() async {
    final userId = await SecureStorageHelper.getUserId();
    if (userId == null) {
      throw Exception('User is not authenticated.');
    }
    return userId;
  }

  @override
  Future<List<CourseEntity>> getCourses() async {
    final userId = await _getOrThrowUserId();
    try {
      // 1. Fetch from Supabase
      final response = await supabase
          .from('courses')
          .select('*, lessons(*)')
          .order('title', ascending: true);

      final List<dynamic> data = response as List<dynamic>;
      final List<CourseEntity> courses = [];
      final List<CourseModel> modelsToSync = [];

      for (final item in data) {
        final List<dynamic> lessonsList = item['lessons'] ?? [];
        final List<LessonEntity> lessons = lessonsList.map((l) {
          return LessonEntity(
            id: l['id']?.toString() ?? '',
            title: l['title']?.toString() ?? '',
            description: l['description']?.toString() ?? '',
            duration: l['duration']?.toString() ?? '',
            videoUrl: l['video_url']?.toString() ?? '',
            isCompleted: false,
          );
        }).toList();

        final courseId = item['id']?.toString() ?? '';
        final progress = await isarDataSource.getProgress(userId, courseId);

        // Update completion status from local Isar database
        final lessonsWithProgress = lessons.map((l) {
          final isCompleted = progress.completedLessonIds.contains(l.id);
          return l.copyWith(isCompleted: isCompleted);
        }).toList();

        final course = CourseEntity(
          id: courseId,
          title: item['title']?.toString() ?? '',
          description: item['description']?.toString() ?? '',
          instructor: item['instructor']?.toString() ?? '',
          category: item['category']?.toString() ?? '',
          difficulty: item['difficulty']?.toString() ?? '',
          duration: item['duration']?.toString() ?? '',
          lessons: lessonsWithProgress,
        );

        courses.add(course);

        // Convert to Isar Model for background sync
        final courseModel = CourseModel()
          ..courseId = course.id
          ..title = course.title
          ..description = course.description
          ..instructor = course.instructor
          ..category = course.category
          ..difficulty = course.difficulty
          ..duration = course.duration
          ..lessons = lessons.map((l) {
            return LessonModel()
              ..lessonId = l.id
              ..title = l.title
              ..description = l.description
              ..duration = l.duration
              ..videoUrl = l.videoUrl;
          }).toList();
        modelsToSync.add(courseModel);
      }

      // 2. Sync to Isar in background
      await isarDataSource.isar.writeTxn(() async {
        await isarDataSource.isar.courseModels.putAll(modelsToSync);
      });

      return courses;
    } catch (e) {
      // 3. Fallback to Isar local DB if offline
      final courseModels = await isarDataSource.getCourses();
      final List<CourseEntity> courses = [];
      for (final model in courseModels) {
        final progress = await isarDataSource.getProgress(userId, model.courseId);
        courses.add(model.toEntity(completedLessonIds: progress.completedLessonIds));
      }
      return courses;
    }
  }

  @override
  Future<CourseEntity?> getCourseById(String id) async {
    final userId = await _getOrThrowUserId();
    try {
      final response = await supabase
          .from('courses')
          .select('*, lessons(*)')
          .eq('id', id)
          .single();

      final List<dynamic> lessonsList = response['lessons'] ?? [];
      final List<LessonEntity> lessons = lessonsList.map((l) {
        return LessonEntity(
          id: l['id']?.toString() ?? '',
          title: l['title']?.toString() ?? '',
          description: l['description']?.toString() ?? '',
          duration: l['duration']?.toString() ?? '',
          videoUrl: l['video_url']?.toString() ?? '',
        );
      }).toList();

      final progress = await isarDataSource.getProgress(userId, id);
      final lessonsWithProgress = lessons.map((l) {
        return l.copyWith(isCompleted: progress.completedLessonIds.contains(l.id));
      }).toList();

      return CourseEntity(
        id: id,
        title: response['title']?.toString() ?? '',
        description: response['description']?.toString() ?? '',
        instructor: response['instructor']?.toString() ?? '',
        category: response['category']?.toString() ?? '',
        difficulty: response['difficulty']?.toString() ?? '',
        duration: response['duration']?.toString() ?? '',
        lessons: lessonsWithProgress,
      );
    } catch (e) {
      // Fallback to local Isar DB
      final model = await isarDataSource.getCourseByCourseId(id);
      if (model == null) return null;
      final progress = await isarDataSource.getProgress(userId, model.courseId);
      return model.toEntity(completedLessonIds: progress.completedLessonIds);
    }
  }

  @override
  Future<CourseEntity> toggleLessonCompletion(
    String courseId,
    String lessonId,
    bool isCompleted,
  ) async {
    final userId = await _getOrThrowUserId();
    final progress = await isarDataSource.getProgress(userId, courseId);
    
    final completedList = List<String>.from(progress.completedLessonIds);
    if (isCompleted) {
      if (!completedList.contains(lessonId)) {
        completedList.add(lessonId);
      }
    } else {
      completedList.remove(lessonId);
    }

    progress.completedLessonIds = completedList;
    await isarDataSource.saveProgress(progress);

    try {
      await supabase.from('user_progress').upsert({
        'id': '${userId}_$courseId',
        'user_id': userId,
        'course_id': courseId,
        'completed_lesson_ids': completedList,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // Ignore network errors to allow offline usage
    }

    final course = await getCourseById(courseId);
    if (course == null) {
      throw Exception('Course not found');
    }
    return course;
  }

  @override
  Future<void> createCourse(CourseEntity course) async {
    // 1. Write to Supabase Courses table
    await supabase.from('courses').insert({
      'id': course.id,
      'title': course.title,
      'description': course.description,
      'instructor': course.instructor,
      'category': course.category,
      'difficulty': course.difficulty,
      'duration': course.duration,
    });

    // 2. Write to Supabase Lessons table
    if (course.lessons.isNotEmpty) {
      final lessonsData = course.lessons.map((l) {
        return {
          'id': l.id,
          'course_id': course.id,
          'title': l.title,
          'description': l.description,
          'duration': l.duration,
          'video_url': l.videoUrl,
        };
      }).toList();
      await supabase.from('lessons').insert(lessonsData);
    }

    // 3. Sync to local Isar DB
    final courseModel = CourseModel()
      ..courseId = course.id
      ..title = course.title
      ..description = course.description
      ..instructor = course.instructor
      ..category = course.category
      ..difficulty = course.difficulty
      ..duration = course.duration
      ..lessons = course.lessons.map((l) {
        return LessonModel()
          ..lessonId = l.id
          ..title = l.title
          ..description = l.description
          ..duration = l.duration
          ..videoUrl = l.videoUrl;
      }).toList();
    await isarDataSource.saveCourse(courseModel);
  }
}
