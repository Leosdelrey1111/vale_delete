/// Códigos de error del contrato REST (docs/API_CONTRACT.md).
class ApiCodes {
  const ApiCodes._();

  static const String sesionActiva = 'SESION_ACTIVA';
  static const String sesionInvalida = 'SESION_INVALIDA';
  static const String tokenExpirado = 'TOKEN_EXPIRADO';
  static const String credencialesInvalidas = 'CREDENCIALES_INVALIDAS';
  static const String otpInvalido = 'OTP_INVALIDO';
  static const String otpBloqueado = 'OTP_BLOQUEADO';
  static const String demasiadasSolicitudes = 'DEMASIADAS_SOLICITUDES';
  static const String validacion = 'VALIDACION';
  static const String noEncontrado = 'NO_ENCONTRADO';
  static const String errorInterno = 'ERROR_INTERNO';
  static const String desconocido = 'DESCONOCIDO';
}
