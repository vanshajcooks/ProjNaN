import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';

// Storage Provider
final tokenStorageProvider = Provider<ITokenStorage>((ref) {
  return SecureTokenStorage();
});

// API Client Provider
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  return ApiClient(
    customTokenStorage: storage,
    onUnauthorized: () {
      ref.read(authNotifierProvider.notifier).handleUnauthorized();
    },
  );
});

// Remote Data Source Provider
final authRemoteDataSourceProvider = Provider<IAuthRemoteDataSource>((ref) {
  final client = ref.watch(apiClientProvider);
  return AuthRemoteDataSource(apiClient: client);
});

// Repository Provider
final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  final remote = ref.watch(authRemoteDataSourceProvider);
  final storage = ref.watch(tokenStorageProvider);
  return AuthRepository(
    remoteDataSource: remote,
    tokenStorage: storage,
  );
});

// Auth Status Enum
enum AuthStatus {
  initial,
  authenticating,
  authenticated,
  unauthenticated,
  error,
}

// Auth State Class
class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
  });

  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
  bool get isLoading => status == AuthStatus.authenticating;
  bool get hasError => status == AuthStatus.error && errorMessage != null;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }
}

// Auth Notifier
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    return const AuthState(status: AuthStatus.initial);
  }

  Future<void> checkAuthStatus() async {
    final keepAuthenticated = state.isAuthenticated;
    if (!keepAuthenticated) {
      state = state.copyWith(status: AuthStatus.authenticating, errorMessage: null);
    }
    try {
      final repository = ref.read(authRepositoryProvider);
      final user = await repository.getCurrentUser();

      if (user != null) {
        state = AuthState(status: AuthStatus.authenticated, user: user);
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    } catch (e) {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(status: AuthStatus.authenticating, errorMessage: null);
    try {
      final repository = ref.read(authRepositoryProvider);
      final user = await repository.login(email: email, password: password);
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } catch (e) {
      final errorMsg = e is AuthException ? e.message : e.toString();
      state = AuthState(status: AuthStatus.error, errorMessage: errorMsg);
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String role,
    String? classCode,
    String? githubUsername,
  }) async {
    state = state.copyWith(status: AuthStatus.authenticating, errorMessage: null);
    try {
      final repository = ref.read(authRepositoryProvider);
      final user = await repository.register(
        name: name,
        username: username,
        email: email,
        password: password,
        role: role,
        classCode: classCode,
        githubUsername: githubUsername,
      );
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } catch (e) {
      final errorMsg = e is AuthException ? e.message : e.toString();
      state = AuthState(status: AuthStatus.error, errorMessage: errorMsg);
      return false;
    }
  }

  Future<void> logout() async {
    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.logout();
    } finally {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  void handleUnauthorized() {
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    if (state.hasError) {
      state = state.copyWith(status: AuthStatus.unauthenticated, errorMessage: null);
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    final repository = ref.read(authRepositoryProvider);
    return await repository.forgotPassword(email);
  }

  Future<Map<String, dynamic>> resendVerification() async {
    final repository = ref.read(authRepositoryProvider);
    return await repository.resendVerification();
  }

  Future<Map<String, dynamic>> verifyEmail(String token) async {
    final repository = ref.read(authRepositoryProvider);
    final res = await repository.verifyEmail(token);
    if (state.isAuthenticated) {
      await checkAuthStatus();
    }
    return res;
  }

  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    return await repository.resetPassword(token: token, newPassword: newPassword);
  }

  Future<UserModel> updateProfile({
    String? name,
    String? bio,
    String? githubUsername,
    String? avatar,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    final updated = await repository.updateProfile(
      name: name,
      bio: bio,
      githubUsername: githubUsername,
      avatar: avatar,
    );
    state = state.copyWith(status: AuthStatus.authenticated, user: updated);
    return updated;
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final repository = ref.read(authRepositoryProvider);
    return await repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}

final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(() {
  return AuthNotifier();
});
