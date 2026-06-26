import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:crypto/crypto.dart'; // for generating simple local unique hashes/ids
import 'dart:convert';
import 'package:lms/core/theme/app_theme.dart';
import 'package:lms/core/constants/app_constants.dart';
import 'package:lms/domain/entities/course.dart';
import 'package:lms/domain/entities/lesson.dart';
import 'package:lms/presentation/dashboard/courses_controller.dart';
import 'package:lms/presentation/providers.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _instructorController = TextEditingController();
  final _durationController = TextEditingController();

  String _selectedCategory = 'Software Engineering';
  String _selectedDifficulty = 'Beginner';

  // Dynamic lessons list
  final List<Map<String, TextEditingController>> _lessons = [];

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // Start with 1 default lesson input
    _addLessonField();
  }

  void _addLessonField() {
    setState(() {
      _lessons.add({
        'title': TextEditingController(),
        'desc': TextEditingController(),
        'duration': TextEditingController(),
      });
    });
  }

  void _removeLessonField(int index) {
    if (_lessons.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A course must have at least one lesson.')),
      );
      return;
    }
    setState(() {
      final controllers = _lessons.removeAt(index);
      controllers['title']?.dispose();
      controllers['desc']?.dispose();
      controllers['duration']?.dispose();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _instructorController.dispose();
    _durationController.dispose();
    for (final controllers in _lessons) {
      controllers['title']?.dispose();
      controllers['desc']?.dispose();
      controllers['duration']?.dispose();
    }
    super.dispose();
  }

  String _generateId(String prefix) {
    final randVal = DateTime.now().millisecondsSinceEpoch.toString() + prefix;
    final bytes = utf8.encode(randVal);
    return sha256.convert(bytes).toString().substring(0, 8);
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final repository = ref.read(courseRepositoryProvider);

      final courseId = 'c_${_generateId(_titleController.text)}';
      
      // Map lessons
      final List<LessonEntity> lessonsList = [];
      for (int i = 0; i < _lessons.length; i++) {
        final controllers = _lessons[i];
        final lessonId = 'l_${_generateId(controllers['title']!.text + i.toString())}';
        lessonsList.add(
          LessonEntity(
            id: lessonId,
            title: controllers['title']!.text.trim(),
            description: controllers['desc']!.text.trim(),
            duration: controllers['duration']!.text.trim().isEmpty 
                ? '15 mins' 
                : controllers['duration']!.text.trim(),
            videoUrl: '', // Placeholder
          ),
        );
      }

      final newCourse = CourseEntity(
        id: courseId,
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        instructor: _instructorController.text.trim(),
        category: _selectedCategory,
        difficulty: _selectedDifficulty,
        duration: _durationController.text.trim().isEmpty 
            ? '8 hours' 
            : _durationController.text.trim(),
        lessons: lessonsList,
      );

      // Create course via repository
      await repository.createCourse(newCourse);

      // Force refresh courses controller list
      await ref.read(coursesProvider.notifier).loadCourses();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Course successfully published!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Error Publishing Course'),
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkBg : AppTheme.lightBg,
      appBar: AppBar(
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark ? AppTheme.darkSurface : AppTheme.lightSurface,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create New Course',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 22,
                        fontFamily: 'Outfit',
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Fill out the metadata to publish a new course to the catalog.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                
                // --- Course Metadata Card ---
                _buildCard(
                  isDark,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          hintText: 'Course Title',
                          prefixIcon: Icon(Icons.title_rounded, size: 20),
                        ),
                        validator: (val) =>
                            val == null || val.trim().isEmpty ? 'Title is required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Course Description',
                          prefixIcon: Icon(Icons.description_rounded, size: 20),
                        ),
                        validator: (val) =>
                            val == null || val.trim().isEmpty ? 'Description is required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _instructorController,
                        decoration: const InputDecoration(
                          hintText: 'Instructor Name',
                          prefixIcon: Icon(Icons.person_rounded, size: 20),
                        ),
                        validator: (val) =>
                            val == null || val.trim().isEmpty ? 'Instructor is required' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _durationController,
                        decoration: const InputDecoration(
                          hintText: 'Total Duration (e.g. 10 hours)',
                          prefixIcon: Icon(Icons.access_time_filled_rounded, size: 20),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Category Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        items: AppConstants.categories
                            .where((cat) => cat != 'All')
                            .map((cat) => DropdownMenuItem(
                                  value: cat,
                                  child: Text(cat, style: const TextStyle(fontSize: 14)),
                                ))
                            .toList(),
                        onChanged: (val) => setState(() => _selectedCategory = val!),
                        decoration: const InputDecoration(
                          hintText: 'Category',
                          prefixIcon: Icon(Icons.category_rounded, size: 20),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Difficulty Dropdown
                      DropdownButtonFormField<String>(
                        value: _selectedDifficulty,
                        items: AppConstants.difficulties
                            .map((diff) => DropdownMenuItem(
                                  value: diff,
                                  child: Text(diff, style: const TextStyle(fontSize: 14)),
                                ))
                            .toList(),
                        onChanged: (val) => setState(() => _selectedDifficulty = val!),
                        decoration: const InputDecoration(
                          hintText: 'Difficulty Level',
                          prefixIcon: Icon(Icons.bar_chart_rounded, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 28),
                Row(
                  children: [
                    Text(
                      'Lessons Modules (${_lessons.length})',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontFamily: 'Outfit',
                          ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _addLessonField,
                      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                      label: const TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)
                          .let((style) => Text('Add Lesson')),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // --- Dynamic Lessons List ---
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _lessons.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (_, index) {
                    final controllers = _lessons[index];
                    return _buildCard(
                      isDark,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 12,
                                backgroundColor: AppTheme.primaryStart,
                                child: Text(
                                  '${index + 1}',
                                  style: const TextStyle(
                                      fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Lesson Module Details',
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : Colors.black87,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                onPressed: () => _removeLessonField(index),
                              ),
                            ],
                          ),
                          const Divider(height: 20, color: Colors.white12),
                          TextFormField(
                            controller: controllers['title'],
                            decoration: const InputDecoration(
                              hintText: 'Lesson Title',
                              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty ? 'Lesson title is required' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: controllers['desc'],
                            maxLines: 2,
                            decoration: const InputDecoration(
                              hintText: 'Lesson Summary / Description',
                              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                            validator: (val) =>
                                val == null || val.trim().isEmpty ? 'Lesson description is required' : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: controllers['duration'],
                            decoration: const InputDecoration(
                              hintText: 'Duration (e.g. 15 mins)',
                              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 40),
                
                // Submit Button
                Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryGradient,
                    borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                  ),
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            'Publish Course',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(bool isDark, {required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.borderRadius),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

extension LetExtension<T> on T {
  R let<R>(R Function(T) block) => block(this);
}
