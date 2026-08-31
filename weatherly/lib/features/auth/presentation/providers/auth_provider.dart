import 'package:flutter/foundation.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/register_usecase.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final LogoutUseCase logoutUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;

  AuthProvider({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.logoutUseCase,
    required this.getCurrentUserUseCase,
  });

  AuthStatus status = AuthStatus.unknown;
  UserEntity? user;
  bool isLoading = false;
  String? errorMessage;

  Future<void> restoreSession() async {
    final cached = await getCurrentUserUseCase();
    user = cached;
    status = cached != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    final result = await loginUseCase(email: email, password: password);
    return _handleAuthResult(result);
  }

  Future<bool> register(String email, String password) async {
    _setLoading(true);
    final result = await registerUseCase(email: email, password: password);
    return _handleAuthResult(result);
  }

  bool _handleAuthResult(Result<UserEntity> result) {
    isLoading = false;
    if (result.isSuccess) {
      user = result.data;
      status = AuthStatus.authenticated;
      errorMessage = null;
      notifyListeners();
      return true;
    } else {
      errorMessage = result.failure?.message;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await logoutUseCase();
    user = null;
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void _setLoading(bool value) {
    isLoading = value;
    errorMessage = null;
    notifyListeners();
  }
}
