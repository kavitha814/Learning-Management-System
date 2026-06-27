import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lms/domain/entities/user.dart';
import 'package:lms/presentation/providers.dart';

// Auth state
enum AuthStatus { idle, loading, success, error }

class AuthState {
  final AuthStatus status;
  final UserEntity? user;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.idle,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserEntity? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this.ref) : super(const AuthState());

  final Ref ref;

  Future<bool> login(String email, String password) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final useCase = ref.read(loginUseCaseProvider);
      final user = await useCase(email, password);
      state = state.copyWith(status: AuthStatus.success, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> signUp(String email, String password, String fullName, {String role = 'student'}) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final useCase = ref.read(signUpUseCaseProvider);
      final user = await useCase(email, password, fullName, role: role);
      state = state.copyWith(status: AuthStatus.success, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<void> logout() async {
    final useCase = ref.read(logoutUseCaseProvider);
    await useCase();
    state = const AuthState();
  }

  void resetError() {
    state = state.copyWith(status: AuthStatus.idle, errorMessage: null);
  }

  void setError(String message) {
    state = state.copyWith(status: AuthStatus.error, errorMessage: message);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref),
);
