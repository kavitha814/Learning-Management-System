import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/domain/entities/course.dart';
import 'package:lms/presentation/providers.dart';

// ─── Courses State ────────────────────────────────────────────────────────────

class CoursesState {
  final List<CourseEntity> courses;
  final bool isLoading;
  final String? error;
  final String selectedCategory;
  final String searchQuery;

  const CoursesState({
    this.courses = const [],
    this.isLoading = false,
    this.error,
    this.selectedCategory = 'All',
    this.searchQuery = '',
  });

  CoursesState copyWith({
    List<CourseEntity>? courses,
    bool? isLoading,
    String? error,
    String? selectedCategory,
    String? searchQuery,
  }) {
    return CoursesState(
      courses: courses ?? this.courses,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  List<CourseEntity> get filteredCourses {
    return courses.where((course) {
      final matchesCategory =
          selectedCategory == 'All' || course.category == selectedCategory;
      final matchesSearch = searchQuery.isEmpty ||
          course.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
          course.instructor.toLowerCase().contains(searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }
}

// ─── Courses Notifier ─────────────────────────────────────────────────────────

class CoursesNotifier extends StateNotifier<CoursesState> {
  CoursesNotifier(this.ref) : super(const CoursesState());

  final Ref ref;

  Future<void> loadCourses() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final useCase = ref.read(getCoursesUseCaseProvider);
      final courses = await useCase();
      state = state.copyWith(courses: courses, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> toggleLesson(
    String courseId,
    String lessonId,
    bool isCompleted,
  ) async {
    try {
      final useCase = ref.read(toggleLessonCompletionUseCaseProvider);
      final updatedCourse = await useCase(
        courseId: courseId,
        lessonId: lessonId,
        isCompleted: isCompleted,
      );
      // Update the course in state
      final updatedCourses = state.courses.map((c) {
        return c.id == courseId ? updatedCourse : c;
      }).toList();
      state = state.copyWith(courses: updatedCourses);
    } catch (e) {
      // silently fail on toggle
    }
  }

  void setCategory(String category) {
    state = state.copyWith(selectedCategory: category);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }
}

final coursesProvider =
    StateNotifierProvider<CoursesNotifier, CoursesState>(
  (ref) => CoursesNotifier(ref),
);
