import 'package:lms/core/utils/secure_storage_helper.dart';
import 'package:lms/data/datasources/isar_datasource.dart';
import 'package:lms/data/models/course_model.dart';
import 'package:lms/data/models/lesson_model.dart';
import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/repositories/course_repository.dart';

class CourseRepositoryImpl implements CourseRepository {
  final IsarDatasource dataSource;

  CourseRepositoryImpl(this.dataSource);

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
    final courseModels = await dataSource.getCourses();
    
    final List<CourseEntity> courses = [];
    for (final model in courseModels) {
      final progress = await dataSource.getProgress(userId, model.courseId);
      courses.add(model.toEntity(completedLessonIds: progress.completedLessonIds));
    }
    return courses;
  }

  @override
  Future<CourseEntity?> getCourseById(String id) async {
    final userId = await _getOrThrowUserId();
    final model = await dataSource.getCourseByCourseId(id);
    if (model == null) return null;

    final progress = await dataSource.getProgress(userId, model.courseId);
    return model.toEntity(completedLessonIds: progress.completedLessonIds);
  }

  @override
  Future<CourseEntity> toggleLessonCompletion(
    String courseId,
    String lessonId,
    bool isCompleted,
  ) async {
    final userId = await _getOrThrowUserId();
    final progress = await dataSource.getProgress(userId, courseId);
    
    final completedList = List<String>.from(progress.completedLessonIds);
    if (isCompleted) {
      if (!completedList.contains(lessonId)) {
        completedList.add(lessonId);
      }
    } else {
      completedList.remove(lessonId);
    }

    progress.completedLessonIds = completedList;
    await dataSource.saveProgress(progress);

    final courseModel = await dataSource.getCourseByCourseId(courseId);
    if (courseModel == null) {
      throw Exception('Course not found');
    }
    
    return courseModel.toEntity(completedLessonIds: completedList);
  }

  @override
  Future<void> createCourse(CourseEntity course) async {
    final courseModel = CourseModel()
      ..courseId = course.id
      ..title = course.title
      ..description = course.description
      ..instructor = course.instructor
      ..category = course.category
      ..difficulty = course.difficulty
      ..duration = course.duration
      ..lessons = course.lessons.map((lesson) {
        return LessonModel()
          ..lessonId = lesson.id
          ..title = lesson.title
          ..description = lesson.description
          ..duration = lesson.duration
          ..videoUrl = lesson.videoUrl;
      }).toList();
    await dataSource.saveCourse(courseModel);
  }
}
