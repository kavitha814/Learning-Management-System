import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/core/theme/app_theme.dart';
import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/entities/lesson.dart';
import 'package:lms/presentation/dashboard/courses_controller.dart';
import 'package:lms/presentation/lesson/lesson_screen.dart';
import 'package:lms/presentation/providers.dart';

class CourseDetailsScreen extends ConsumerStatefulWidget {
  final String courseId;
  const CourseDetailsScreen({super.key, required this.courseId});

  @override
  ConsumerState<CourseDetailsScreen> createState() =>
      _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends ConsumerState<CourseDetailsScreen> {
  CourseEntity? _course;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCourse();
  }

  Future<void> _loadCourse() async {
    final useCase = ref.read(getCourseByIdUseCaseProvider);
    final course = await useCase(widget.courseId);
    if (mounted) {
      setState(() {
        _course = course;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch coursesProvider so we get updates after lesson completions
    final coursesState = ref.watch(coursesProvider);
    final updatedCourse = coursesState.courses.firstWhere(
      (c) => c.id == widget.courseId,
      orElse: () => _course ?? CourseEntity(
        id: '', title: '', description: '', instructor: '',
        category: '', difficulty: '', duration: '', lessons: [],
      ),
    );
    final course = updatedCourse.id.isNotEmpty ? updatedCourse : _course;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (course == null) {
      return const Scaffold(
        body: Center(child: Text('Course not found')),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/course_cover.png',
                    fit: BoxFit.cover,
                  ),
                  // Dark gradient overlay to ensure text readability
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xD9000000), // 85% black
                          Color(0x4D000000), // 30% black
                          Colors.transparent,
                        ],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 80, 20, 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0x33FFFFFF), // 20% white
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            course.category,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          course.title,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1.2,
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            leading: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Course stats
                  _buildStatsRow(context, course, isDark),
                  const SizedBox(height: 20),
                  // Progress
                  if (course.progress > 0) ...[
                    _buildProgressSection(context, course, isDark),
                    const SizedBox(height: 20),
                  ],
                  // Description
                  Text('About this Course', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Text(course.description, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 28),
                  // Lessons
                  Row(
                    children: [
                      Text('Lessons', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: AppTheme.primaryGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${course.lessons.length}',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final lesson = course.lessons[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: _LessonTile(
                    lesson: lesson,
                    lessonNumber: index + 1,
                    courseId: course.id,
                    isDark: isDark,
                  ),
                );
              },
              childCount: course.lessons.length,
            ),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, CourseEntity course, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
      ),
      child: Row(
        children: [
          _StatItem(icon: Icons.person_outline_rounded, label: course.instructor, isDark: isDark),
          _VerticalDivider(isDark: isDark),
          _StatItem(icon: Icons.access_time_rounded, label: course.duration, isDark: isDark),
          _VerticalDivider(isDark: isDark),
          _StatItem(icon: Icons.signal_cellular_alt_rounded, label: course.difficulty, isDark: isDark),
        ],
      ),
    );
  }

  Widget _buildProgressSection(BuildContext context, CourseEntity course, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryStart.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Your Progress',
                style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
              ),
              const Spacer(),
              Text(
                '${course.progressPercentage}%',
                style: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, color: Colors.white, fontSize: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: course.progress,
              backgroundColor: Colors.white.withOpacity(0.3),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${course.lessons.where((l) => l.isCompleted).length} of ${course.lessons.length} lessons complete',
            style: TextStyle(fontFamily: 'Inter', color: Colors.white.withOpacity(0.8), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _LessonTile extends ConsumerWidget {
  final LessonEntity lesson;
  final int lessonNumber;
  final String courseId;
  final bool isDark;

  const _LessonTile({
    required this.lesson,
    required this.lessonNumber,
    required this.courseId,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => LessonScreen(courseId: courseId, lesson: lesson),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
          borderRadius: BorderRadius.circular(AppTheme.borderRadius),
          border: Border.all(
            color: lesson.isCompleted
                ? AppTheme.primaryStart.withOpacity(0.4)
                : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: lesson.isCompleted ? AppTheme.primaryGradient : null,
                  color: lesson.isCompleted
                      ? null
                      : (isDark ? AppTheme.darkBorder : AppTheme.lightCard),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: lesson.isCompleted
                      ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                      : Text(
                          '$lessonNumber',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? const Color(0xFF9E9DA6)
                                : const Color(0xFF64748B),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: isDark ? Colors.white : const Color(0xFF0F0E13),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time_rounded,
                          size: 12,
                          color: isDark
                              ? const Color(0xFF9E9DA6)
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          lesson.duration,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: isDark ? const Color(0xFF9E9DA6) : const Color(0xFF64748B),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;

  const _StatItem({required this.icon, required this.label, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: AppTheme.primaryStart),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? const Color(0xFF9E9DA6) : const Color(0xFF64748B),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  final bool isDark;
  const _VerticalDivider({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
      margin: const EdgeInsets.symmetric(horizontal: 8),
    );
  }
}
