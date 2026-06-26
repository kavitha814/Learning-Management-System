import 'package:isar/isar.dart';

part 'user_progress_model.g.dart';

@collection
class UserProgressModel {
  Id id = Isar.autoIncrement;

  @Index()
  late String userId;

  @Index()
  late String courseId;

  late List<String> completedLessonIds;
}
