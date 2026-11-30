/// Excepciones de la capa de datos/red. Se transforman en `Failure` en los repositorios.
abstract class AppException implements Exception {
  const AppException(this.message);

  /// Mensaje seguro para el usuario.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// El servidor respondió con un error HTTP.
class ServerException extends AppException {
  const ServerException(
    super.message, {
    required this.code,
    this.statusCode,
    this.details = const <String, dynamic>{},
  });

  final String code;
  final int? statusCode;
  final Map<String, dynamic> details;
}

/// Sin conectividad / no se pudo establecer la conexión.
class ConnectionException extends AppException {
  const ConnectionException([
    super.message = 'No hay conexión con el servidor. Revisa tu red e intenta de nuevo.',
  ]);
}

/// Tiempo de espera agotado (resultado de la operación desconocido).
class RequestTimeoutException extends AppException {
  const RequestTimeoutException([
    super.message = 'El servidor tardó demasiado en responder.',
  ]);
}

/// Respuesta con formato inesperado.
class InvalidResponseException extends AppException {
  const InvalidResponseException([
    super.message = 'Respuesta inválida del servidor.',
  ]);
}

/// Cualquier otro error no clasificado.
class UnknownAppException extends AppException {
  const UnknownAppException([
    super.message = 'Ocurrió un error inesperado. Intenta de nuevo.',
  ]);
}
