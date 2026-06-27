import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:lms/data/models/user_model.dart';
import 'package:lms/data/models/course_model.dart';
import 'package:lms/data/models/lesson_model.dart';
import 'package:lms/data/models/user_progress_model.dart';

class IsarDatasource {
  static IsarDatasource? _instance;
  late final Isar isar;

  IsarDatasource._(this.isar);

  static Future<IsarDatasource> getInstance() async {
    if (_instance == null) {
      final dir = await getApplicationDocumentsDirectory();
      final isarInstance = await Isar.open(
        [
          UserModelSchema,
          CourseModelSchema,
          UserProgressModelSchema,
        ],
        directory: dir.path,
      );
      _instance = IsarDatasource._(isarInstance);
    }
    return _instance!;
  }

  // Password hashing utility
  String hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  // Auth queries
  Future<UserModel?> getUserByEmail(String email) async {
    return await isar.userModels.filter().emailEqualTo(email).findFirst();
  }

  Future<UserModel?> getUserById(int id) async {
    return await isar.userModels.get(id);
  }

  Future<UserModel> createUser(String email, String password, String fullName, {String role = 'student'}) async {
    final hashedPassword = hashPassword(password);
    final newUser = UserModel()
      ..email = email
      ..passwordHash = hashedPassword
      ..fullName = fullName
      ..joinedAt = DateTime.now()
      ..role = role;

    await isar.writeTxn(() async {
      await isar.userModels.put(newUser);
    });
    
    return newUser;
  }

  // Pre-populate seed users and sample progress
  Future<void> prepopulateUsers() async {
    final count = await isar.userModels.count();
    if (count > 0) return; // Already populated

    // Create a student 1
    final student1 = UserModel()
      ..email = 'student@learnhub.com'
      ..passwordHash = hashPassword('student123')
      ..fullName = 'Kavitha Ramesh'
      ..joinedAt = DateTime.now().subtract(const Duration(days: 5))
      ..role = 'student';

    // Create a student 2
    final student2 = UserModel()
      ..email = 'student2@learnhub.com'
      ..passwordHash = hashPassword('student123')
      ..fullName = 'Arun Kumar'
      ..joinedAt = DateTime.now().subtract(const Duration(days: 3))
      ..role = 'student';

    // Create an admin (teacher)
    final admin = UserModel()
      ..email = 'teacher@learnhub.com'
      ..passwordHash = hashPassword('teacher123')
      ..fullName = 'Dr. Rajesh Kumar'
      ..joinedAt = DateTime.now().subtract(const Duration(days: 10))
      ..role = 'admin';

    await isar.writeTxn(() async {
      await isar.userModels.putAll([student1, student2, admin]);
    });

    // Create progress records for student1
    final progress1 = UserProgressModel()
      ..userId = student1.id.toString()
      ..courseId = 'course_001'
      ..completedLessonIds = ['lesson_101', 'lesson_102'];

    final progress2 = UserProgressModel()
      ..userId = student1.id.toString()
      ..courseId = 'course_002'
      ..completedLessonIds = ['lesson_201'];

    // Create progress records for student2
    final progress3 = UserProgressModel()
      ..userId = student2.id.toString()
      ..courseId = 'course_001'
      ..completedLessonIds = ['lesson_101', 'lesson_102', 'lesson_103', 'lesson_104'];

    final progress4 = UserProgressModel()
      ..userId = student2.id.toString()
      ..courseId = 'course_003'
      ..completedLessonIds = ['lesson_301'];

    await isar.writeTxn(() async {
      await isar.userProgressModels.putAll([progress1, progress2, progress3, progress4]);
    });
  }

  // Admin Tracking helper queries
  Future<List<UserModel>> getStudents() async {
    return await isar.userModels.filter().roleEqualTo('student').findAll();
  }

  Future<List<UserProgressModel>> getAllProgress() async {
    return await isar.userProgressModels.where().findAll();
  }

  Future<List<UserProgressModel>> getProgressForUser(String userId) async {
    return await isar.userProgressModels.filter().userIdEqualTo(userId).findAll();
  }

  // Course queries
  Future<List<CourseModel>> getCourses() async {
    return await isar.courseModels.where().findAll();
  }

  Future<CourseModel?> getCourseByCourseId(String courseId) async {
    return await isar.courseModels.filter().courseIdEqualTo(courseId).findFirst();
  }

  // User Course Progress queries
  Future<UserProgressModel> getProgress(String userId, String courseId) async {
    var progress = await isar.userProgressModels
        .filter()
        .userIdEqualTo(userId)
        .courseIdEqualTo(courseId)
        .findFirst();

    if (progress == null) {
      progress = UserProgressModel()
        ..userId = userId
        ..courseId = courseId
        ..completedLessonIds = [];

      await isar.writeTxn(() async {
        await isar.userProgressModels.put(progress!);
      });
    }
    return progress;
  }

  Future<void> saveProgress(UserProgressModel progress) async {
    await isar.writeTxn(() async {
      await isar.userProgressModels.put(progress);
    });
  }

  Future<void> saveCourse(CourseModel course) async {
    await isar.writeTxn(() async {
      await isar.courseModels.put(course);
    });
  }

  // Prepopulation
  Future<void> prepopulateCourses(String jsonAssetString) async {
    final count = await isar.courseModels.count();
    if (count > 0) return; // Already populated

    final List<dynamic> decoded = json.decode(jsonAssetString);
    final List<CourseModel> coursesToInsert = [];

    for (final item in decoded) {
      final List<dynamic> lessonsList = item['lessons'] ?? [];
      final List<LessonModel> lessons = lessonsList.map((l) {
        return LessonModel()
          ..lessonId = l['id'] ?? ''
          ..title = l['title'] ?? ''
          ..description = l['description'] ?? ''
          ..duration = l['duration'] ?? ''
          ..videoUrl = l['videoUrl'] ?? '';
      }).toList();

      final course = CourseModel()
        ..courseId = item['id'] ?? ''
        ..title = item['title'] ?? ''
        ..description = item['description'] ?? ''
        ..instructor = item['instructor'] ?? ''
        ..category = item['category'] ?? ''
        ..difficulty = item['difficulty'] ?? ''
        ..duration = item['duration'] ?? ''
        ..lessons = lessons;

      coursesToInsert.add(course);
    }

    await isar.writeTxn(() async {
      await isar.courseModels.putAll(coursesToInsert);
    });
  }
}
