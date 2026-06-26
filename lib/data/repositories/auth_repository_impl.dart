import 'package:lms/core/utils/secure_storage_helper.dart';
import 'package:lms/data/datasources/isar_datasource.dart';
import 'package:lms/data/models/user_model.dart';
import 'package:lms/domain/entities/user.dart';
import 'package:lms/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final IsarDatasource dataSource;
  UserEntity? _currentUser;

  AuthRepositoryImpl(this.dataSource);

  @override
  Future<UserEntity> signUp(String email, String password, String fullName) async {
    final existingUser = await dataSource.getUserByEmail(email);
    if (existingUser != null) {
      throw Exception('An account with this email already exists.');
    }

    final newUser = await dataSource.createUser(email, password, fullName);
    
    // Auto login
    final userEntity = newUser.toEntity();
    _currentUser = userEntity;
    
    // Save session
    await SecureStorageHelper.saveUserId(newUser.id.toString());
    await SecureStorageHelper.saveSessionToken('session_${newUser.id}_${DateTime.now().millisecondsSinceEpoch}');
    
    return userEntity;
  }

  @override
  Future<UserEntity> login(String email, String password) async {
    final userModel = await dataSource.getUserByEmail(email);
    if (userModel == null) {
      throw Exception('Invalid email or password.');
    }

    final hashedInput = dataSource.hashPassword(password);
    if (userModel.passwordHash != hashedInput) {
      throw Exception('Invalid email or password.');
    }

    final userEntity = userModel.toEntity();
    _currentUser = userEntity;

    // Save session
    await SecureStorageHelper.saveUserId(userModel.id.toString());
    await SecureStorageHelper.saveSessionToken('session_${userModel.id}_${DateTime.now().millisecondsSinceEpoch}');

    return userEntity;
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
    await SecureStorageHelper.clearAuthData();
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    if (_currentUser != null) {
      return _currentUser;
    }
    
    final userIdStr = await SecureStorageHelper.getUserId();
    if (userIdStr != null) {
      final userId = int.tryParse(userIdStr);
      if (userId != null) {
        final userModel = await dataSource.getUserById(userId);
        if (userModel != null) {
          _currentUser = userModel.toEntity();
          return _currentUser;
        }
      }
    }
    return null;
  }

  @override
  Future<bool> checkSession() async {
    final hasSession = await SecureStorageHelper.hasActiveSession();
    if (!hasSession) return false;

    final user = await getCurrentUser();
    return user != null;
  }
}
