import 'package:equatable/equatable.dart';

/// Resultado del paso 1 de login (credenciales correctas, falta 2FA).
class LoginChallenge extends Equatable {
  const LoginChallenge({
    required this.challengeId,
    required this.requiresEnrollment,
    this.otpauthUri,
    this.secretBase32,
    this.backupCodes = const <String>[],
    this.message = '',
  });

  final String challengeId;
  final bool requiresEnrollment;
  final String? otpauthUri;
  final String? secretBase32;
  final List<String> backupCodes;
  final String message;

  /// Hay material de enrolamiento TOTP que mostrar (solo se entrega una vez).
  bool get hasEnrollmentData => requiresEnrollment && (secretBase32 != null || otpauthUri != null);

  @override
  List<Object?> get props =>
      <Object?>[challengeId, requiresEnrollment, otpauthUri, secretBase32, backupCodes, message];
}
