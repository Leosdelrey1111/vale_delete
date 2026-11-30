import 'package:hasani_pay/core/errors/failures.dart';
import 'package:hasani_pay/core/utils/validators.dart';
import 'package:hasani_pay/domain/entities/login_challenge.dart';
import 'package:hasani_pay/domain/entities/user_session.dart';
import 'package:hasani_pay/domain/repositories/auth_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repository);
  final AuthRepository _repository;

  Future<LoginChallenge> call({
    required String correo,
    required String password,
    bool forceLogout = false,
  }) {
    if (Validators.email(correo) != null || password.isEmpty) {
      throw const ValidationFailure('Correo o contraseña no válidos.');
    }
    return _repository.login(
      correo: correo.trim(),
      password: password,
      forceLogout: forceLogout,
    );
  }
}

class VerifyTwoFactorUseCase {
  const VerifyTwoFactorUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserSession> call({required String challengeId, required String code}) {
    if (Validators.otpOrBackup(code) != null) {
      throw const ValidationFailure('Código no válido.');
    }
    return _repository.verifyTwoFactor(
      challengeId: challengeId,
      code: Validators.normalizeOtp(code),
    );
  }
}

class CheckSessionStatusUseCase {
  const CheckSessionStatusUseCase(this._repository);
  final AuthRepository _repository;

  Future<bool> call() => _repository.isSessionActive();
}

class RestoreSessionUseCase {
  const RestoreSessionUseCase(this._repository);
  final AuthRepository _repository;

  Future<UserSession?> call() => _repository.restoreSession();
}

class LogoutUseCase {
  const LogoutUseCase(this._repository);
  final AuthRepository _repository;

  Future<void> call({bool remote = true}) => _repository.logout(remote: remote);
}
