import 'package:flutter/foundation.dart';

enum AppEnvironment { dev, prod }

const String _apiBaseUrlDefine = String.fromEnvironment('API_BASE_URL');
const String _envDefine = String.fromEnvironment('ENV', defaultValue: 'dev');

/// Configuración inmutable resuelta al arranque.
///
/// Se alimenta con `--dart-define API_BASE_URL=...` y `--dart-define ENV=dev|prod`
/// (o `--dart-define-from-file`). Nunca se hardcodea la URL en widgets.
class AppConfig {
  const AppConfig({
    required this.baseUrl,
    required this.environment,
    this.connectTimeout = const Duration(seconds: 10),
    this.receiveTimeout = const Duration(seconds: 20),
    this.sessionCheckInterval = const Duration(seconds: 60),
  });

  final String baseUrl;
  final AppEnvironment environment;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sessionCheckInterval;

  bool get isProd => environment == AppEnvironment.prod;
  bool get enableLogging => !isProd;

  /// Lee los `--dart-define` del build.
  factory AppConfig.fromEnvironment() =>
      AppConfig.resolve(apiBaseUrl: _apiBaseUrlDefine, env: _envDefine);

  /// Resuelve la configuración. Separado de [fromEnvironment] para poder probarlo.
  ///
  /// - Si `apiBaseUrl` viene vacío en `dev`: Android emulador => `http://10.0.2.2:8088`,
  ///   resto => `http://localhost:8088`.
  /// - En `prod` la URL es obligatoria y debe ser HTTPS.
  factory AppConfig.resolve({
    required String apiBaseUrl,
    required String env,
    TargetPlatform? platform,
    bool? isWeb,
  }) {
    final environment =
        env.trim().toLowerCase() == 'prod' ? AppEnvironment.prod : AppEnvironment.dev;
    var url = apiBaseUrl.trim();
    if (url.isEmpty) {
      if (environment == AppEnvironment.prod) {
        throw StateError('API_BASE_URL es obligatoria cuando ENV=prod.');
      }
      final web = isWeb ?? kIsWeb;
      final target = platform ?? defaultTargetPlatform;
      url = (!web && target == TargetPlatform.android)
          ? 'http://10.0.2.2:8088'
          : 'http://localhost:8088';
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (environment == AppEnvironment.prod && !url.startsWith('https://')) {
      throw StateError('En producción API_BASE_URL debe usar HTTPS.');
    }
    return AppConfig(baseUrl: url, environment: environment);
  }
}
