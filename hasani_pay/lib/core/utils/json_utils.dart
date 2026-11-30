import 'package:hasani_pay/core/errors/exceptions.dart';

/// Validación estricta de respuestas JSON: lanza [InvalidResponseException].
Map<String, dynamic> asJsonMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map<dynamic, dynamic>) {
    return value.map<String, dynamic>(
      (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
    );
  }
  throw const InvalidResponseException();
}

List<dynamic> asJsonList(Object? value) {
  if (value is List<dynamic>) return value;
  throw const InvalidResponseException();
}

String reqString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw InvalidResponseException('Respuesta inválida del servidor (falta "$key").');
}

String? optString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is String) return value;
  if (value is num || value is bool) return value.toString();
  return null;
}

int? optInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

int reqInt(Map<String, dynamic> json, String key) {
  final value = optInt(json, key);
  if (value != null) return value;
  throw InvalidResponseException('Respuesta inválida del servidor (falta "$key").');
}

double? optDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

bool? optBool(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is bool) return value;
  return null;
}

DateTime? optDate(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return DateTime.tryParse(value);
  return null;
}
