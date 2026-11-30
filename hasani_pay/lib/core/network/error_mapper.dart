import 'package:dio/dio.dart';
import 'package:hasani_pay/core/errors/error_codes.dart';
import 'package:hasani_pay/core/errors/exceptions.dart';

/// Convierte un [DioException] en una [AppException] segura (sin datos sensibles).
AppException mapDioException(DioException e) {
  final inner = e.error;
  if (inner is AppException) return inner;

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return const RequestTimeoutException();
    case DioExceptionType.connectionError:
      return const ConnectionException();
    case DioExceptionType.badCertificate:
      return const ConnectionException('No se pudo verificar la conexión segura con el servidor.');
    case DioExceptionType.cancel:
      return const UnknownAppException('La operación fue cancelada.');
    case DioExceptionType.badResponse:
      return _fromResponse(e.response);
    case DioExceptionType.unknown:
      return const ConnectionException();
    default:
      return const ConnectionException();
  }
}

ServerException _fromResponse(Response<dynamic>? response) {
  final status = response?.statusCode;
  final data = response?.data;
  String? code;
  String? message;
  var details = const <String, dynamic>{};

  if (data is Map<dynamic, dynamic>) {
    final c = data['codigo'];
    final m = data['mensaje'];
    final d = data['detalles'];
    if (c is String && c.isNotEmpty) code = c;
    if (m is String && m.isNotEmpty) {
      message = m.length > 300 ? m.substring(0, 300) : m;
    }
    if (d is Map<dynamic, dynamic>) {
      details = d.map<String, dynamic>(
        (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
      );
    }
  }

  code ??= (status != null && status >= 500) ? ApiCodes.errorInterno : ApiCodes.desconocido;
  message ??= _defaultMessage(status);
  return ServerException(message, code: code, statusCode: status, details: details);
}

String _defaultMessage(int? status) {
  switch (status) {
    case 400:
      return 'Solicitud inválida.';
    case 401:
      return 'No autorizado.';
    case 403:
      return 'No tienes permiso para realizar esta operación.';
    case 404:
      return 'Recurso no encontrado.';
    case 409:
      return 'Conflicto con el estado actual.';
    case 423:
      return 'Acceso bloqueado temporalmente.';
    case 429:
      return 'Demasiadas solicitudes. Espera un momento e intenta de nuevo.';
    default:
      return (status != null && status >= 500)
          ? 'Error del servidor. Intenta más tarde.'
          : 'No se pudo completar la operación.';
  }
}

/// Ejecuta [action] traduciendo errores de red/parseo a [AppException].
Future<T> guardApi<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on DioException catch (e) {
    throw mapDioException(e);
  } on AppException {
    rethrow;
  } on FormatException {
    throw const InvalidResponseException();
  } on TypeError {
    throw const InvalidResponseException();
  }
}
