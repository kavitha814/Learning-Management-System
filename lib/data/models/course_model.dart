import 'package:isar/isar.dart';
import 'package:lms/data/models/lesson_model.dart';
import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/entities/lesson.dart';

part 'course_model.g.dart';

@collection
class CourseModel {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String courseId;

  late String title;
  late String description;
  late String instructor;
  late String category;
  late String difficulty;
  late String duration;
  
  late List<LessonModel> lessons;

  CourseEntity toEntity({List<String> completedLessonIds = const []}) {
    return CourseEntity(
      id: courseId,
      title: title,
      description: description,
      instructor: instructor,
      category: category,
      difficulty: difficulty,
      duration: duration,
      lessons: lessons.map((lesson) {
        return LessonEntity(
          id: lesson.lessonId,
          title: lesson.title,
          description: lesson.description,
          duration: lesson.duration,
          videoUrl: lesson.videoUrl,
          isCompleted: completedLessonIds.contains(lesson.lessonId),
        );
      }).toList(),
    );
  }
}
