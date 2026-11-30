import 'package:hasani_pay/domain/entities/login_challenge.dart';
import 'package:hasani_pay/domain/entities/user_session.dart';

/// Los métodos lanzan `Failure` ante cualquier error.
abstract class AuthRepository {
  Future<LoginChallenge> login({
    required String correo,
    required String password,
    bool forceLogout = false,
  });

  Future<UserSession> verifyTwoFactor({
    required String challengeId,
    required String code,
  });

  /// `true` si el servidor considera activa la sesión actual.
  Future<bool> isSessionActive();

  /// Sesión guardada y no expirada localmente, o `null`.
  Future<UserSession?> restoreSession();

  /// Cierra sesión. Con [remote] intenta avisar al servidor; siempre limpia lo local.
  Future<void> logout({bool remote = true});
}
