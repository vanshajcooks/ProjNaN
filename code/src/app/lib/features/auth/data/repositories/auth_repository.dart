import '../../../../core/storage/token_storage.dart';
import '../datasources/auth_remote_data_source.dart';
import '../models/user_model.dart';

abstract class IAuthRepository {
  Future<UserModel> login({required String email, required String password});
  Future<UserModel> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String role,
    String? classCode,
    String? githubUsername,
  });
  Future<UserModel?> getCurrentUser();
  Future<void> logout();
  Future<bool> hasSavedToken();
  Future<Map<String, dynamic>> forgotPassword(String email);
  Future<Map<String, dynamic>> resendVerification();
  Future<Map<String, dynamic>> verifyEmail(String token);
  Future<Map<String, dynamic>> resetPassword({required String token, required String newPassword});
  Future<UserModel> updateProfile({
    String? name,
    String? bio,
    String? githubUsername,
    String? avatar,
  });
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

class AuthRepository implements IAuthRepository {
  final IAuthRemoteDataSource remoteDataSource;
  final ITokenStorage tokenStorage;

  AuthRepository({
    required this.remoteDataSource,
    required this.tokenStorage,
  });

  @override
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final result = await remoteDataSource.login(
      email: email,
      password: password,
    );
    await tokenStorage.saveToken(result.token);
    return result.user;
  }

  @override
  Future<UserModel> register({
    required String name,
    required String username,
    required String email,
    required String password,
    required String role,
    String? classCode,
    String? githubUsername,
  }) async {
    final result = await remoteDataSource.register(
      name: name,
      username: username,
      email: email,
      password: password,
      role: role,
      classCode: classCode,
      githubUsername: githubUsername,
    );
    await tokenStorage.saveToken(result.token);
    return result.user;
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final hasToken = await tokenStorage.hasToken();
    if (!hasToken) return null;

    try {
      return await remoteDataSource.getCurrentUser();
    } catch (_) {
      await tokenStorage.deleteToken();
      return null;
    }
  }

  @override
  Future<void> logout() async {
    await remoteDataSource.logout();
    await tokenStorage.deleteToken();
  }

  @override
  Future<bool> hasSavedToken() async {
    return await tokenStorage.hasToken();
  }

  @override
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    return await remoteDataSource.forgotPassword(email);
  }

  @override
  Future<Map<String, dynamic>> resendVerification() async {
    return await remoteDataSource.resendVerification();
  }

  @override
  Future<Map<String, dynamic>> verifyEmail(String token) async {
    return await remoteDataSource.verifyEmail(token);
  }

  @override
  Future<Map<String, dynamic>> resetPassword({required String token, required String newPassword}) async {
    return await remoteDataSource.resetPassword(token: token, newPassword: newPassword);
  }

  @override
  Future<UserModel> updateProfile({
    String? name,
    String? bio,
    String? githubUsername,
    String? avatar,
  }) async {
    return await remoteDataSource.updateProfile(
      name: name,
      bio: bio,
      githubUsername: githubUsername,
      avatar: avatar,
    );
  }

  @override
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return await remoteDataSource.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
  }
}
