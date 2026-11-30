import 'package:equatable/equatable.dart';

enum PaymentStatus {
  exitosa,
  rechazada,
  pendiente,
  pendienteConciliacion,
  desconocido;

  static PaymentStatus fromWire(String? value) {
    switch (value?.trim().toUpperCase()) {
      case 'EXITOSA':
        return PaymentStatus.exitosa;
      case 'RECHAZADA':
        return PaymentStatus.rechazada;
      case 'PENDIENTE':
        return PaymentStatus.pendiente;
      case 'PENDIENTE_CONCILIACION':
        return PaymentStatus.pendienteConciliacion;
      default:
        return PaymentStatus.desconocido;
    }
  }

  /// Resultado no definitivo: nunca se debe reenviar el pago como "nuevo".
  bool get isUnresolved =>
      this == PaymentStatus.pendiente ||
      this == PaymentStatus.pendienteConciliacion ||
      this == PaymentStatus.desconocido;
}

class Payment extends Equatable {
  const Payment({
    required this.status,
    required this.mensaje,
    this.idTransaccion,
    this.exitoso,
    this.codigo,
    this.folioTransaccion,
    this.numeroCuenta,
    this.precioPagado,
    this.saldoAnterior,
    this.saldoRestante,
    this.telefonoReferencia,
    this.fechaHora,
    this.productoDescripcion,
  });

  final int? idTransaccion;
  final bool? exitoso;
  final PaymentStatus status;
  final int? codigo;
  final String mensaje;
  final String? folioTransaccion;
  final String? numeroCuenta;
  final double? precioPagado;
  final double? saldoAnterior;
  final double? saldoRestante;
  final String? telefonoReferencia;
  final DateTime? fechaHora;
  final String? productoDescripcion;

  @override
  List<Object?> get props => <Object?>[
        idTransaccion,
        exitoso,
        status,
        codigo,
        mensaje,
        folioTransaccion,
        numeroCuenta,
        precioPagado,
        saldoAnterior,
        saldoRestante,
        telefonoReferencia,
        fechaHora,
        productoDescripcion,
      ];
}
