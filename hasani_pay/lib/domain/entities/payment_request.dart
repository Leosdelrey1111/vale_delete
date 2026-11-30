import 'package:equatable/equatable.dart';

/// Datos de una intención de pago. El [pin] vive solo en memoria y nunca se persiste.
class PaymentRequest extends Equatable {
  const PaymentRequest({
    required this.numCuenta,
    required this.clienteId,
    required this.idServicio,
    required this.idProducto,
    required this.precio,
    required this.telefonoReferencia,
    required this.distribuidor,
    required this.pin,
    this.bandera = '0',
  });

  final String numCuenta;
  final int clienteId;
  final int idServicio;
  final int idProducto;
  final double precio;
  final String telefonoReferencia;
  final int distribuidor;
  final String bandera;
  final String pin;

  /// El PIN se excluye a propósito de la igualdad y de cualquier representación.
  @override
  List<Object?> get props => <Object?>[
        numCuenta,
        clienteId,
        idServicio,
        idProducto,
        precio,
        telefonoReferencia,
        distribuidor,
        bandera,
      ];
}
