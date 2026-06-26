import 'package:lms/domain/entities/course.dart';

abstract class CourseRepository {
  Future<List<CourseEntity>> getCourses();
  Future<CourseEntity?> getCourseById(String id);
  Future<CourseEntity> toggleLessonCompletion(String courseId, String lessonId, bool isCompleted);
  Future<void> createCourse(CourseEntity course);
}
