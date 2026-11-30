/// Validadores de formulario (devuelven `null` si es válido, o el mensaje de error).
class Validators {
  const Validators._();

  static final RegExp _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _totp = RegExp(r'^\d{6}$');
  static final RegExp _backup = RegExp(r'^[A-Za-z0-9]{4}-[A-Za-z0-9]{4}$');
  static final RegExp _reference = RegExp(r'^[0-9A-Za-z\-]{6,30}$');
  static final RegExp _account = RegExp(r'^\d{10}$');
  static final RegExp _amount = RegExp(r'^\d{1,10}([.,]\d{1,2})?$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ingresa tu correo.';
    if (v.length > 254 || !_email.hasMatch(v)) return 'Correo no válido.';
    return null;
  }

  static String? requiredPassword(String? value) {
    if (value == null || value.isEmpty) return 'Ingresa tu contraseña.';
    return null;
  }

  /// TOTP de 6 dígitos o código de respaldo `XXXX-XXXX`.
  static String? otpOrBackup(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ingresa el código.';
    if (_totp.hasMatch(v) || _backup.hasMatch(v)) return null;
    return 'Usa el código de 6 dígitos o un código de respaldo (XXXX-XXXX).';
  }

  /// Normaliza el código: respaldo en mayúsculas, TOTP sin espacios.
  static String normalizeOtp(String value) {
    final v = value.trim().replaceAll(' ', '');
    return v.contains('-') ? v.toUpperCase() : v;
  }

  static String? accountNumber(String? value) {
    final v = value?.trim() ?? '';
    if (!_account.hasMatch(v)) return 'La cuenta debe tener 10 dígitos.';
    return null;
  }

  static String? reference(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ingresa el teléfono o referencia.';
    if (!_reference.hasMatch(v)) {
      return 'Entre 6 y 30 caracteres alfanuméricos (se permite "-").';
    }
    return null;
  }

  static String? pin(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Ingresa tu PIN.';
    if (v.length < 4 || v.length > 12 || v.contains(' ')) {
      return 'El PIN debe tener entre 4 y 12 caracteres sin espacios.';
    }
    return null;
  }

  /// Convierte texto a monto (acepta coma decimal). `null` si no es válido.
  static double? parseAmount(String? value) {
    final v = value?.trim() ?? '';
    if (!_amount.hasMatch(v)) return null;
    return double.tryParse(v.replaceAll(',', '.'));
  }

  static String? amount(String? value, {double? min, double? max}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ingresa el monto.';
    final parsed = parseAmount(v);
    if (parsed == null) return 'Monto no válido (máximo 2 decimales).';
    if (parsed < 0.01) return 'El monto debe ser mayor a cero.';
    if (min != null && min > 0 && parsed < min) {
      return 'El monto mínimo es ${min.toStringAsFixed(2)}.';
    }
    if (max != null && max > 0 && parsed > max) {
      return 'El monto máximo es ${max.toStringAsFixed(2)}.';
    }
    return null;
  }
}
