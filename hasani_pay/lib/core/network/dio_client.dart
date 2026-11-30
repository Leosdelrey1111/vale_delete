import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hasani_pay/core/config/app_config.dart';
import 'package:hasani_pay/core/errors/error_codes.dart';
import 'package:hasani_pay/core/errors/exceptions.dart';
import 'package:hasani_pay/core/network/error_mapper.dart';
import 'package:hasani_pay/core/network/session_events.dart';
import 'package:hasani_pay/core/utils/redaction.dart';

/// Clave de `RequestOptions.extra` para endpoints públicos (login, 2FA).
const String kSkipAuth = 'skipAuth';
const String _kStartedAt = '_startedAtMs';

typedef TokenProvider = Future<String?> Function();

/// Construye el cliente HTTP único de la app.
Dio createDio({
  required AppConfig config,
  required TokenProvider tokenProvider,
  required SessionEvents sessionEvents,
  void Function(String message)? logSink,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: <String, dynamic>{'Accept': 'application/json'},
    ),
  );
  dio.interceptors.addAll(<Interceptor>[
    RedactedLogInterceptor(enabled: config.enableLogging, sink: logSink),
    AuthHeaderInterceptor(tokenProvider),
    ResponseValidatorInterceptor(),
    ApiErrorInterceptor(sessionEvents),
  ]);
  return dio;
}

/// Añade `Authorization: Bearer` salvo en peticiones marcadas con [kSkipAuth].
class AuthHeaderInterceptor extends Interceptor {
  AuthHeaderInterceptor(this._tokenProvider);

  final TokenProvider _tokenProvider;

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (options.extra[kSkipAuth] != true) {
      final token = await _tokenProvider();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }
}

/// Rechaza respuestas 2xx cuyo cuerpo no es JSON (objeto/lista) ni vacío.
class ResponseValidatorInterceptor extends Interceptor {
  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final data = response.data;
    final valid = data == null ||
        data is Map<dynamic, dynamic> ||
        data is List<dynamic> ||
        (data is String && data.isEmpty);
    if (valid) {
      handler.next(response);
    } else {
      handler.reject(
        DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.unknown,
          error: const InvalidResponseException(),
        ),
      );
    }
  }
}

/// Mapea errores a [AppException] y emite evento si la sesión ya no es válida.
class ApiErrorInterceptor extends Interceptor {
  ApiErrorInterceptor(this._events);

  final SessionEvents _events;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final mapped = mapDioException(err);
    final wasAuthenticated = err.requestOptions.extra[kSkipAuth] != true;
    if (wasAuthenticated && mapped is ServerException && mapped.statusCode == 401) {
      if (mapped.code == ApiCodes.tokenExpirado) {
        _events.notifyExpired(SessionExpiredReason.expired);
      } else if (mapped.code == ApiCodes.sesionInvalida) {
        _events.notifyExpired(SessionExpiredReason.invalidated);
      }
    }
    handler.next(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: mapped,
        message: mapped.message,
        stackTrace: err.stackTrace,
      ),
    );
  }
}

/// Log mínimo (método, ruta sin query, estado, duración). Nunca cabeceras ni cuerpos.
class RedactedLogInterceptor extends Interceptor {
  RedactedLogInterceptor({required this.enabled, void Function(String message)? sink})
      : _sink = sink ?? _defaultSink;

  final bool enabled;
  final void Function(String message) _sink;

  static void _defaultSink(String message) => debugPrint(message);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_kStartedAt] = DateTime.now().millisecondsSinceEpoch;
    if (enabled) _sink(redactSensitive('→ ${options.method} ${options.path}'));
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    if (enabled) {
      _sink(redactSensitive(
        '← ${response.statusCode} ${response.requestOptions.path} (${_elapsed(response.requestOptions)})',
      ));
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (enabled) {
      _sink(redactSensitive(
        '✗ ${err.response?.statusCode ?? err.type.name} ${err.requestOptions.path} (${_elapsed(err.requestOptions)})',
      ));
    }
    handler.next(err);
  }

  String _elapsed(RequestOptions options) {
    final started = options.extra[_kStartedAt];
    if (started is int) {
      return '${DateTime.now().millisecondsSinceEpoch - started}ms';
    }
    return '?ms';
  }
}
