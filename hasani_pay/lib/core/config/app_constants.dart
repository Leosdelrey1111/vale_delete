/// Constantes de negocio (no secretos).
class AppConstants {
  const AppConstants._();

  /// Plataforma que identifica a este cliente ante el backend.
  static const String platform = 'MOBILE';

  /// El catálogo de GestoPago no expone `idServicio`; se usa este valor por defecto.
  static const int defaultIdServicio = 101;

  /// Distribuidor por defecto requerido por `PagoServicioRequest`.
  static const int defaultDistribuidor = 1001;

  static const int historyPageSize = 20;
  static const int catalogPageSize = 20;
}
