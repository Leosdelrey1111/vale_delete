import 'package:equatable/equatable.dart';

class UserSession extends Equatable {
  const UserSession({
    required this.token,
    required this.correo,
    required this.clienteId,
    required this.numCuenta,
    required this.sessionId,
    required this.plataforma,
    this.expiresAt,
  });

  final String token;
  final String correo;
  final int clienteId;
  final String numCuenta;
  final String sessionId;
  final String plataforma;
  final DateTime? expiresAt;

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);

  @override
  List<Object?> get props =>
      <Object?>[token, correo, clienteId, numCuenta, sessionId, plataforma, expiresAt];
}
