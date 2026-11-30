import 'package:equatable/equatable.dart';
import 'package:hasani_pay/core/errors/error_codes.dart';
import 'package:hasani_pay/core/errors/exceptions.dart';

/// Error de dominio. Las capas superiores (usecases/cubits) solo conocen `Failure`.
/// Los repositorios lanzan (`throw`) un `Failure`.
abstract class Failure extends Equatable implements Exception {
  const Failure(this.message);

  /// Mensaje seguro para mostrar al usuario.
  final String message;

  @override
  List<Object?> get props => <Object?>[message];

  /// Convierte cualquier error en un [Failure].
  factory Failure.from(Object error) {
    if (error is Failure) return error;
    if (error is ServerException) {
      final isSession = error.statusCode == 401 &&
          (error.code == ApiCodes.sesionInvalida || error.code == ApiCodes.tokenExpirado);
      if (isSession) {
        return SessionFailure(error.message, code: error.code);
      }
      return ServerFailure(
        error.message,
        code: error.code,
        statusCode: error.statusCode,
        details: error.details,
      );
    }
    if (error is ConnectionException) return NetworkFailure(error.message);
    if (error is RequestTimeoutException) return TimeoutFailure(error.message);
    if (error is InvalidResponseException) return InvalidResponseFailure(error.message);
    return const UnknownFailure();
  }
}

class ServerFailure extends Failure {
  const ServerFailure(
    super.message, {
    required this.code,
    this.statusCode,
    this.details = const <String, dynamic>{},
  });

  final String code;
  final int? statusCode;
  final Map<String, dynamic> details;

  bool get isSessionActive => code == ApiCodes.sesionActiva;
  bool get isServerSide => (statusCode ?? 0) >= 500;

  @override
  List<Object?> get props => <Object?>[message, code, statusCode, details];
}

/// 401 SESION_INVALIDA o TOKEN_EXPIRADO.
class SessionFailure extends Failure {
  const SessionFailure(super.message, {required this.code});

  final String code;

  @override
  List<Object?> get props => <Object?>[message, code];
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'No hay conexión con el servidor. Revisa tu red e intenta de nuevo.',
  ]);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure([super.message = 'El servidor tardó demasiado en responder.']);
}

class InvalidResponseFailure extends Failure {
  const InvalidResponseFailure([super.message = 'Respuesta inválida del servidor.']);
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'Ocurrió un error inesperado. Intenta de nuevo.']);
}
