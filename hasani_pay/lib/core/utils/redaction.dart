final RegExp _bearer = RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false);
final RegExp _sensitiveKv = RegExp(
  r'''("?)(password|pin|codigoOtp|token|secretoBase32|otpauthUri|codigosRespaldo|authorization)\1\s*[:=]\s*("[^"]*"|[^,&\s}]+)''',
  caseSensitive: false,
);

/// Enmascara tokens, contraseñas, PIN, OTP y secretos en cualquier texto de log.
String redactSensitive(String input) {
  final withoutBearer = input.replaceAll(_bearer, 'Bearer ***');
  return withoutBearer.replaceAllMapped(
    _sensitiveKv,
    (Match m) => '${m[2]}=***',
  );
}
