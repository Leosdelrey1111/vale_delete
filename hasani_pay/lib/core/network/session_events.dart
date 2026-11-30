import 'dart:async';

/// Motivo por el que la sesión local dejó de ser válida.
enum SessionExpiredReason {
  /// 401 SESION_INVALIDA: otra sesión la reemplazó.
  invalidated,

  /// 401 TOKEN_EXPIRADO.
  expired,
}

/// Bus de eventos de sesión: el interceptor de red notifica; `AuthCubit` reacciona.
class SessionEvents {
  final StreamController<SessionExpiredReason> _controller =
      StreamController<SessionExpiredReason>.broadcast();

  Stream<SessionExpiredReason> get stream => _controller.stream;

  void notifyExpired(SessionExpiredReason reason) {
    if (!_controller.isClosed) _controller.add(reason);
  }

  Future<void> dispose() => _controller.close();
}
