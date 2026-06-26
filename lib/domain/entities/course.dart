import 'package:lms/domain/entities/lesson.dart';

class CourseEntity {
  final String id;
  final String title;
  final String description;
  final String instructor;
  final String category;
  final String difficulty;
  final String duration;
  final List<LessonEntity> lessons;

  const CourseEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.instructor,
    required this.category,
    required this.difficulty,
    required this.duration,
    required this.lessons,
  });

  /// Calculates completion progress from 0.0 to 1.0
  double get progress {
    if (lessons.isEmpty) return 0.0;
    final completedCount = lessons.where((lesson) => lesson.isCompleted).length;
    return completedCount / lessons.length;
  }

  /// Calculates percentage progress (e.g., 50%)
  int get progressPercentage => (progress * 100).toInt();

  CourseEntity copyWith({
    String? id,
    String? title,
    String? description,
    String? instructor,
    String? category,
    String? difficulty,
    String? duration,
    List<LessonEntity>? lessons,
  }) {
    return CourseEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      instructor: instructor ?? this.instructor,
      category: category ?? this.category,
      difficulty: difficulty ?? this.difficulty,
      duration: duration ?? this.duration,
      lessons: lessons ?? this.lessons,
    );
  }
}
