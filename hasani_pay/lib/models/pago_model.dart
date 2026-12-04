import 'dart:convert';

class LoginChallengeModel {
  final bool requiere2fa;
  final String challengeId;
  final String? mensaje;
  final String correo;
  final int? clienteId;
  final String? plataforma;

  LoginChallengeModel({
    required this.requiere2fa,
    required this.challengeId,
    this.mensaje,
    required this.correo,
    this.clienteId,
    this.plataforma,
  });

  factory LoginChallengeModel.fromJson(Map<String, dynamic> json) {
    return LoginChallengeModel(
      requiere2fa: json['requiere2fa'] as bool? ?? true,
      challengeId: json['challengeId'] as String? ?? '',
      mensaje: json['mensaje'] as String?,
      correo: json['correo'] as String? ?? '',
      clienteId: json['clienteId'] as int?,
      plataforma: json['plataforma'] as String?,
    );
  }
}

class UserSessionModel {
  final String token;
  final String correo;
  final int clienteId;
  final String numCuenta;
  final double saldo;
  final String rol;
  final String? pinSeguridad;
  final String sessionId;
  final String nombreTitular;

  UserSessionModel({
    required this.token,
    required this.correo,
    required this.clienteId,
    required this.numCuenta,
    required this.saldo,
    required this.rol,
    this.pinSeguridad,
    required this.sessionId,
    this.nombreTitular = 'Valeria Guadalupe Calvillo Mendoza',
  });

  factory UserSessionModel.fromJson(Map<String, dynamic> json) {
    String nombre = 'Valeria Guadalupe Calvillo Mendoza';
    if (json['nombreTitular'] != null && json['nombreTitular'].toString().trim().isNotEmpty) {
      nombre = json['nombreTitular'].toString().trim();
    } else if (json['nombre'] != null) {
      nombre = '${json['nombre']} ${json['apellidoPaterno'] ?? ''}'.trim();
    }
    String rawCuenta = '0075875798';
    if (json['numCuenta'] != null && json['numCuenta'].toString().trim().isNotEmpty) {
      rawCuenta = json['numCuenta'].toString().trim();
    } else if (json['numeroCuenta'] != null && json['numeroCuenta'].toString().trim().isNotEmpty) {
      rawCuenta = json['numeroCuenta'].toString().trim();
    } else if (json['cuenta'] != null && json['cuenta'].toString().trim().isNotEmpty) {
      rawCuenta = json['cuenta'].toString().trim();
    }
    return UserSessionModel(
      token: json['token'] as String? ?? '',
      correo: json['correo'] as String? ?? '',
      clienteId: (json['clienteId'] != null && (json['clienteId'] as num) > 0) ? (json['clienteId'] as num).toInt() : 1004,
      numCuenta: rawCuenta,
      saldo: (json['saldo'] != null) ? (json['saldo'] as num).toDouble() : 5000.0,
      rol: json['rol'] as String? ?? 'ADMIN',
      pinSeguridad: json['pinSeguridad'] as String?,
      sessionId: json['sessionId'] as String? ?? '',
      nombreTitular: nombre.isNotEmpty ? nombre : 'Valeria Guadalupe Calvillo Mendoza',
    );
  }
}

class PlanItem {
  final String id;
  final String titulo;
  final double precio;
  final String vigencia;
  final String detalles;
  final String icono;

  const PlanItem({
    required this.id,
    required this.titulo,
    required this.precio,
    required this.vigencia,
    required this.detalles,
    required this.icono,
  });
}

class CatalogoPlanes {
  static List<PlanItem> obtenerPlanesParaProducto(ProductModel p) {
    // El catÃ¡logo oficial de GestoPago ya define cada producto y su precio exacto o rango.
    return const [];
  }
}

class ProductModel {
  final int idProducto;
  final String codigo;
  final String descripcion;
  final String categoria;
  final double? montoMinimo;
  final double? montoMaximo;
  final double? comision;
  final bool activo;
  final String? imagenUrl;

  ProductModel({
    required this.idProducto,
    required this.codigo,
    required String descripcion,
    required String categoria,
    this.montoMinimo,
    this.montoMaximo,
    this.comision,
    this.activo = true,
    this.imagenUrl,
  })  : descripcion = sanitizar(descripcion),
        categoria = sanitizar(categoria);

  static String sanitizar(String? t) {
    if (t == null) return '';
    var s = t;
    try {
      if (s.contains('Ãƒ') || s.contains('Ã‚') || s.contains('\u00C3') || s.contains('\u00C2')) {
        final rec = utf8.decode(latin1.encode(s));
        if (!rec.contains('\uFFFD')) {
          s = rec;
        }
      }
    } catch (_) {}
    return s
        .replaceAll('MÃƒÂ©todo', 'MÃ©todo')
        .replaceAll('ÃƒÂ©', 'Ã©')
        .replaceAll('ÃƒÂ¡', 'Ã¡')
        .replaceAll('ÃƒÂ­', 'Ã­')
        .replaceAll('ÃƒÂ³', 'Ã³')
        .replaceAll('ÃƒÂº', 'Ãº')
        .replaceAll('ÃƒÂ±', 'Ã±')
        .replaceAll('ÃƒÂ', 'Ã')
        .replaceAll('ÃƒÂ‰', 'Ã‰')
        .replaceAll('ÃƒÂ', 'Ã')
        .replaceAll('ÃƒÂ“', 'Ã“')
        .replaceAll('ÃƒÂš', 'Ãš')
        .replaceAll('ÃƒÂ‘', 'Ã‘')
        .replaceAll('LÃƒÂ­mite', 'LÃ­mite')
        .replaceAll('DÃƒÂ­as', 'DÃ­as')
        .replaceAll('EstÃƒÂ¡ndar', 'EstÃ¡ndar')
        .replaceAll('Fibra Optica', 'Fibra Ã“ptica')
        .replaceAll('Telefonia', 'TelefonÃ­a')
        .replaceAll('Suscripcion', 'SuscripciÃ³n')
        .replaceAll('Ãƒ', 'Ã­');
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      idProducto: json['idProducto'] as int? ?? 0,
      codigo: json['codigo'] as String? ?? '',
      descripcion: sanitizar(json['descripcion'] as String? ?? 'Producto'),
      categoria: sanitizar(json['categoria'] as String? ?? 'General'),
      montoMinimo: (json['montoMinimo'] != null) ? (json['montoMinimo'] as num).toDouble() : 10.0,
      montoMaximo: (json['montoMaximo'] != null) ? (json['montoMaximo'] as num).toDouble() : 1000.0,
      comision: (json['comision'] != null) ? (json['comision'] as num).toDouble() : 0.0,
      activo: json['activo'] as bool? ?? true,
      imagenUrl: json['imagenUrl'] as String?,
    );
  }
}

class PagoRequest {
  final String numeroCuenta;
  final int clienteId;
  final int idServicio;
  final int idProducto;
  final double precio;
  final int distribuidor;
  final String telefonoReferencia;
  final String bandera;
  final String pin;
  final String? idempotencyKey;

  PagoRequest({
    required this.numeroCuenta,
    required this.clienteId,
    this.idServicio = 101,
    required this.idProducto,
    required this.precio,
    this.distribuidor = 1001,
    required this.telefonoReferencia,
    this.bandera = '0',
    required this.pin,
    this.idempotencyKey,
  });

  Map<String, dynamic> toJson() {
    final cta = numeroCuenta.trim();
    return {
      'numCuenta': cta,
      'numeroCuenta': cta,
      'clienteId': clienteId,
      'idServicio': idServicio,
      'idProducto': idProducto,
      'precio': precio,
      'distribuidor': distribuidor,
      'telefonoReferencia': telefonoReferencia.trim(),
      'bandera': bandera,
      'pin': pin,
      if (idempotencyKey != null && idempotencyKey!.isNotEmpty) 'idempotencyKey': idempotencyKey,
    };
  }
}

class TicketModel {
  final String? titulo;
  final String? folio;
  final int? codigoRespuesta;
  final String? producto;
  final String? referencia;
  final String? estatus;
  final String? leyenda;
  final String? emisor;
  final String? upc;
  final String? numeroAutorizacion;
  final String? idTransaccionProveedor;

  TicketModel({
    this.titulo,
    this.folio,
    this.codigoRespuesta,
    this.producto,
    this.referencia,
    this.estatus,
    this.leyenda,
    this.emisor,
    this.upc,
    this.numeroAutorizacion,
    this.idTransaccionProveedor,
  });

  factory TicketModel.fromJson(Map<String, dynamic> json) {
    return TicketModel(
      titulo: json['titulo'] as String?,
      folio: json['folio'] as String?,
      codigoRespuesta: json['codigoRespuesta'] as int?,
      producto: json['producto'] as String?,
      referencia: json['referencia'] as String?,
      estatus: json['estatus'] as String?,
      leyenda: json['leyenda'] as String?,
      emisor: json['emisor'] as String?,
      upc: json['upc'] as String?,
      numeroAutorizacion: json['numeroAutorizacion'] as String?,
      idTransaccionProveedor: json['idTransaccionProveedor'] as String?,
    );
  }
}

class PagoResponse {
  final int? id;
  final String? folioAutorizacion;
  final String? estatusTransaccion;
  final int? codigoRespuesta;
  final String? mensajeRespuesta;
  final double? saldoPosterior;
  final double? saldoAnterior;
  final String? numeroCuenta;
  final String? telefonoReferencia;
  final double? precio;
  final DateTime? fecha;
  final String? productoDescripcion;
  final TicketModel? ticket;

  PagoResponse({
    this.id,
    this.folioAutorizacion,
    this.estatusTransaccion,
    this.codigoRespuesta,
    this.mensajeRespuesta,
    this.saldoPosterior,
    this.saldoAnterior,
    this.numeroCuenta,
    this.telefonoReferencia,
    this.precio,
    this.fecha,
    this.productoDescripcion,
    this.ticket,
  });

  bool get esAbono =>
      (mensajeRespuesta != null && mensajeRespuesta!.toUpperCase().contains('DEPÃ“SITO')) ||
      (mensajeRespuesta != null && mensajeRespuesta!.toUpperCase().contains('ABONO')) ||
      (telefonoReferencia != null && telefonoReferencia!.toUpperCase().contains('SPEI')) ||
      (productoDescripcion != null && productoDescripcion!.toUpperCase().contains('DEPÃ“SITO'));

  factory PagoResponse.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    final dateStr = json['fechaHora'] ?? json['fechaCreacion'] ?? json['fecha'];
    if (dateStr is String) {
      parsedDate = DateTime.tryParse(dateStr);
    }

    final double? precioVal = (json['precioPagado'] != null)
        ? (json['precioPagado'] as num).toDouble()
        : (json['precio'] != null)
            ? (json['precio'] as num).toDouble()
            : null;

    final double? saldoPostVal = (json['saldoRestante'] != null)
        ? (json['saldoRestante'] as num).toDouble()
        : (json['saldoPosterior'] != null)
            ? (json['saldoPosterior'] as num).toDouble()
            : null;

    final double? saldoAntVal = (json['saldoAnterior'] != null)
        ? (json['saldoAnterior'] as num).toDouble()
        : null;

    return PagoResponse(
      id: json['idTransaccion'] as int? ?? json['id'] as int?,
      folioAutorizacion: json['folioTransaccion'] as String? ?? json['folioAutorizacion'] as String? ?? json['folio'] as String?,
      estatusTransaccion: json['estatusTransaccion'] as String? ?? json['estatus'] as String? ?? 'DESCONOCIDO',
      codigoRespuesta: json['codigo'] as int? ?? json['codigoRespuesta'] as int? ?? 0,
      mensajeRespuesta: json['mensaje'] as String? ?? json['mensajeRespuesta'] as String?,
      saldoPosterior: saldoPostVal,
      saldoAnterior: saldoAntVal,
      numeroCuenta: json['numeroCuenta'] as String? ?? json['numCuenta'] as String?,
      telefonoReferencia: json['telefonoReferencia'] as String?,
      precio: precioVal,
      fecha: parsedDate ?? DateTime.now(),
      productoDescripcion: json['productoDescripcion'] as String?,
      ticket: json['ticket'] is Map<String, dynamic>
          ? TicketModel.fromJson(json['ticket'] as Map<String, dynamic>)
          : null,
    );
  }
}

class AdminUsuarioModel {
  final int id;
  final String correo;
  final int? clienteId;
  final String nombreCliente;
  final String? numCuenta;
  final double saldo;
  final String rol;
  final bool activo;
  final String pinSeguridad;

  AdminUsuarioModel({
    required this.id,
    required this.correo,
    this.clienteId,
    required this.nombreCliente,
    this.numCuenta,
    required this.saldo,
    required this.rol,
    required this.activo,
    required this.pinSeguridad,
  });

  factory AdminUsuarioModel.fromJson(Map<String, dynamic> json) {
    return AdminUsuarioModel(
      id: json['id'] as int? ?? 0,
      correo: json['correo'] as String? ?? '',
      clienteId: json['clienteId'] as int?,
      nombreCliente: json['nombreCliente'] as String? ?? 'Sin cliente',
      numCuenta: json['numCuenta'] as String?,
      saldo: (json['saldo'] != null) ? (json['saldo'] as num).toDouble() : 0.0,
      rol: json['rol'] as String? ?? 'USER',
      activo: json['activo'] as bool? ?? true,
      pinSeguridad: json['pinSeguridad'] as String? ?? '****',
    );
  }
}

class AdminDashboardModel {
  final int totalUsuarios;
  final double saldoTotalSistema;
  final int totalTransacciones;
  final int transaccionesExitosas;

  AdminDashboardModel({
    required this.totalUsuarios,
    required this.saldoTotalSistema,
    required this.totalTransacciones,
    required this.transaccionesExitosas,
  });

  factory AdminDashboardModel.fromJson(Map<String, dynamic> json) {
    return AdminDashboardModel(
      totalUsuarios: json['totalUsuarios'] as int? ?? 0,
      saldoTotalSistema: (json['saldoTotalSistema'] != null) ? (json['saldoTotalSistema'] as num).toDouble() : 0.0,
      totalTransacciones: json['totalTransacciones'] as int? ?? 0,
      transaccionesExitosas: json['transaccionesExitosas'] as int? ?? 0,
    );
  }
}

class AdminTransaccionModel {
  final int id;
  final String folio;
  final DateTime? fechaCreacion;
  final String numeroCuenta;
  final String telefonoReferencia;
  final double precio;
  final String estatus;
  final String? mensaje;

  AdminTransaccionModel({
    required this.id,
    required this.folio,
    this.fechaCreacion,
    required this.numeroCuenta,
    required this.telefonoReferencia,
    required this.precio,
    required this.estatus,
    this.mensaje,
  });

  factory AdminTransaccionModel.fromJson(Map<String, dynamic> json) {
    return AdminTransaccionModel(
      id: json['id'] as int? ?? 0,
      folio: json['folio'] as String? ?? 'TX-${json['id']}',
      fechaCreacion: json['fechaCreacion'] != null ? DateTime.tryParse(json['fechaCreacion'] as String) : null,
      numeroCuenta: json['numeroCuenta'] as String? ?? '',
      telefonoReferencia: json['telefonoReferencia'] as String? ?? '',
      precio: (json['precio'] != null) ? (json['precio'] as num).toDouble() : 0.0,
      estatus: json['estatus'] as String? ?? 'EXITOSA',
      mensaje: json['mensaje'] as String?,
    );
  }
}
