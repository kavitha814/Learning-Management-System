import 'package:lms/domain/entities/user.dart';

abstract class AuthRepository {
  Future<UserEntity> signUp(String email, String password, String fullName, {String role = 'student'});
  Future<UserEntity> login(String email, String password);
  Future<void> logout();
  Future<UserEntity?> getCurrentUser();
  Future<bool> checkSession();
}
