import 'package:equatable/equatable.dart';

class Product extends Equatable {
  const Product({
    required this.idProducto,
    required this.idServicio,
    required this.codigo,
    required this.descripcion,
    required this.categoria,
    this.montoMinimo,
    this.montoMaximo,
    this.comision,
    this.activo = true,
  });

  final int idProducto;
  final int idServicio;
  final String codigo;
  final String descripcion;
  final String categoria;
  final double? montoMinimo;
  final double? montoMaximo;
  final double? comision;
  final bool activo;

  @override
  List<Object?> get props => <Object?>[
        idProducto,
        idServicio,
        codigo,
        descripcion,
        categoria,
        montoMinimo,
        montoMaximo,
        comision,
        activo,
      ];
}
