import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/repositories/course_repository.dart';

class GetCoursesUseCase {
  final CourseRepository repository;

  GetCoursesUseCase(this.repository);

  Future<List<CourseEntity>> call() {
    return repository.getCourses();
  }
}

class GetCourseByIdUseCase {
  final CourseRepository repository;

  GetCourseByIdUseCase(this.repository);

  Future<CourseEntity?> call(String id) {
    return repository.getCourseById(id);
  }
}

class ToggleLessonCompletionUseCase {
  final CourseRepository repository;

  ToggleLessonCompletionUseCase(this.repository);

  Future<CourseEntity> call({
    required String courseId,
    required String lessonId,
    required bool isCompleted,
  }) {
    return repository.toggleLessonCompletion(courseId, lessonId, isCompleted);
  }
}
