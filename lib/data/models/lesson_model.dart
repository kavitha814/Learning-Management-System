import 'package:isar/isar.dart';

part 'lesson_model.g.dart';

@embedded
class LessonModel {
  late String lessonId;
  late String title;
  late String description;
  late String duration;
  late String videoUrl;
}
