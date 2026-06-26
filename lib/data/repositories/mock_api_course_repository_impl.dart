import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/entities/lesson.dart';
import 'package:lms/domain/repositories/course_repository.dart';

/// A Mock API Implementation of [CourseRepository].
///
/// This class demonstrates the power of the Repository Pattern in Clean Architecture.
/// In the future, to migrate from local Isar database to an online cloud API
/// (REST, GraphQL, or Supabase), the company only needs to write a class like this
/// that implements [CourseRepository], without changing any UI code.
class MockApiCourseRepositoryImpl implements CourseRepository {
  // A local in-memory database simulation
  final List<CourseEntity> _mockApiDatabase = [
    CourseEntity(
      id: 'mock_c1',
      title: 'Advanced Software Engineering',
      description: 'Master advanced software engineering principles, designs, and architectures.',
      instructor: 'Dr. Sarah Jenkins',
      duration: '12 hours',
      category: 'Software Engineering',
      difficulty: 'Advanced',
      lessons: [
        LessonEntity(
          id: 'mock_l1',
          title: 'Clean Architecture Principles',
          description: 'Introduction to separating enterprise business logic from frameworks.',
          duration: '25 mins',
          videoUrl: '',
          isCompleted: false,
        ),
        LessonEntity(
          id: 'mock_l2',
          title: 'Design Patterns in Practice',
          description: 'Deep dive into structural, creational, and behavioral design patterns.',
          duration: '35 mins',
          videoUrl: '',
          isCompleted: false,
        ),
      ],
    ),
    CourseEntity(
      id: 'mock_c2',
      title: 'Neural Networks & Deep Learning',
      description: 'An introductory guide to deep learning networks, backpropagation, and CNNs.',
      instructor: 'Alex Rivera',
      duration: '15 hours',
      category: 'Artificial Intelligence',
      difficulty: 'Intermediate',
      lessons: [
        LessonEntity(
          id: 'mock_l3',
          title: 'Introduction to Perceptrons',
          description: 'Understand the mathematical foundations of neural networks.',
          duration: '20 mins',
          videoUrl: '',
          isCompleted: false,
        ),
      ],
    ),
  ];

  @override
  Future<List<CourseEntity>> getCourses() async {
    // Simulate API request latency (1.2 seconds)
    await Future.delayed(const Duration(milliseconds: 1200));
    return List.from(_mockApiDatabase);
  }

  @override
  Future<CourseEntity?> getCourseById(String id) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 600));
    try {
      return _mockApiDatabase.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<CourseEntity> toggleLessonCompletion(
    String courseId,
    String lessonId,
    bool isCompleted,
  ) async {
    // Simulate write action latency
    await Future.delayed(const Duration(milliseconds: 400));
    
    final index = _mockApiDatabase.indexWhere((c) => c.id == courseId);
    if (index == -1) throw Exception('Course not found on remote server');
    
    final course = _mockApiDatabase[index];
    final updatedLessons = course.lessons.map((lesson) {
      if (lesson.id == lessonId) {
        return lesson.copyWith(isCompleted: isCompleted);
      }
      return lesson;
    }).toList();
    
    final updatedCourse = course.copyWith(lessons: updatedLessons);
    _mockApiDatabase[index] = updatedCourse;
    
    return updatedCourse;
  }

  @override
  Future<void> createCourse(CourseEntity course) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _mockApiDatabase.add(course);
  }
}
