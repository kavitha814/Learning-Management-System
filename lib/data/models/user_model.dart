import 'package:isar/isar.dart';
import 'package:lms/domain/entities/user.dart';

part 'user_model.g.dart';

@collection
class UserModel {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String email;

  late String passwordHash;
  late String fullName;
  late DateTime joinedAt;
  late String role;

  UserEntity toEntity() {
    return UserEntity(
      id: id.toString(),
      email: email,
      fullName: fullName,
      joinedAt: joinedAt,
      role: role,
    );
  }
}
