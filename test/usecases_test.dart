import 'package:flutter_test/flutter_test.dart';
import 'package:lms/domain/entities/user.dart';
import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/entities/lesson.dart';
import 'package:lms/domain/repositories/auth_repository.dart';
import 'package:lms/domain/repositories/course_repository.dart';
import 'package:lms/domain/usecases/auth_usecases.dart';
import 'package:lms/domain/usecases/course_usecases.dart';

// Manual Mock AuthRepository
class MockAuthRepository implements AuthRepository {
  UserEntity? currentUser;
  bool sessionValid = false;
  bool throwError = false;

  @override
  Future<bool> checkSession() async {
    if (throwError) throw Exception('Session check failed');
    return sessionValid;
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    if (throwError) throw Exception('Get user failed');
    return currentUser;
  }

  @override
  Future<UserEntity> login(String email, String password) async {
    if (throwError) throw Exception('Invalid credentials');
    currentUser = UserEntity(
      id: 'mock_user_id',
      email: email,
      fullName: 'Mock User',
      joinedAt: DateTime.now(),
      role: 'student',
    );
    sessionValid = true;
    return currentUser!;
  }

  @override
  Future<void> logout() async {
    currentUser = null;
    sessionValid = false;
  }

  @override
  Future<UserEntity> signUp(String email, String password, String fullName, {String role = 'student'}) async {
    if (throwError) throw Exception('Signup failed');
    currentUser = UserEntity(
      id: 'mock_user_id',
      email: email,
      fullName: fullName,
      joinedAt: DateTime.now(),
      role: role,
    );
    sessionValid = true;
    return currentUser!;
  }
}

// Manual Mock CourseRepository
class MockCourseRepository implements CourseRepository {
  List<CourseEntity> courses = [];
  bool throwError = false;

  @override
  Future<List<CourseEntity>> getCourses() async {
    if (throwError) throw Exception('Fetch failed');
    return courses;
  }

  @override
  Future<CourseEntity?> getCourseById(String id) async {
    if (throwError) throw Exception('Fetch by id failed');
    try {
      return courses.firstWhere((c) => c.id == id);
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
    if (throwError) throw Exception('Toggle failed');
    final courseIndex = courses.indexWhere((c) => c.id == courseId);
    if (courseIndex == -1) throw Exception('Course not found');
    final course = courses[courseIndex];
    final updatedLessons = course.lessons.map((lesson) {
      if (lesson.id == lessonId) {
        return lesson.copyWith(isCompleted: isCompleted);
      }
      return lesson;
    }).toList();
    final updatedCourse = course.copyWith(lessons: updatedLessons);
    courses[courseIndex] = updatedCourse;
    return updatedCourse;
  }

  @override
  Future<void> createCourse(CourseEntity course) async {
    if (throwError) throw Exception('Create failed');
    courses.add(course);
  }
}

void main() {
  group('Auth UseCases', () {
    late MockAuthRepository mockAuthRepository;
    late SignUpUseCase signUpUseCase;
    late LoginUseCase loginUseCase;
    late LogoutUseCase logoutUseCase;
    late GetCurrentUserUseCase getCurrentUserUseCase;
    late CheckSessionUseCase checkSessionUseCase;

    setUp(() {
      mockAuthRepository = MockAuthRepository();
      signUpUseCase = SignUpUseCase(mockAuthRepository);
      loginUseCase = LoginUseCase(mockAuthRepository);
      logoutUseCase = LogoutUseCase(mockAuthRepository);
      getCurrentUserUseCase = GetCurrentUserUseCase(mockAuthRepository);
      checkSessionUseCase = CheckSessionUseCase(mockAuthRepository);
    });

    test('should successfully sign up a user', () async {
      final user = await signUpUseCase('test@example.com', 'password', 'Test User');
      expect(user.email, 'test@example.com');
      expect(user.fullName, 'Test User');
      expect(mockAuthRepository.currentUser, isNotNull);
      expect(mockAuthRepository.sessionValid, isTrue);
    });

    test('should successfully login a user', () async {
      final user = await loginUseCase('login@example.com', 'password');
      expect(user.email, 'login@example.com');
      expect(mockAuthRepository.currentUser, isNotNull);
      expect(mockAuthRepository.sessionValid, isTrue);
    });

    test('should successfully logout a user', () async {
      mockAuthRepository.currentUser = UserEntity(
        id: '1',
        email: 'test@example.com',
        fullName: 'Test User',
        joinedAt: DateTime.now(),
        role: 'student',
      );
      mockAuthRepository.sessionValid = true;

      await logoutUseCase();
      expect(mockAuthRepository.currentUser, isNull);
      expect(mockAuthRepository.sessionValid, isFalse);
    });

    test('should get current user', () async {
      final mockUser = UserEntity(
        id: '1',
        email: 'test@example.com',
        fullName: 'Test User',
        joinedAt: DateTime.now(),
        role: 'student',
      );
      mockAuthRepository.currentUser = mockUser;

      final user = await getCurrentUserUseCase();
      expect(user, isNotNull);
      expect(user!.id, '1');
    });

    test('should check session validity', () async {
      mockAuthRepository.sessionValid = true;
      var hasSession = await checkSessionUseCase();
      expect(hasSession, isTrue);

      mockAuthRepository.sessionValid = false;
      hasSession = await checkSessionUseCase();
      expect(hasSession, isFalse);
    });
  });

  group('Course UseCases', () {
    late MockCourseRepository mockCourseRepository;
    late GetCoursesUseCase getCoursesUseCase;
    late GetCourseByIdUseCase getCourseByIdUseCase;
    late ToggleLessonCompletionUseCase toggleLessonCompletionUseCase;
    late List<CourseEntity> testCourses;

    setUp(() {
      mockCourseRepository = MockCourseRepository();
      getCoursesUseCase = GetCoursesUseCase(mockCourseRepository);
      getCourseByIdUseCase = GetCourseByIdUseCase(mockCourseRepository);
      toggleLessonCompletionUseCase = ToggleLessonCompletionUseCase(mockCourseRepository);

      testCourses = [
        CourseEntity(
          id: 'c1',
          title: 'Course 1',
          description: 'Desc 1',
          instructor: 'Instructor 1',
          duration: '10 hours',
          category: 'Design',
          difficulty: 'Beginner',
          lessons: [
            LessonEntity(
              id: 'l1',
              title: 'Lesson 1',
              description: 'Lesson Desc 1',
              duration: '15 mins',
              videoUrl: '',
              isCompleted: false,
            ),
            LessonEntity(
              id: 'l2',
              title: 'Lesson 2',
              description: 'Lesson Desc 2',
              duration: '20 mins',
              videoUrl: '',
              isCompleted: false,
            ),
          ],
        ),
      ];
      mockCourseRepository.courses = testCourses;
    });

    test('should get all courses', () async {
      final courses = await getCoursesUseCase();
      expect(courses.length, 1);
      expect(courses.first.title, 'Course 1');
    });

    test('should get course by id', () async {
      final course = await getCourseByIdUseCase('c1');
      expect(course, isNotNull);
      expect(course!.title, 'Course 1');

      final nonExistent = await getCourseByIdUseCase('non_existent');
      expect(nonExistent, isNull);
    });

    test('should toggle lesson completion and update progress', () async {
      expect(mockCourseRepository.courses.first.lessons[0].isCompleted, isFalse);
      expect(mockCourseRepository.courses.first.progress, 0.0);

      // Complete lesson 1
      final updatedCourse = await toggleLessonCompletionUseCase(
        courseId: 'c1',
        lessonId: 'l1',
        isCompleted: true,
      );

      expect(updatedCourse.lessons[0].isCompleted, isTrue);
      expect(updatedCourse.progress, 0.5);
      expect(updatedCourse.progressPercentage, 50);

      // Uncomplete lesson 1
      final revertedCourse = await toggleLessonCompletionUseCase(
        courseId: 'c1',
        lessonId: 'l1',
        isCompleted: false,
      );

      expect(revertedCourse.lessons[0].isCompleted, isFalse);
      expect(revertedCourse.progress, 0.0);
    });

    test('should create a new course and add it to catalog', () async {
      final newCourse = CourseEntity(
        id: 'c2',
        title: 'Course 2',
        description: 'Desc 2',
        instructor: 'Instructor 2',
        duration: '5 hours',
        category: 'Marketing',
        difficulty: 'Intermediate',
        lessons: [],
      );

      await mockCourseRepository.createCourse(newCourse);
      expect(mockCourseRepository.courses.length, 2);
      expect(mockCourseRepository.courses.last.title, 'Course 2');
    });
  });
}
