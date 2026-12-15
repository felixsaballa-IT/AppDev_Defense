import 'local_store.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthResult {
  const AuthResult({required this.user, required this.isOffline});
  final Map<String, Object?> user;
  final bool isOffline;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  Future<AuthResult> login(String email, String password) async {
    try {
      final user = await LocalStore.instance.login(email, password);
      return AuthResult(user: user, isOffline: true);
    } on LocalStoreException catch (error) {
      throw AuthException(error.message);
    }
  }

  Future<AuthResult> register({
    required String name,
    required String studentId,
    required String email,
    required String password,
  }) async {
    try {
      final user = await LocalStore.instance.register(
        name: name,
        studentId: studentId,
        email: email,
        password: password,
      );
      return AuthResult(user: user, isOffline: true);
    } on LocalStoreException catch (error) {
      throw AuthException(error.message);
    }
  }

  Future<AuthResult> offlineLogin(String email, String password) =>
      login(email, password);
}
