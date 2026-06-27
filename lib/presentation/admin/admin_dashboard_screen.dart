import 'dart:async';
import 'package:isar/isar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/core/theme/app_theme.dart';
import 'package:lms/data/models/course_model.dart';
import 'package:lms/data/models/lesson_model.dart';
import 'package:lms/data/models/user_model.dart';
import 'package:lms/data/models/user_progress_model.dart';
import 'package:lms/presentation/admin/admin_screen.dart';
import 'package:lms/presentation/auth/auth_controller.dart';
import 'package:lms/presentation/auth/auth_screen.dart';
import 'package:lms/presentation/providers.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _selectedNavIndex = 0;
  List<UserModel> _students = [];
  List<CourseModel> _courses = [];
  List<UserProgressModel> _allProgress = [];
  UserModel? _currentTeacher;
  bool _isLoading = true;

  StreamSubscription? _coursesSub;
  StreamSubscription? _progressSub;
  StreamSubscription? _profilesSub;

  @override
  void initState() {
    super.initState();
    _loadAllData();
    _subscribeRealtime();
  }

  void _subscribeRealtime() {
    final supabase = ref.read(supabaseClientProvider);
    if (supabase != null) {
      _coursesSub = supabase.from('courses').stream(primaryKey: ['id']).listen((_) => _loadAllData(showLoading: false));
      _progressSub = supabase.from('user_progress').stream(primaryKey: ['id']).listen((_) => _loadAllData(showLoading: false));
      _profilesSub = supabase.from('profiles').stream(primaryKey: ['id']).listen((_) => _loadAllData(showLoading: false));
    }
  }

  @override
  void dispose() {
    _coursesSub?.cancel();
    _progressSub?.cancel();
    _profilesSub?.cancel();
    super.dispose();
  }

  Future<void> _loadAllData({bool showLoading = true}) async {
    if (showLoading) {
      setState(() => _isLoading = true);
    }
    try {
      final datasource = ref.read(isarDatasourceProvider);
      final supabase = ref.read(supabaseClientProvider);
      
      List<UserModel> students = [];
      List<CourseModel> courses = [];
      List<UserProgressModel> allProgress = [];

      if (supabase != null) {
        try {
          // 1. Fetch students from profiles table
          final studentsRes = await supabase.from('profiles').select().eq('role', 'student');
          students = (studentsRes as List).map((s) {
            return UserModel()
              ..id = int.tryParse(s['id']?.toString() ?? '') ?? Isar.autoIncrement
              ..email = s['email']?.toString() ?? ''
              ..fullName = s['full_name']?.toString() ?? ''
              ..role = s['role']?.toString() ?? 'student'
              ..joinedAt = DateTime.tryParse(s['joined_at']?.toString() ?? '') ?? DateTime.now();
          }).toList();

          // 2. Fetch courses with lessons joined
          final coursesRes = await supabase.from('courses').select('*, lessons(*)');
          courses = (coursesRes as List).map((c) {
            final List lessonsList = c['lessons'] ?? [];
            final lessons = lessonsList.map((l) {
              return LessonModel()
                ..lessonId = l['id']?.toString() ?? ''
                ..title = l['title']?.toString() ?? ''
                ..description = l['description']?.toString() ?? ''
                ..duration = l['duration']?.toString() ?? ''
                ..videoUrl = l['video_url']?.toString() ?? '';
            }).toList();

            return CourseModel()
              ..courseId = c['id']?.toString() ?? ''
              ..title = c['title']?.toString() ?? ''
              ..description = c['description']?.toString() ?? ''
              ..instructor = c['instructor']?.toString() ?? ''
              ..category = c['category']?.toString() ?? ''
              ..difficulty = c['difficulty']?.toString() ?? ''
              ..duration = c['duration']?.toString() ?? ''
              ..lessons = lessons;
          }).toList();

          // 3. Fetch user progress
          final progressRes = await supabase.from('user_progress').select();
          allProgress = (progressRes as List).map((p) {
            final List completedList = p['completed_lesson_ids'] ?? [];
            return UserProgressModel()
              ..userId = p['user_id']?.toString() ?? ''
              ..courseId = p['course_id']?.toString() ?? ''
              ..completedLessonIds = completedList.map((e) => e.toString()).toList();
          }).toList();
        } catch (_) {
          // Fallback to local Isar DB on fetch error
          students = await datasource.getStudents();
          courses = await datasource.getCourses();
          allProgress = await datasource.getAllProgress();
        }
      } else {
        students = await datasource.getStudents();
        courses = await datasource.getCourses();
        allProgress = await datasource.getAllProgress();
      }
      
      // Fetch current logged in teacher details
      final useCase = ref.read(getCurrentUserUseCaseProvider);
      final userEntity = await useCase();
      UserModel? teacher;
      if (userEntity != null) {
        final userIdInt = int.tryParse(userEntity.id);
        if (userIdInt != null) {
          teacher = await datasource.getUserById(userIdInt);
        }
      }

      setState(() {
        _students = students;
        _courses = courses;
        _allProgress = allProgress;
        _currentTeacher = teacher;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? AppTheme.darkCard
            : AppTheme.lightSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Sign Out',
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to sign out of the Teacher Portal?',
          style: TextStyle(fontFamily: 'Inter'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.primaryStart, fontFamily: 'Outfit'),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Sign Out',
              style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (_) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final pages = [
      _buildCoursesTab(isDark),
      _buildStudentsTab(isDark),
      _buildProfileTab(isDark),
    ];

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator()) 
          : pages[_selectedNavIndex],
      bottomNavigationBar: _buildBottomNav(isDark),
    );
  }

  Widget _buildBottomNav(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        border: Border(
          top: BorderSide(
            color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _NavItem(
                icon: Icons.menu_book_rounded,
                label: 'Courses',
                isSelected: _selectedNavIndex == 0,
                onTap: () => setState(() => _selectedNavIndex = 0),
              ),
              _NavItem(
                icon: Icons.people_rounded,
                label: 'Students',
                isSelected: _selectedNavIndex == 1,
                onTap: () => setState(() => _selectedNavIndex = 1),
              ),
              _NavItem(
                icon: Icons.person_rounded,
                label: 'Profile',
                isSelected: _selectedNavIndex == 2,
                onTap: () => setState(() => _selectedNavIndex = 2),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Courses Tab ---
  Widget _buildCoursesTab(bool isDark) {
    return SafeArea(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton(
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminScreen()),
            );
            _loadAllData(); // Refresh on pop
          },
          backgroundColor: AppTheme.primaryStart,
          child: const Icon(Icons.add, color: Colors.white),
        ),
        body: RefreshIndicator(
          onRefresh: _loadAllData,
          color: AppTheme.primaryStart,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Teacher Workspace',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    foreground: Paint()
                                      ..shader = const LinearGradient(
                                        colors: [AppTheme.primaryStart, AppTheme.primaryEnd],
                                      ).createShader(const Rect.fromLTWH(0, 0, 200, 40)),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Manage course catalog and monitor enrollments.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryStart.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${_courses.length} Courses',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryStart,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
              if (_courses.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.library_books_rounded, size: 64, color: isDark ? Colors.white30 : Colors.black26),
                        const SizedBox(height: 16),
                        Text(
                          'No courses found. Add one below!',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final course = _courses[index];
                        final enrolledCount = _allProgress.where((p) => p.courseId == course.courseId).length;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                            borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                            border: Border.all(
                              color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryStart.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      course.category,
                                      style: const TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryStart,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isDark ? AppTheme.darkBorder : AppTheme.lightCard,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      course.difficulty,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11,
                                        color: isDark ? const Color(0xFF9E9DA6) : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Text(
                                course.title,
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                course.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: isDark ? Colors.white60 : Colors.black54,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Divider(height: 1, color: Colors.white12),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.play_lesson_rounded, size: 16, color: isDark ? Colors.white60 : Colors.black45),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${course.lessons.length} Lessons',
                                    style: const TextStyle(fontSize: 13, fontFamily: 'Inter'),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.green.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.people_alt_rounded, size: 15, color: Colors.green),
                                        const SizedBox(width: 6),
                                        Text(
                                          '$enrolledCount ${enrolledCount == 1 ? 'Student' : 'Students'} Enrolled',
                                          style: const TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                      childCount: _courses.length,
                    ),
                  ),
                ),
              const SliverPadding(padding: EdgeInsets.only(bottom: 80)),
            ],
          ),
        ),
      ),
    );
  }

  // --- Students Tab ---
  Widget _buildStudentsTab(bool isDark) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadAllData,
        color: AppTheme.primaryStart,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Students Directory',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        foreground: Paint()
                          ..shader = const LinearGradient(
                            colors: [AppTheme.primaryStart, AppTheme.primaryEnd],
                          ).createShader(const Rect.fromLTWH(0, 0, 200, 40)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Track individual learning paths and lesson completions.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            if (_students.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline_rounded, size: 64, color: isDark ? Colors.white30 : Colors.black26),
                      const SizedBox(height: 16),
                      Text(
                        'No students registered yet.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final student = _students[index];
                      final enrolledCourses = _allProgress.where((p) => p.userId == student.id.toString()).toList();
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                          side: BorderSide(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                        ),
                        child: InkWell(
                          onTap: () => _showStudentTrackingSheet(student, enrolledCourses),
                          borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: const BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      student.fullName.isNotEmpty ? student.fullName[0].toUpperCase() : 'S',
                                      style: const TextStyle(
                                        fontFamily: 'Outfit',
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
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
                                        student.fullName,
                                        style: const TextStyle(
                                          fontFamily: 'Outfit',
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        student.email,
                                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryStart.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${enrolledCourses.length} ${enrolledCourses.length == 1 ? 'Course' : 'Courses'}',
                                    style: const TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryStart,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.grey),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: _students.length,
                  ),
                ),
              ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
          ],
        ),
      ),
    );
  }

  // --- Student Details Tracking Sheet ---
  void _showStudentTrackingSheet(UserModel student, List<UserProgressModel> enrollments) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkBg : AppTheme.lightBg,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  // Handle indicator bar
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppTheme.primaryStart,
                          child: Text(
                            student.fullName.isNotEmpty ? student.fullName[0].toUpperCase() : 'S',
                            style: const TextStyle(fontFamily: 'Outfit', fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student.fullName,
                                style: const TextStyle(fontFamily: 'Outfit', fontSize: 20, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                student.email,
                                style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Colors.white12),
                  
                  // Content
                  Expanded(
                    child: enrollments.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(40),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.auto_stories_outlined, size: 48, color: isDark ? Colors.white24 : Colors.black26),
                                  const SizedBox(height: 16),
                                  Text(
                                    'This student has not enrolled in any courses yet.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(20),
                            itemCount: enrollments.length,
                            itemBuilder: (context, i) {
                              final progress = enrollments[i];
                              final course = _courses.firstWhere(
                                (c) => c.courseId == progress.courseId,
                                orElse: () => CourseModel()
                                  ..title = 'Unknown Course'
                                  ..lessons = [],
                              );
                              
                              final totalLessons = course.lessons.length;
                              final completedCount = progress.completedLessonIds.length;
                              final percentage = totalLessons > 0 ? (completedCount / totalLessons) : 0.0;
                              final percentageText = (percentage * 100).toInt();

                              return Container(
                                margin: const EdgeInsets.only(bottom: 20),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Course Title & Percentage
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            course.title,
                                            style: const TextStyle(
                                              fontFamily: 'Outfit',
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '$percentageText%',
                                          style: const TextStyle(
                                            fontFamily: 'Outfit',
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                            color: AppTheme.primaryStart,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    
                                    // Progress bar
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(4),
                                      child: LinearProgressIndicator(
                                        value: percentage,
                                        minHeight: 6,
                                        backgroundColor: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primaryStart),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '$completedCount of $totalLessons lessons complete',
                                      style: TextStyle(color: isDark ? Colors.white60 : Colors.black54, fontSize: 12),
                                    ),
                                    const SizedBox(height: 16),
                                    
                                    // Lessons checklist title
                                    const Text(
                                      'Lesson Breakdown:',
                                      style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                    const SizedBox(height: 8),
                                    
                                    // Lesson checklist
                                    ListView.builder(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: course.lessons.length,
                                      itemBuilder: (context, idx) {
                                        final lesson = course.lessons[idx];
                                        final isCompleted = progress.completedLessonIds.contains(lesson.lessonId);
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 4),
                                          child: Row(
                                            children: [
                                              Icon(
                                                isCompleted ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                                                size: 16,
                                                color: isCompleted ? Colors.green : (isDark ? Colors.white30 : Colors.black26),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  lesson.title,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    color: isCompleted 
                                                        ? (isDark ? Colors.white : Colors.black87) 
                                                        : (isDark ? Colors.white30 : Colors.black38),
                                                    decoration: isCompleted ? TextDecoration.lineThrough : null,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                lesson.duration,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: isDark ? Colors.white30 : Colors.black38,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- Profile Tab ---
  Widget _buildProfileTab(bool isDark) {
    final joinDateText = _currentTeacher != null
        ? '${_currentTeacher!.joinedAt.day} ${_monthName(_currentTeacher!.joinedAt.month)} ${_currentTeacher!.joinedAt.year}'
        : '-';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Control Center', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 24),
            
            // Avatar & Info Card
            Center(
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryStart.withOpacity(0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        _currentTeacher != null && _currentTeacher!.fullName.isNotEmpty
                            ? _currentTeacher!.fullName[0].toUpperCase()
                            : 'T',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _currentTeacher?.fullName ?? 'Teacher Account',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 22),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _currentTeacher?.email ?? 'teacher@learnhub.com',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.accentStart.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Portal Administrator',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentStart,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Info rows
            _InfoRow(
              icon: Icons.calendar_today_outlined,
              label: 'Administrator Since',
              value: joinDateText,
              isDark: isDark,
            ),
            const SizedBox(height: 12),
            _InfoRow(
              icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              label: 'Appearance',
              value: isDark ? 'Dark Mode' : 'Light Mode',
              isDark: isDark,
              trailing: Switch(
                value: isDark,
                onChanged: (val) {
                  ref.read(themeModeProvider.notifier).state = val ? ThemeMode.dark : ThemeMode.light;
                },
                activeColor: Colors.white,
                activeTrackColor: AppTheme.primaryStart,
              ),
            ),
            const SizedBox(height: 32),

            // Sign out
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
                label: const Text(
                  'Sign Out of Teacher Portal',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFEF4444),
                    fontSize: 16,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month];
  }
}

// --- Small helper widgets ---
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: isSelected ? AppTheme.primaryGradient : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : const Color(0xFF9E9DA6),
                size: 22,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppTheme.primaryStart : const Color(0xFF9E9DA6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;
  final Widget? trailing;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightSurface,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryStart.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppTheme.primaryStart, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isDark ? Colors.white : const Color(0xFF0F0E13),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
