import 'package:hive/hive.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/token_storage.dart';
import '../models/user_model.dart';

abstract class AuthLocalDataSource {
  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    required UserModel user,
  });
  Future<UserModel?> getCachedUser();
  Future<void> clearSession();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final TokenStorage tokenStorage;
  final Box<Map> userBox;
  static const _userKey = 'current_user';

  AuthLocalDataSourceImpl({required this.tokenStorage, required this.userBox});

  @override
  Future<void> saveSession({
    required String accessToken,
    String? refreshToken,
    required UserModel user,
  }) async {
    try {
      await tokenStorage.saveTokens(accessToken: accessToken, refreshToken: refreshToken);
      await userBox.put(_userKey, user.toJson());
    } catch (_) {
      throw CacheException(message: "Impossible d'enregistrer la session localement.");
    }
  }

  @override
  Future<UserModel?> getCachedUser() async {
    final raw = userBox.get(_userKey);
    if (raw == null) return null;
    return UserModel.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> clearSession() async {
    await tokenStorage.clear();
    await userBox.delete(_userKey);
  }
}
