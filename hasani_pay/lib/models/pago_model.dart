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
    final desc = p.descripcion.toLowerCase();
    final cat = p.categoria.toUpperCase();

    if (desc.contains('att') || desc.contains('at&t')) {
      return const [
        PlanItem(id: 'att_100', titulo: 'AT&T Más ', precio: 100.0, vigencia: '14 Días', detalles: '1.5 GB + Redes Sociales Ilimitadas + Min/SMS', icono: '📶'),
        PlanItem(id: 'att_150', titulo: 'AT&T Más ', precio: 150.0, vigencia: '21 Días', detalles: '2.3 GB + Redes Ilimitadas + Min/SMS', icono: '📶'),
        PlanItem(id: 'att_200', titulo: 'AT&T Más ', precio: 200.0, vigencia: '30 Días', detalles: '3.3 GB + Redes Ilimitadas + Llamadas USA/Canadá', icono: '📶'),
        PlanItem(id: 'att_30', titulo: 'Recarga AT&T ', precio: 30.0, vigencia: '3 Días', detalles: 'Saldo para llamadas y mensajes', icono: '🔋'),
        PlanItem(id: 'att_50', titulo: 'Recarga AT&T ', precio: 50.0, vigencia: '7 Días', detalles: 'Saldo y datos libres', icono: '🔋'),
        PlanItem(id: 'att_300', titulo: 'AT&T Más ', precio: 300.0, vigencia: '35 Días', detalles: '5 GB de alta velocidad + Redes Ilimitadas', icono: '📶'),
        PlanItem(id: 'att_500', titulo: 'AT&T Ármalo ', precio: 500.0, vigencia: '40 Días', detalles: '10 GB de datos + Roaming incluido', icono: '🔋'),
      ];
    }

    if (desc.contains('movistar')) {
      return const [
        PlanItem(id: 'mov_100', titulo: 'Movistar Ilimitado ', precio: 100.0, vigencia: '15 Días', detalles: '4 GB + Redes Sociales Ilimitadas + Llamadas libres', icono: '📲'),
        PlanItem(id: 'mov_150', titulo: 'Movistar Ilimitado ', precio: 150.0, vigencia: '21 Días', detalles: '6 GB + Redes Sociales Ilimitadas', icono: '📲'),
        PlanItem(id: 'mov_200', titulo: 'Movistar Ilimitado ', precio: 200.0, vigencia: '30 Días', detalles: '8 GB + Redes Sociales + Roaming Norteamérica', icono: '📲'),
        PlanItem(id: 'mov_30', titulo: 'Recarga Movistar ', precio: 30.0, vigencia: '3 Días', detalles: 'Saldo para llamadas y navegación', icono: '🔋'),
        PlanItem(id: 'mov_50', titulo: 'Recarga Movistar ', precio: 50.0, vigencia: '7 Días', detalles: 'Saldo con redes incluidas', icono: '🔋'),
        PlanItem(id: 'mov_300', titulo: 'Movistar Ilimitado ', precio: 300.0, vigencia: '35 Días', detalles: '12 GB velocidad 5G + Redes libres', icono: '📲'),
      ];
    }

    if (desc.contains('bait')) {
      return const [
        PlanItem(id: 'bait_50', titulo: 'Bait 7 Días ', precio: 50.0, vigencia: '7 Días', detalles: 'Internet Ilimitado + Min/SMS México y USA', icono: '⚡'),
        PlanItem(id: 'bait_100', titulo: 'Bait 15 Días ', precio: 100.0, vigencia: '15 Días', detalles: '10,000 MB + Redes sociales + Compartir internet', icono: '⚡'),
        PlanItem(id: 'bait_200', titulo: 'Bait Ilimitado 30 Días ', precio: 200.0, vigencia: '30 Días', detalles: 'Internet Ilimitado Red Altán 5G + Min/SMS', icono: '⚡'),
        PlanItem(id: 'bait_20', titulo: 'Recarga Bait ', precio: 20.0, vigencia: '1 Día', detalles: 'Internet de emergencia 1,000 MB', icono: '🔋'),
        PlanItem(id: 'bait_300', titulo: 'Bait Ilimitado Plus ', precio: 300.0, vigencia: '30 Días', detalles: 'Internet Ilimitado con máxima velocidad sin tope', icono: '⚡'),
      ];
    }

    if (desc.contains('unefon')) {
      return const [
        PlanItem(id: 'une_100', titulo: 'Unefon Ilimitado 10 Días ', precio: 100.0, vigencia: '10 Días', detalles: 'Megas ilimitados por \ al día + Min/SMS', icono: '🔆'),
        PlanItem(id: 'une_150', titulo: 'Unefon Ilimitado 15 Días ', precio: 150.0, vigencia: '15 Días', detalles: '15 días de navegación y llamadas ilimitadas', icono: '🔆'),
        PlanItem(id: 'une_200', titulo: 'Unefon Ilimitado 20 Días ', precio: 200.0, vigencia: '20 Días', detalles: '20 días completos de internet y redes', icono: '🔆'),
        PlanItem(id: 'une_300', titulo: 'Unefon Ilimitado 30 Días ', precio: 300.0, vigencia: '30 Días', detalles: 'Mes completo de navegación ilimitada', icono: '🔆'),
        PlanItem(id: 'une_50', titulo: 'Recarga Unefon ', precio: 50.0, vigencia: '5 Días', detalles: '5 días de recarga prepago', icono: '🔋'),
      ];
    }

    if (desc.contains('virgin')) {
      return const [
        PlanItem(id: 'vir_100', titulo: 'Virgin Chico ', precio: 100.0, vigencia: '15 Días', detalles: '3 GB + Redes Ilimitadas + Llamadas', icono: '🎸'),
        PlanItem(id: 'vir_150', titulo: 'Virgin Mediano ', precio: 150.0, vigencia: '30 Días', detalles: '5 GB + Redes Ilimitadas', icono: '🎸'),
        PlanItem(id: 'vir_200', titulo: 'Virgin Grande ', precio: 200.0, vigencia: '30 Días', detalles: '8 GB + Música Ilimitada (Spotify, etc.)', icono: '🎸'),
        PlanItem(id: 'vir_50', titulo: 'Recarga Virgin ', precio: 50.0, vigencia: '7 Días', detalles: 'Saldo libre para datos o llamadas', icono: '🔋'),
      ];
    }

    if (desc.contains('telcel') || cat == 'TELEFONIA' || cat == 'TELEFONÍA') {
      return const [
        PlanItem(id: 'int_4h', titulo: 'Internet por Tiempo 4 Horas', precio: 25.0, vigencia: '4 Horas', detalles: 'Navegación ilimitada por 4 horas continuas', icono: '⏱️'),
        PlanItem(id: 'int_2h', titulo: 'Internet por Tiempo 2 Horas', precio: 15.0, vigencia: '2 Horas', detalles: 'Navegación ilimitada por 2 horas', icono: '⏱️'),
        PlanItem(id: 'sl_50', titulo: 'Paquete Sin Límite 50', precio: 50.0, vigencia: '7 Días', detalles: '500 MB + Redes sociales ilimitadas + Min/SMS', icono: '📱'),
        PlanItem(id: 'sl_100', titulo: 'Paquete Sin Límite 100', precio: 100.0, vigencia: '15 Días', detalles: '1.5 GB + Redes ilimitadas + Llamadas ilimitadas', icono: '📱'),
        PlanItem(id: 'sl_200', titulo: 'Paquete Sin Límite 200', precio: 200.0, vigencia: '30 Días', detalles: '3 GB + Redes ilimitadas + Min/SMS ilimitados', icono: '📱'),
        PlanItem(id: 'rec_30', titulo: 'Recarga Saldo ', precio: 30.0, vigencia: '3 Días', detalles: 'Saldo para llamadas, mensajes o datos', icono: '🔋'),
        PlanItem(id: 'rec_50', titulo: 'Recarga Saldo ', precio: 50.0, vigencia: '7 Días', detalles: 'Saldo amigo o recarga libre', icono: '🔋'),
        PlanItem(id: 'rec_100', titulo: 'Recarga Saldo ', precio: 100.0, vigencia: '15 Días', detalles: 'Saldo para llamadas o paquetes', icono: '🔋'),
        PlanItem(id: 'rec_200', titulo: 'Recarga Saldo ', precio: 200.0, vigencia: '30 Días', detalles: 'Saldo para uso en llamadas o internet', icono: '🔋'),
        PlanItem(id: 'rec_500', titulo: 'Recarga Saldo ', precio: 500.0, vigencia: '33 Días', detalles: 'Saldo de máxima duración', icono: '🔋'),
      ];
    }

    if (desc.contains('telmex')) {
      return const [
        PlanItem(
          id: 'telmex_60',
          titulo: 'Infinitum 60 Megas Residencial',
          precio: 389.0,
          vigencia: 'Mensual',
          detalles: '60 Mbps simétricos + Telefonía fija ilimitada',
          icono: '🌐',
        ),
        PlanItem(
          id: 'telmex_100',
          titulo: 'Infinitum 100 Megas Fibra',
          precio: 499.0,
          vigencia: 'Mensual',
          detalles: '100 Mbps simétricos + Claro video incluido',
          icono: '🌐',
        ),
        PlanItem(
          id: 'telmex_300',
          titulo: 'Infinitum 300 Megas Pro',
          precio: 649.0,
          vigencia: 'Mensual',
          detalles: '300 Mbps velocidad máxima',
          icono: '🌐',
        ),
      ];
    }

    if (desc.contains('cfe')) {
      return const [
        PlanItem(
          id: 'cfe_basico',
          titulo: 'Consumo Básico Residencial 1F',
          precio: 280.0,
          vigencia: 'Bimestral',
          detalles: 'Hasta 150 kWh de consumo subsidiado',
          icono: '⚡',
        ),
        PlanItem(
          id: 'cfe_intermedio',
          titulo: 'Consumo Intermedio Promedio',
          precio: 490.0,
          vigencia: 'Bimestral',
          detalles: '150 - 280 kWh consumo doméstico',
          icono: '⚡',
        ),
        PlanItem(
          id: 'cfe_alto',
          titulo: 'Consumo Alto / Climatizado',
          precio: 850.0,
          vigencia: 'Bimestral',
          detalles: 'Consumo regular en temporada cálida',
          icono: '⚡',
        ),
      ];
    }

    if (desc.contains('izzi')) {
      return const [
        PlanItem(
          id: 'izzi_50',
          titulo: 'Izzi Internet 50 Megas',
          precio: 390.0,
          vigencia: 'Mensual',
          detalles: '50 Mbps + Telefonía ilimitada',
          icono: '📺',
        ),
        PlanItem(
          id: 'izzi_100',
          titulo: 'Izzi Internet 100 Megas',
          precio: 530.0,
          vigencia: 'Mensual',
          detalles: '100 Mbps fibra + App izzi go',
          icono: '📺',
        ),
      ];
    }

    if (desc.contains('totalplay')) {
      return const [
        PlanItem(
          id: 'tp_75',
          titulo: 'Totalplay Match 75 Megas',
          precio: 540.0,
          vigencia: 'Mensual',
          detalles: '75 Mbps simétricos de fibra óptica',
          icono: '🚀',
        ),
        PlanItem(
          id: 'tp_150',
          titulo: 'Totalplay Match 150 Megas',
          precio: 720.0,
          vigencia: 'Mensual',
          detalles: '150 Mbps de fibra con Club Totalplay',
          icono: '🚀',
        ),
      ];
    }

    if (desc.contains('naturgy')) {
      return const [
        PlanItem(
          id: 'nat_res',
          titulo: 'Consumo Residencial Promedio',
          precio: 320.0,
          vigencia: 'Mensual',
          detalles: 'Pago oportuno de suministro de gas natural',
          icono: '🔥',
        ),
      ];
    }

    if (desc.contains('netflix')) {
      return const [
        PlanItem(
          id: 'nflx_basico',
          titulo: 'Plan Básico con Anuncios',
          precio: 99.0,
          vigencia: '1 Mes',
          detalles: '1 Pantalla Full HD',
          icono: '🍿',
        ),
        PlanItem(
          id: 'nflx_estandar',
          titulo: 'Plan Estándar Sin Anuncios',
          precio: 219.0,
          vigencia: '1 Mes',
          detalles: '2 Pantallas Full HD simultáneas',
          icono: '🍿',
        ),
        PlanItem(
          id: 'nflx_premium',
          titulo: 'Plan Premium 4K + Audio Espacial',
          precio: 299.0,
          vigencia: '1 Mes',
          detalles: '4 Pantallas Ultra HD 4K simultáneas',
          icono: '🍿',
        ),
      ];
    }

    if (desc.contains('spotify')) {
      return const [
        PlanItem(
          id: 'spot_ind',
          titulo: 'Spotify Premium Individual',
          precio: 129.0,
          vigencia: '1 Mes',
          detalles: '1 Cuenta Premium sin anuncios y offline',
          icono: '🎵',
        ),
        PlanItem(
          id: 'spot_duo',
          titulo: 'Spotify Premium Dúo',
          precio: 169.0,
          vigencia: '1 Mes',
          detalles: '2 Cuentas Premium para parejas',
          icono: '🎵',
        ),
        PlanItem(
          id: 'spot_fam',
          titulo: 'Spotify Premium Familiar',
          precio: 199.0,
          vigencia: '1 Mes',
          detalles: 'Hasta 6 Cuentas Premium para la familia',
          icono: '🎵',
        ),
      ];
    }

    if (p.montoMinimo != null && p.montoMinimo! > 0) {
      return [
        PlanItem(
          id: 'prod_min',
          titulo: '${p.descripcion} (Monto estándar)',
          precio: p.montoMinimo!,
          vigencia: 'Inmediata',
          detalles: 'Acreditación al instante con comprobante',
          icono: '💳',
        )
      ];
    }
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
      if (s.contains('Ã') || s.contains('Â') || s.contains('\u00C3') || s.contains('\u00C2')) {
        final rec = utf8.decode(latin1.encode(s));
        if (!rec.contains('\uFFFD')) {
          s = rec;
        }
      }
    } catch (_) {}
    return s
        .replaceAll('MÃ©todo', 'Método')
        .replaceAll('Ã©', 'é')
        .replaceAll('Ã¡', 'á')
        .replaceAll('Ã­', 'í')
        .replaceAll('Ã³', 'ó')
        .replaceAll('Ãº', 'ú')
        .replaceAll('Ã±', 'ñ')
        .replaceAll('Ã', 'Á')
        .replaceAll('Ã', 'É')
        .replaceAll('Ã', 'Í')
        .replaceAll('Ã', 'Ó')
        .replaceAll('Ã', 'Ú')
        .replaceAll('Ã', 'Ñ')
        .replaceAll('LÃ­mite', 'Límite')
        .replaceAll('DÃ­as', 'Días')
        .replaceAll('EstÃ¡ndar', 'Estándar')
        .replaceAll('Fibra Optica', 'Fibra Óptica')
        .replaceAll('Telefonia', 'Telefonía')
        .replaceAll('Suscripcion', 'Suscripción')
        .replaceAll('Ã', 'í');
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
  });

  Map<String, dynamic> toJson() {
    final cta = (numeroCuenta.trim().isNotEmpty) ? numeroCuenta.trim() : '0075875798';
    return {
      'numCuenta': cta,
      'numeroCuenta': cta,
      'clienteId': clienteId > 0 ? clienteId : 1004,
      'idServicio': idServicio,
      'idProducto': idProducto,
      'precio': precio,
      'distribuidor': distribuidor,
      'telefonoReferencia': telefonoReferencia,
      'bandera': bandera,
      'pin': pin,
    };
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
  });

  bool get esAbono =>
      (mensajeRespuesta != null && mensajeRespuesta!.toUpperCase().contains('DEPÓSITO')) ||
      (mensajeRespuesta != null && mensajeRespuesta!.toUpperCase().contains('ABONO')) ||
      (telefonoReferencia != null && telefonoReferencia!.toUpperCase().contains('SPEI')) ||
      (productoDescripcion != null && productoDescripcion!.toUpperCase().contains('DEPÓSITO'));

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
      estatusTransaccion: json['estatusTransaccion'] as String? ?? json['estatus'] as String? ?? 'EXITOSA',
      codigoRespuesta: json['codigo'] as int? ?? json['codigoRespuesta'] as int? ?? 0,
      mensajeRespuesta: json['mensaje'] as String? ?? json['mensajeRespuesta'] as String?,
      saldoPosterior: saldoPostVal,
      saldoAnterior: saldoAntVal,
      numeroCuenta: json['numeroCuenta'] as String? ?? json['numCuenta'] as String?,
      telefonoReferencia: json['telefonoReferencia'] as String?,
      precio: precioVal,
      fecha: parsedDate ?? DateTime.now(),
      productoDescripcion: json['productoDescripcion'] as String?,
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
