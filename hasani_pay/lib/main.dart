import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'models/pago_model.dart';
import 'services/hasani_api_service.dart';

void main() {
  runApp(const HasaniPayApp());
}

class HasaniPayApp extends StatelessWidget {
  const HasaniPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hasani Pay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF1F5F9),
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF2563EB),
          secondary: Color(0xFF10B981),
          surface: Colors.white,
          error: Color(0xFFDC2626),
          onPrimary: Colors.white,
          onSurface: Color(0xFF0F172A),
        ),
        fontFamily: 'Segoe UI',
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
          hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFDC2626)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: const MainAppController(),
    );
  }
}

class MainAppController extends StatefulWidget {
  const MainAppController({super.key});

  @override
  State<MainAppController> createState() => _MainAppControllerState();
}

class _MainAppControllerState extends State<MainAppController> {
  UserSessionModel? _session;
  LoginChallengeModel? _challenge;

  // NavegaciÃ³n
  int _activeNavIndex = 0; // 0: CatÃ¡logo, 1: Historial, 2: Admin

  // Controladores Auth
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();
  bool _authLoading = false;
  String? _authError;
  String? _loginEmailError;
  String? _loginPasswordError;
  Timer? _correoDebounce;
  bool _regCorreoDuplicado = false;
  bool _showConflictDialog = false;
  bool _mostrarPasswordLogin = false;

  // RecuperaciÃ³n de ContraseÃ±a
  bool _isRecoveringPassword = false;
  int _recuperarPaso = 1; // 1: Solicitar cÃ³digo, 2: Ingresar cÃ³digo y nueva contraseÃ±a
  bool _recuperarLoading = false;
  String? _recuperarError;
  String? _recuperarExito;
  final _recuperarCorreoCtrl = TextEditingController();
  final _recuperarCodigoCtrl = TextEditingController();
  final _recuperarNuevaPassCtrl = TextEditingController();
  final _recuperarConfirmPassCtrl = TextEditingController();
  bool _recuperarShowPass = false;
  bool _recuperarShowConfirm = false;

  // Registro de Cuenta
  bool _isRegistering = false;
  bool _registerLoading = false;
  String? _registerError;
  String? _registerSuccess;

  final _regNombreCtrl = TextEditingController();
  final _regSegundoNombreCtrl = TextEditingController();
  final _regApellidoPaternoCtrl = TextEditingController();
  final _regApellidoMaternoCtrl = TextEditingController();
  final _regFechaNacimientoCtrl = TextEditingController();
  String? _regSexo;
  String? _regEstadoCivil;
  final _regCurpCtrl = TextEditingController();
  final _regRfcCtrl = TextEditingController();
  final _regCorreoCtrl = TextEditingController();
  final _regTelefonoCtrl = TextEditingController();
  final _regCalleCtrl = TextEditingController();
  final _regNumeroExtCtrl = TextEditingController();
  final _regColoniaCtrl = TextEditingController();
  List<String> _listaColonias = [];
  bool _loadingColonias = false;
  String? _regColonia;
  List<String> _listaOcupaciones = [];
  bool _loadingOcupaciones = false;
  String? _regOcupacion;
  List<String> _sugerenciasCalles = [];
  Map<String, List<String>> _callesPorColonia = {};
  bool _escribirOtraCalle = false;
  final Map<String, String> _fieldErrors = {};
  final _regMunicipioCtrl = TextEditingController();
  final _regEstadoCtrl = TextEditingController();
  final _regCodigoPostalCtrl = TextEditingController();
  final _regOcupacionCtrl = TextEditingController();
  final _regEmpresaCtrl = TextEditingController();
  final _regIngresoMensualCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();
  final _regConfirmPasswordCtrl = TextEditingController();
  bool _regShowPassword = false;
  bool _regShowConfirm = false;
  int _registroPaso = 1; // 1: Datos Personales, 2: Domicilio, 3: Contacto, Empleo y Seguridad

  // CatÃ¡logo
  List<ProductModel> _productos = [];
  bool _loadingProductos = false;
  String _filtroBusqueda = '';
  String _filtroCategoria = 'Todas';

  // Historial
  List<PagoResponse> _historial = [];
  bool _loadingHistorial = false;

  // AdministraciÃ³n
  AdminDashboardModel? _adminDashboard;
  List<AdminUsuarioModel> _adminUsuarios = [];
  List<AdminTransaccionModel> _adminTransacciones = [];
  bool _loadingAdmin = false;
  String? _adminExito;
  String? _adminError;

  final NumberFormat _currencyFormat = NumberFormat.currency(locale: 'es_MX', symbol: '\$');

  // Tarjeta Digital & Fintech Mercado Pago
  bool _ocultarDatosTarjeta = true;
  bool _ocultarSaldo = false;
  bool _procesandoDeposito = false;
  String? _depositoExito;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    _regNombreCtrl.dispose();
    _regSegundoNombreCtrl.dispose();
    _regApellidoPaternoCtrl.dispose();
    _regApellidoMaternoCtrl.dispose();
    _regFechaNacimientoCtrl.dispose();
    _regCurpCtrl.dispose();
    _regRfcCtrl.dispose();
    _regCorreoCtrl.dispose();
    _regTelefonoCtrl.dispose();
    _regCalleCtrl.dispose();
    _regNumeroExtCtrl.dispose();
    _regColoniaCtrl.dispose();
    _regMunicipioCtrl.dispose();
    _regEstadoCtrl.dispose();
    _regCodigoPostalCtrl.dispose();
    _regOcupacionCtrl.dispose();
    _regEmpresaCtrl.dispose();
    _regIngresoMensualCtrl.dispose();
    _regPasswordCtrl.dispose();
    _regConfirmPasswordCtrl.dispose();
    _recuperarCorreoCtrl.dispose();
    _recuperarCodigoCtrl.dispose();
    _recuperarNuevaPassCtrl.dispose();
    _recuperarConfirmPassCtrl.dispose();
    super.dispose();
  }

  // ===================== AUTENTICACIÃ“N =====================

  Future<void> _handleLogin({bool force = true}) async {
    final rawCorreo = _emailController.text;
    final correo = _emailController.text.trim();
    final rawPassword = _passwordController.text;
    final password = _passwordController.text;

    if (rawCorreo.isNotEmpty && correo.isEmpty) {
      setState(() {
        _authLoading = false;
        _authError = 'El correo no puede contener Ãºnicamente espacios en blanco';
      });
      return;
    }
    if (correo.isEmpty) {
      setState(() {
        _authLoading = false;
        _authError = 'Por favor ingresa tu correo electrÃ³nico';
      });
      return;
    }
    if (!correo.contains('@') || !correo.contains('.')) {
      setState(() {
        _authLoading = false;
        _authError = 'Ingresa un correo electrÃ³nico con formato vÃ¡lido (ej. usuario@hasanipay.com)';
      });
      return;
    }
    if (rawPassword.isNotEmpty && password.trim().isEmpty) {
      setState(() {
        _authLoading = false;
        _authError = 'La contraseÃ±a no puede contener Ãºnicamente espacios en blanco';
      });
      return;
    }
    if (password.isEmpty) {
      setState(() {
        _authLoading = false;
        _authError = 'Por favor ingresa tu contraseÃ±a de acceso';
      });
      return;
    }

    setState(() {
      _authLoading = true;
      _authError = null;
      _showConflictDialog = false;
    });

    try {
      final challenge = await HasaniApiService.login(
        correo,
        password,
        force: force,
      );
      setState(() {
        _challenge = challenge;
        _authLoading = false;
        _authError = null;
      });
    } on ConflictSessionException {
      setState(() {
        _authLoading = false;
        _showConflictDialog = true;
      });
    } catch (e) {
      setState(() {
        _authLoading = false;
        _authError = e.toString().replaceAll('Exception:', '').trim();
      });
    }
  }

  Future<void> _handleVerify2FA() async {
    if (_challenge == null) return;
    final code = _otpController.text.trim();
    if (code.length < 4 || code.length > 6) {
      setState(() => _authError = 'El cÃ³digo o PIN debe contener entre 4 y 6 dÃ­gitos numÃ©ricos');
      return;
    }

    setState(() {
      _authLoading = true;
      _authError = null;
    });

    try {
      final session = await HasaniApiService.verify2FA(
        _challenge!.challengeId,
        code,
      );
      setState(() {
        _session = session;
        _challenge = null;
        _otpController.clear();
        _authLoading = false;
        _activeNavIndex = 0;
      });
      _cargarDatosAutenticados();
    } catch (e) {
      setState(() {
        _authLoading = false;
        _authError = e.toString().replaceAll('Exception:', '').trim();
      });
    }
  }

  // ===================== RECUPERACIÃ“N DE CONTRASEÃ‘A =====================

  Future<void> _solicitarCodigoRecuperacion() async {
    final rawCorreo = _recuperarCorreoCtrl.text;
    final correo = _recuperarCorreoCtrl.text.trim();
    if (rawCorreo.isNotEmpty && correo.isEmpty) {
      setState(() => _recuperarError = 'El correo no puede contener Ãºnicamente espacios en blanco');
      return;
    }
    if (correo.isEmpty || !correo.contains('@')) {
      setState(() => _recuperarError = 'Ingresa un correo electrÃ³nico vÃ¡lido');
      return;
    }
    setState(() {
      _recuperarLoading = true;
      _recuperarError = null;
      _recuperarExito = null;
    });

    try {
      final res = await HasaniApiService.solicitarRecuperacionPassword(correo);
      setState(() {
        _recuperarLoading = false;
        _recuperarPaso = 2;
        _recuperarExito = (res['mensaje'] ?? 'CÃ³digo de seguridad enviado a tu correo').toString();
      });
    } catch (e) {
      setState(() {
        _recuperarLoading = false;
        _recuperarError = e.toString().replaceAll('Exception:', '').trim();
      });
    }
  }

  Future<void> _confirmarNuevaPassword() async {
    final rawCorreo = _recuperarCorreoCtrl.text;
    final correo = _recuperarCorreoCtrl.text.trim();
    final rawCodigo = _recuperarCodigoCtrl.text;
    final codigo = _recuperarCodigoCtrl.text.trim();
    final pass = _recuperarNuevaPassCtrl.text;
    final confirm = _recuperarConfirmPassCtrl.text;

    if (rawCodigo.isNotEmpty && codigo.isEmpty) {
      setState(() => _recuperarError = 'El cÃ³digo no puede contener Ãºnicamente espacios en blanco');
      return;
    }
    if (codigo.isEmpty || codigo.length < 4 || codigo.length > 10) {
      setState(() => _recuperarError = 'Ingresa el cÃ³digo o PIN con letras recibido en tu correo');
      return;
    }
    if (pass.isNotEmpty && pass.trim().isEmpty) {
      setState(() => _recuperarError = 'La contraseÃ±a no puede contener Ãºnicamente espacios en blanco');
      return;
    }
    if (pass.length < 8) {
      setState(() => _recuperarError = 'La contraseÃ±a debe contener al menos 8 caracteres');
      return;
    }
    if (pass != confirm) {
      setState(() => _recuperarError = 'Las contraseÃ±as ingresadas no coinciden');
      return;
    }

    setState(() {
      _recuperarLoading = true;
      _recuperarError = null;
    });

    try {
      final res = await HasaniApiService.restablecerPassword(correo, codigo, pass);
      setState(() {
        _recuperarLoading = false;
        _isRecoveringPassword = false;
        _emailController.text = correo;
        _passwordController.text = pass;
        _authError = null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text((res['mensaje'] ?? 'ContraseÃ±a actualizada. Inicia sesiÃ³n con tus nuevas credenciales.').toString()),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
      });
    } catch (e) {
      setState(() {
        _recuperarLoading = false;
        _recuperarError = e.toString().replaceAll('Exception:', '').trim();
      });
    }
  }

  void _handleLogout() {
    setState(() {
      _session = null;
      _challenge = null;
      _activeNavIndex = 0;
      _productos.clear();
      _historial.clear();
      _adminUsuarios.clear();
    });
  }

  // ===================== REGISTRO DE CUENTA =====================

  void _llenarDatosDemo() {
    FocusScope.of(context).unfocus();
    setState(() {
      if (_registroPaso == 1) {
        _regNombreCtrl.text = 'Valeria';
        _regSegundoNombreCtrl.text = 'Fernanda';
        _regApellidoPaternoCtrl.text = 'Calvillo';
        _regApellidoMaternoCtrl.text = 'Torres';
        _regFechaNacimientoCtrl.text = '1995-05-15';
        _regSexo = 'FEMENINO';
        _regEstadoCivil = 'SOLTERO';
        _regCurpCtrl.text = 'CAHV950515MDFRRN01';
        _regRfcCtrl.text = _calcularRfcDesdeCurp(
          'CAHV950515MDFRRN01',
          nombre: 'Valeria',
          apPaterno: 'Calvillo',
          apMaterno: 'Torres',
        );
      } else if (_registroPaso == 2) {
        _regCodigoPostalCtrl.text = '06600';
        _regNumeroExtCtrl.text = '123';
        _regEstadoCtrl.text = 'Ciudad de MÃ©xico';
        _regMunicipioCtrl.text = 'CuauhtÃ©moc';
        _regColonia = 'JuÃ¡rez';
        _regColoniaCtrl.text = 'JuÃ¡rez';
        _regCalleCtrl.text = 'Calle Londres';
        _onCodigoPostalChanged('06600');
      } else if (_registroPaso == 3) {
        _regCorreoCtrl.text = 'valeria.demo99@hasani.com';
        _regTelefonoCtrl.text = '5512345678';
        _regOcupacion = 'Desarrollador(a) de Software';
        _regOcupacionCtrl.text = 'Desarrollador(a) de Software';
        _regEmpresaCtrl.text = 'Hasani Tech S.A.';
        _regIngresoMensualCtrl.text = '45000.00';
        _regPasswordCtrl.text = '@Valeria-3211@*';
        _regConfirmPasswordCtrl.text = '@Valeria-3211@*';
      }
      _registerError = null;
    });
  }

  void _abrirFormularioRegistro() {
    setState(() {
      _isRegistering = true;
      _registroPaso = 1;
      _regNombreCtrl.clear();
      _regSegundoNombreCtrl.clear();
      _regApellidoPaternoCtrl.clear();
      _regApellidoMaternoCtrl.clear();
      _regFechaNacimientoCtrl.clear();
      _regSexo = null;
      _regEstadoCivil = null;
      _regCurpCtrl.clear();
      _regRfcCtrl.clear();
      _regCorreoCtrl.clear();
      _regTelefonoCtrl.clear();
      _regCalleCtrl.clear();
      _regNumeroExtCtrl.clear();
      _regColonia = null;
      _regColoniaCtrl.clear();
      _regMunicipioCtrl.clear();
      _regEstadoCtrl.clear();
      _regCodigoPostalCtrl.clear();
      _regOcupacionCtrl.clear();
      _regEmpresaCtrl.clear();
      _regIngresoMensualCtrl.clear();
      _regPasswordCtrl.clear();
      _regConfirmPasswordCtrl.clear();
      _regShowPassword = false;
      _regShowConfirm = false;
      _registerError = null;
      _fieldErrors.clear();
      _regOcupacion = null;
      _sugerenciasCalles.clear();
    });
    _cargarColonias();
    _cargarOcupaciones();
  }

  Future<void> _cargarColonias() async {
    setState(() => _loadingColonias = true);
    final cols = await HasaniApiService.getColonias();
    if (mounted) {
      setState(() {
        _listaColonias = cols;
        _loadingColonias = false;
        if (_regColonia == null && cols.isNotEmpty) {
          _regColonia = cols.first;
          _regColoniaCtrl.text = cols.first;
        }
      });
    }
  }

  Future<void> _cargarOcupaciones() async {
    setState(() => _loadingOcupaciones = true);
    final ocups = await HasaniApiService.getOcupaciones();
    if (mounted) {
      setState(() {
        _listaOcupaciones = ocups;
        _loadingOcupaciones = false;
        if (_regOcupacion == null && ocups.isNotEmpty) {
          _regOcupacion = ocups.first;
          _regOcupacionCtrl.text = ocups.first;
        }
      });
    }
  }

  static const List<String> _estadosMexico = [
    'Aguascalientes',
    'Baja California',
    'Baja California Sur',
    'Campeche',
    'Chiapas',
    'Chihuahua',
    'Ciudad de MÃ©xico',
    'Coahuila',
    'Colima',
    'Durango',
    'Estado de MÃ©xico',
    'Guanajuato',
    'Guerrero',
    'Hidalgo',
    'Jalisco',
    'MichoacÃ¡n',
    'Morelos',
    'Nayarit',
    'Nuevo LeÃ³n',
    'Oaxaca',
    'Puebla',
    'QuerÃ©taro',
    'Quintana Roo',
    'San Luis PotosÃ­',
    'Sinaloa',
    'Sonora',
    'Tabasco',
    'Tamaulipas',
    'Tlaxcala',
    'Veracruz',
    'YucatÃ¡n',
    'Zacatecas',
  ];

  String _normalizarEstadoMexico(String raw) {
    final t = raw
        .trim()
        .toLowerCase()
        .replaceAll('Ã¡', 'a')
        .replaceAll('Ã©', 'e')
        .replaceAll('Ã­', 'i')
        .replaceAll('Ã³', 'o')
        .replaceAll('Ãº', 'u');
    if (t == 'cdmx' || t == 'distrito federal') return 'Ciudad de MÃ©xico';
    if (t == 'edomex' || t == 'mexico') return 'Estado de MÃ©xico';
    for (final e in _estadosMexico) {
      final en = e
          .toLowerCase()
          .replaceAll('Ã¡', 'a')
          .replaceAll('Ã©', 'e')
          .replaceAll('Ã­', 'i')
          .replaceAll('Ã³', 'o')
          .replaceAll('Ãº', 'u');
      if (en == t) return e;
    }
    return raw.trim();
  }

  Future<void> _onCodigoPostalChanged(String val) async {
    final cp = val.trim();
    if (cp.length == 5) {
      setState(() => _loadingColonias = true);
      final info = await HasaniApiService.getCodigoPostalInfo(cp);
      if (mounted) {
        String mun = '';
        if (info.isNotEmpty) {
          if (info['estado'] != null && info['estado'].toString().isNotEmpty) {
            _regEstadoCtrl.text = _normalizarEstadoMexico(info['estado'].toString());
          }
          if (info['municipio'] != null && info['municipio'].toString().isNotEmpty) {
            mun = info['municipio'].toString();
            _regMunicipioCtrl.text = mun;
          }
        }

        // BasÃ¡ndose en el municipio agregado, buscar todas las colonias que le pertenecen
        List<String> coloniasMunicipio = [];
        if (mun.isNotEmpty) {
          coloniasMunicipio = await HasaniApiService.getColoniasPorMunicipio(mun);
        }

        if (mounted) {
          setState(() {
            _loadingColonias = false;
            final setCols = <String>{};
            if (coloniasMunicipio.isNotEmpty) {
              setCols.addAll(coloniasMunicipio);
            } else if (info['colonias'] != null && (info['colonias'] as List).isNotEmpty) {
              setCols.addAll((info['colonias'] as List).map((e) => e.toString()));
            }
            if (setCols.isNotEmpty) {
              _listaColonias = setCols.toList();
              _regColonia = _listaColonias.first;
              _regColoniaCtrl.text = _listaColonias.first;
            }

            if (info['callesPorColonia'] != null && info['callesPorColonia'] is Map) {
              final map = info['callesPorColonia'] as Map;
              _callesPorColonia = map.map((k, v) => MapEntry(k.toString(), (v as List).map((e) => e.toString()).toList()));
            }
            if (info['calles'] != null && (info['calles'] as List).isNotEmpty) {
              final todasCalles = (info['calles'] as List).map((e) => e.toString()).toList();
              if (_regColonia != null && _callesPorColonia.containsKey(_regColonia)) {
                _sugerenciasCalles = _callesPorColonia[_regColonia]!;
              } else {
                _sugerenciasCalles = todasCalles;
              }
              if (_sugerenciasCalles.isNotEmpty) {
                _regCalleCtrl.text = _sugerenciasCalles.first;
              }
            }
            _escribirOtraCalle = false;
          });
        }
      }
    }
  }

  Future<void> _onMunicipioChanged(String val) async {
    final mun = val.trim();
    if (mun.length >= 3) {
      setState(() => _loadingColonias = true);
      final cols = await HasaniApiService.getColoniasPorMunicipio(mun);
      if (mounted) {
        setState(() {
          _loadingColonias = false;
          if (cols.isNotEmpty) {
            _listaColonias = cols;
            if (_regColonia == null || !_listaColonias.contains(_regColonia)) {
              _regColonia = cols.first;
              _regColoniaCtrl.text = cols.first;
            }
          }
        });
      }
    }
  }

  String _calcularRfcDesdeCurp(String curp, {String? nombre, String? apPaterno, String? apMaterno}) {
    final cleanCurp = curp.trim().toUpperCase();
    if (cleanCurp.length < 10) return '';
    final base10 = cleanCurp.substring(0, 10);

    final nom = (nombre ?? '').trim();
    final pat = (apPaterno ?? '').trim();
    final mat = (apMaterno ?? '').trim();
    final nombreCompleto = '$pat $mat $nom'.trim().toUpperCase();

    if (nombreCompleto.isEmpty) {
      return base10;
    }

    const tabla = {
      ' ': '00', '0': '00', '1': '01', '2': '02', '3': '03', '4': '04',
      '5': '05', '6': '06', '7': '07', '8': '08', '9': '09', '&': '10',
      'A': '11', 'B': '12', 'C': '13', 'D': '14', 'E': '15', 'F': '16',
      'G': '17', 'H': '18', 'I': '19', 'J': '21', 'K': '22', 'L': '23',
      'M': '24', 'N': '25', 'O': '26', 'P': '27', 'Q': '28', 'R': '29',
      'S': '32', 'T': '33', 'U': '34', 'V': '35', 'W': '36', 'X': '37',
      'Y': '38', 'Z': '39', 'Ã‘': '40'
    };

    String s = '0';
    for (int i = 0; i < nombreCompleto.length; i++) {
      final c = nombreCompleto[i];
      s += tabla[c] ?? '00';
    }

    int suma = 0;
    for (int i = 0; i < s.length - 1; i++) {
      final n1 = int.tryParse(s.substring(i, i + 2)) ?? 0;
      final n2 = int.tryParse(s.substring(i + 1, i + 2)) ?? 0;
      suma += n1 * n2;
    }

    final ultimos3 = suma % 1000;
    final c1 = ultimos3 ~/ 34;
    final c2 = ultimos3 % 34;
    const charsHomo = '123456789ABCDEFGHIJKLMNPQRSTUVWXYZ';
    final h1 = c1 < charsHomo.length ? charsHomo[c1] : 'A';
    final h2 = c2 < charsHomo.length ? charsHomo[c2] : '1';
    final rfc12 = '$base10$h1$h2';

    const charsDv = '0123456789ABCDEFGHIJKLMN&OPQRSTUVWXYZ ';
    int sumaDv = 0;
    for (int i = 0; i < rfc12.length; i++) {
      final idx = charsDv.indexOf(rfc12[i]);
      final pos = idx >= 0 ? idx : 0;
      sumaDv += pos * (13 - i);
    }
    final rem = sumaDv % 11;
    String dv = '0';
    if (rem == 0) {
      dv = '0';
    } else if (rem == 1) {
      dv = 'A';
    } else {
      dv = '${11 - rem}';
    }
    return '$rfc12$dv';
  }

  void _onCurpChanged(String curp) {
    final clean = curp.trim().toUpperCase();
    if (clean.length >= 10) {
      final rfcCalculado = _calcularRfcDesdeCurp(
        clean,
        nombre: _regNombreCtrl.text,
        apPaterno: _regApellidoPaternoCtrl.text,
        apMaterno: _regApellidoMaternoCtrl.text,
      );
      if (rfcCalculado.isNotEmpty) {
        setState(() {
          _regRfcCtrl.text = rfcCalculado;
          _fieldErrors.remove('RFC * (MayÃºsculas)');
          _fieldErrors.remove('RFC * (MayÃºsculas - Calculado automÃ¡ticamente desde CURP)');
        });
      }
    }
  }

  Future<void> _selectFechaNacimiento() async {
    final now = DateTime.now();
    final fechaMaxima = DateTime(now.year - 18, now.month, now.day);
    final fechaMinima = DateTime(now.year - 100, 1, 1);
    final inicial = DateTime(now.year - 25, 1, 1);

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: fechaMinima,
      lastDate: fechaMaxima,
    );

    if (picked != null) {
      setState(() {
        _regFechaNacimientoCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _handleRegistrar() async {
    if (!_validarPaso1() || !_validarPaso2() || !_validarPaso3()) {
      return;
    }

    setState(() {
      _registerLoading = true;
      _registerError = null;
      _registerSuccess = null;
    });

    final nombre = _regNombreCtrl.text.trim();
    final segundoNombre = _regSegundoNombreCtrl.text.trim();
    final apePaterno = _regApellidoPaternoCtrl.text.trim();
    final apeMaterno = _regApellidoMaternoCtrl.text.trim();
    final fechaNac = _regFechaNacimientoCtrl.text.trim();
    final sexo = _regSexo;
    final estadoCivil = _regEstadoCivil;
    final curp = _regCurpCtrl.text.trim().toUpperCase();
    final rfc = _regRfcCtrl.text.trim().toUpperCase();
    final correo = _regCorreoCtrl.text.trim().toLowerCase();
    final telMovil = _regTelefonoCtrl.text.trim();
    final calle = _regCalleCtrl.text.trim();
    final numExt = _regNumeroExtCtrl.text.trim();
    final colonia = (_regColonia ?? _regColoniaCtrl.text).trim();
    final municipio = _regMunicipioCtrl.text.trim();
    final estado = _regEstadoCtrl.text.trim();
    final cp = _regCodigoPostalCtrl.text.trim();
    final ocupacion = _regOcupacionCtrl.text.trim();
    final empresa = _regEmpresaCtrl.text.trim();
    final ingresoStr = _regIngresoMensualCtrl.text.trim();
    final password = _regPasswordCtrl.text;
    final confirm = _regConfirmPasswordCtrl.text;

    final letrasRegex = RegExp(r'^[A-Za-zÃÃ‰ÃÃ“ÃšÃ¡Ã©Ã­Ã³ÃºÃ‘Ã±\s]+$');
    if (nombre.length < 2 || !letrasRegex.hasMatch(nombre)) {
      setState(() {
        _registerError = 'El nombre debe tener al menos 2 letras (solo letras y espacios)';
        _registerLoading = false;
      });
      return;
    }
    if (apePaterno.length < 2 || !letrasRegex.hasMatch(apePaterno)) {
      setState(() {
        _registerError = 'El apellido paterno es obligatorio (solo letras)';
        _registerLoading = false;
      });
      return;
    }
    if (apeMaterno.length < 2 || !letrasRegex.hasMatch(apeMaterno)) {
      setState(() {
        _registerError = 'El apellido materno es obligatorio (solo letras)';
        _registerLoading = false;
      });
      return;
    }
    if (fechaNac.isEmpty) {
      setState(() {
        _registerError = 'La fecha de nacimiento es obligatoria';
        _registerLoading = false;
      });
      return;
    }
    try {
      final d = DateTime.parse(fechaNac);
      final hoy = DateTime.now();
      var edad = hoy.year - d.year;
      if (hoy.month < d.month || (hoy.month == d.month && hoy.day < d.day)) {
        edad--;
      }
      if (edad < 18) {
        setState(() {
          _registerError = 'Debes ser mayor de 18 aÃ±os para abrir una cuenta';
          _registerLoading = false;
        });
        return;
      }
    } catch (_) {
      setState(() {
        _registerError = 'Fecha de nacimiento invÃ¡lida (formato YYYY-MM-DD)';
        _registerLoading = false;
      });
      return;
    }
    if (sexo == null || sexo.isEmpty) {
      setState(() {
        _registerError = 'Selecciona tu sexo';
        _registerLoading = false;
      });
      return;
    }
    if (estadoCivil == null || estadoCivil.isEmpty) {
      setState(() {
        _registerError = 'Selecciona tu estado civil';
        _registerLoading = false;
      });
      return;
    }
    final curpRegex = RegExp(r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$');
    if (!curpRegex.hasMatch(curp)) {
      setState(() {
        _registerError = 'La CURP debe contener 18 caracteres en formato oficial mexicano';
        _registerLoading = false;
      });
      return;
    }
    final rfcRegex = RegExp(r'^[A-ZÃ‘&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$');
    if (!rfcRegex.hasMatch(rfc)) {
      setState(() {
        _registerError = 'El RFC debe contener 12 o 13 caracteres con formato oficial';
        _registerLoading = false;
      });
      return;
    }
    final emailRegex = RegExp(r'^[A-Za-z0-9+_.-]+@(.+)$');
    if (correo.isEmpty || !emailRegex.hasMatch(correo)) {
      setState(() {
        _registerError = 'Ingresa un correo electrÃ³nico vÃ¡lido';
        _registerLoading = false;
      });
      return;
    }
    if (telMovil.isNotEmpty && !RegExp(r'^\d{10}$').hasMatch(telMovil)) {
      setState(() {
        _registerError = 'El telÃ©fono mÃ³vil debe contener exactamente 10 dÃ­gitos';
        _registerLoading = false;
      });
      return;
    }
    if (calle.isEmpty || numExt.isEmpty || colonia.isEmpty || municipio.isEmpty || estado.isEmpty) {
      setState(() {
        _registerError = 'Todos los campos del domicilio son obligatorios';
        _registerLoading = false;
      });
      return;
    }
    if (!RegExp(r'^\d{5}$').hasMatch(cp)) {
      setState(() {
        _registerError = 'El cÃ³digo postal debe contener exactamente 5 dÃ­gitos numÃ©ricos';
        _registerLoading = false;
      });
      return;
    }
    if (ocupacion.isEmpty || empresa.isEmpty) {
      setState(() {
        _registerError = 'La ocupaciÃ³n y empresa son obligatorias';
        _registerLoading = false;
      });
      return;
    }
    final ingreso = double.tryParse(ingresoStr);
    if (ingreso == null || ingreso <= 0) {
      setState(() {
        _registerError = 'El ingreso mensual debe ser un monto mayor a cero';
        _registerLoading = false;
      });
      return;
    }
    if (password.length < 8) {
      setState(() {
        _registerError = 'La contraseÃ±a debe contener al menos 8 caracteres con mayÃºscula, minÃºscula, nÃºmero y sÃ­mbolo';
        _registerLoading = false;
      });
      return;
    }
    if (password != confirm) {
      setState(() {
        _registerError = 'Las contraseÃ±as no coinciden';
        _registerLoading = false;
      });
      return;
    }

    final payload = {
      'nombre': nombre,
      if (segundoNombre.isNotEmpty) 'segundoNombre': segundoNombre,
      'apellidoPaterno': apePaterno,
      'apellidoMaterno': apeMaterno,
      'fechaNacimiento': fechaNac,
      'sexo': sexo,
      'nacionalidad': 'Mexicana',
      'estadoCivil': estadoCivil,
      'curp': curp,
      'rfc': rfc,
      'correo': correo,
      'telefonoMovil': telMovil,
      'domicilio': {
        'calle': calle,
        'numeroExterior': numExt,
        'colonia': colonia,
        'municipio': municipio,
        'estado': estado,
        'codigoPostal': cp,
        'pais': 'MÃ©xico',
      },
      'ocupacion': ocupacion,
      'empresa': empresa,
      'ingresoMensual': ingreso,
      'password': password,
      'saldoInicial': 1000.00,
    };

    try {
      final res = await HasaniApiService.registrarCliente(payload);
      final ctas = res['cuentas'] as List<dynamic>? ?? [];
      final numCtaCreada = ctas.isNotEmpty ? (ctas[0]['numeroCuenta'] ?? '') : '';

      setState(() {
        _registerLoading = false;
        _isRegistering = false;
        _emailController.text = correo;
        _passwordController.text = password;
        _registerSuccess = 'Â¡Cuenta creada exitosamente! Tu cuenta bancaria es $numCtaCreada. Ahora puedes iniciar sesiÃ³n.';
        _authError = null;
      });
    } catch (e) {
      setState(() {
        _registerLoading = false;
        _registerError = e.toString().replaceFirst('Exception: ', '').trim();
      });
    }
  }

  // ===================== DATOS =====================

  void _cargarDatosAutenticados() {
    if (_session == null) return;
    _cargarCatalogo();
    _cargarHistorial();
    if (_session!.rol == 'ADMIN') {
      _cargarAdminData();
    }
  }

  Future<void> _cargarCatalogo() async {
    if (_session == null) return;
    setState(() => _loadingProductos = true);
    final prods = await HasaniApiService.getProductos(_session!.token);
    if (mounted) {
      setState(() {
        _productos = prods;
        _loadingProductos = false;
      });
    }
  }

  Future<void> _cargarHistorial() async {
    if (_session == null) return;
    setState(() => _loadingHistorial = true);
    final list = await HasaniApiService.getHistorial(_session!.token, _session!.numCuenta);
    if (mounted) {
      setState(() {
        _historial = list;
        _loadingHistorial = false;
      });
    }
  }

  Future<void> _cargarAdminData() async {
    if (_session == null || _session!.rol != 'ADMIN') return;
    setState(() => _loadingAdmin = true);
    try {
      final dash = await HasaniApiService.getAdminDashboard(_session!.token);
      final users = await HasaniApiService.getAdminUsuarios(_session!.token);
      final txs = await HasaniApiService.getAdminTransacciones(_session!.token);
      if (mounted) {
        setState(() {
          _adminDashboard = dash;
          _adminUsuarios = users;
          _adminTransacciones = txs;
          _loadingAdmin = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingAdmin = false);
    }
  }

  ({String tipo, String label, String hint, int min, int max, bool digitsOnly}) _getReferenciaRule(ProductModel p) {
    final cat = p.categoria.toUpperCase();
    final desc = p.descripcion.toLowerCase();
    if (cat == 'TELEFONIA' ||
        cat == 'TELCO' ||
        desc.contains('telcel') ||
        desc.contains('at&t') ||
        desc.contains('att') ||
        desc.contains('movistar') ||
        desc.contains('bait') ||
        desc.contains('unefon') ||
        desc.contains('virgin') ||
        desc.contains('recarga')) {
      return (
        tipo: 'TelefonÃ­a mÃ³vil',
        label: 'NÃºmero celular (10 dÃ­gitos)',
        hint: 'Ej. 5512345678',
        min: 10,
        max: 10,
        digitsOnly: true,
      );
    }
    if (desc.contains('telmex')) {
      return (
        tipo: 'TelefonÃ­a / Internet Telmex',
        label: 'NÃºmero Telmex (10 dÃ­gitos)',
        hint: 'Ej. 5512345678',
        min: 10,
        max: 10,
        digitsOnly: true,
      );
    }
    if (desc.contains('cfe')) {
      return (
        tipo: 'EnergÃ­a elÃ©ctrica CFE',
        label: 'NÃºmero de servicio CFE / RPU (12 a 30 dÃ­gitos)',
        hint: 'Ej. 123456789012',
        min: 12,
        max: 30,
        digitsOnly: true,
      );
    }
    if (desc.contains('izzi') || desc.contains('totalplay')) {
      return (
        tipo: 'Internet / TV de paga',
        label: 'NÃºmero de contrato o cuenta (8 a 16 dÃ­gitos)',
        hint: 'Ej. 1234567890',
        min: 8,
        max: 16,
        digitsOnly: true,
      );
    }
    if (cat == 'ENTRETENIMIENTO' || cat == 'METODO_PAGO') {
      return (
        tipo: cat == 'METODO_PAGO' ? 'MÃ©todo de pago' : 'Entretenimiento',
        label: 'Referencia o identificador (6 a 20 caracteres)',
        hint: 'Ej. 5512345678',
        min: 6,
        max: 20,
        digitsOnly: false,
      );
    }
    return (
      tipo: 'Servicio',
      label: 'Referencia del servicio (6 a 30 caracteres)',
      hint: 'Ej. 5512345678',
      min: 6,
      max: 30,
      digitsOnly: false,
    );
  }

  // ===================== DIÃLOGO DE COMPRA =====================

  void _abrirModalCompra(ProductModel producto) {
    final planes = CatalogoPlanes.obtenerPlanesParaProducto(producto);
    String montoInicial = '100.00';
    if (producto.montoMinimo != null && producto.montoMinimo == producto.montoMaximo) {
      montoInicial = producto.montoMinimo!.toStringAsFixed(2);
    } else if (planes.isNotEmpty) {
      montoInicial = planes.first.precio.toStringAsFixed(2);
    } else if (producto.montoMinimo != null) {
      montoInicial = producto.montoMinimo!.toStringAsFixed(2);
    }
    final montoCtrl = TextEditingController(text: montoInicial);
    final refCtrl = TextEditingController();
    final pinCtrl = TextEditingController(text: _session?.pinSeguridad ?? '1234');
    String? localError;
    String? montoError;
    String? refError;
    String? pinError;
    final bool isFixedPrice = producto.montoMinimo != null &&
        producto.montoMaximo != null &&
        producto.montoMinimo! > 0 &&
        producto.montoMinimo == producto.montoMaximo;
    bool isSubmitting = false;
    bool mostrarPin = false;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Pagar: ${producto.descripcion}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                            onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Resumen de Tarjeta Digital y Saldo (Estilo Mercado Pago)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: const [
                                    Icon(Icons.credit_card, color: Color(0xFF38BDF8), size: 18),
                                    SizedBox(width: 6),
                                    Text(
                                      'Tarjeta Digital Hasani',
                                      style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF22C55E).withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.5)),
                                  ),
                                  child: const Text(
                                    'DÃ‰BITO ACTIVA',
                                    style: TextStyle(color: Color(0xFF4ADE80), fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('TITULAR', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9, letterSpacing: 0.5)),
                                    Text(
                                      _session?.nombreTitular ?? 'Valeria Guadalupe Calvillo Mendoza',
                                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'â€¢â€¢â€¢â€¢ â€¢â€¢â€¢â€¢ â€¢â€¢â€¢â€¢ ${_session != null && _session!.numCuenta.length >= 4 ? _session!.numCuenta.substring(_session!.numCuenta.length - 4) : "5798"}',
                                      style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 12, fontFamily: 'monospace', letterSpacing: 1),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text('SALDO DISPONIBLE', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9, letterSpacing: 0.5)),
                                    Text(
                                      _currencyFormat.format(_session?.saldo ?? 0),
                                      style: const TextStyle(color: Color(0xFF34D399), fontSize: 16, fontWeight: FontWeight.w900),
                                    ),
                                    const Text('Cargo inmediato', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Selector de Planes Reales y Paquetes
                      if (planes.isNotEmpty) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Elige un Plan o Paquete Real',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Toca para auto-llenar',
                                style: TextStyle(fontSize: 10, color: Color(0xFF2563EB), fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: planes.map((plan) {
                              final double? actualMonto = double.tryParse(montoCtrl.text.trim());
                              final bool esSeleccionado = (actualMonto != null && (actualMonto - plan.precio).abs() < 0.01);
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: () {
                                    setModalState(() {
                                      montoCtrl.text = plan.precio.toStringAsFixed(2);
                                      localError = null;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    constraints: const BoxConstraints(minWidth: 140, maxWidth: 200),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: esSeleccionado ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: esSeleccionado ? const Color(0xFF16A34A) : const Color(0xFFCBD5E1),
                                        width: esSeleccionado ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: esSeleccionado ? const Color(0xFFDCFCE7) : const Color(0xFFE2E8F0),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                plan.icono,
                                                style: TextStyle(
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                  color: esSeleccionado ? const Color(0xFF15803D) : const Color(0xFF475569),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                plan.titulo,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: esSeleccionado ? const Color(0xFF15803D) : const Color(0xFF1E293B),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _currencyFormat.format(plan.precio),
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w900,
                                                color: esSeleccionado ? const Color(0xFF16A34A) : const Color(0xFF0F172A),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE2E8F0),
                                                borderRadius: BorderRadius.circular(3),
                                              ),
                                              child: Text(
                                                plan.vigencia,
                                                style: const TextStyle(fontSize: 9, color: Color(0xFF475569), fontWeight: FontWeight.w600),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          plan.detalles,
                                          style: const TextStyle(fontSize: 9, color: Color(0xFF64748B)),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      // Campo Monto
                      Text(
                        isFixedPrice ? 'Monto fijo (\$ MXN)' : 'Monto (\$ MXN)',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 4),
                      TextField(
                        controller: montoCtrl,
                        readOnly: isFixedPrice,
                        enabled: !isFixedPrice,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d{0,10}(\.\d{0,2})?$')),
                        ],
                        onChanged: (val) {
                          if (isFixedPrice) return;
                          final v = double.tryParse(val.trim());
                          String? err;
                          if (val.trim().isNotEmpty) {
                            if (v == null || v <= 0) {
                              err = 'Ingresa un monto vÃ¡lido mayor a 0';
                            } else if (producto.montoMinimo != null && v < producto.montoMinimo!) {
                              err = 'El monto mÃ­nimo es ${_currencyFormat.format(producto.montoMinimo)}';
                            } else if (producto.montoMaximo != null && v > producto.montoMaximo!) {
                              err = 'El monto mÃ¡ximo es ${_currencyFormat.format(producto.montoMaximo)}';
                            }
                          }
                          setModalState(() => montoError = err);
                        },
                        decoration: InputDecoration(
                          hintText: 'Entre \$${producto.montoMinimo} y \$${producto.montoMaximo}',
                          errorText: montoError,
                          fillColor: isFixedPrice ? const Color(0xFFF1F5F9) : Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Campo Referencia (detectada por tipo de servicio)
                      Builder(
                        builder: (context) {
                          final refRule = _getReferenciaRule(producto);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${refRule.label} Â· ${refRule.tipo}',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
                              ),
                              const SizedBox(height: 4),
                              TextField(
                                controller: refCtrl,
                                maxLength: refRule.max,
                                keyboardType: refRule.digitsOnly ? TextInputType.number : TextInputType.text,
                                inputFormatters: [
                                  refRule.digitsOnly
                                      ? FilteringTextInputFormatter.digitsOnly
                                      : FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Za-z\-]')),
                                ],
                                onChanged: (val) {
                                  final t = val.trim();
                                  String? err;
                                  if (t.isNotEmpty && (t.length < refRule.min || t.length > refRule.max)) {
                                    err = refRule.min == refRule.max
                                        ? '${refRule.tipo}: ingresa exactamente ${refRule.min} ${refRule.digitsOnly ? "dÃ­gitos" : "caracteres"} (${t.length}/${refRule.min})'
                                        : '${refRule.tipo}: ingresa entre ${refRule.min} y ${refRule.max} ${refRule.digitsOnly ? "dÃ­gitos" : "caracteres"} (${t.length}/${refRule.min})';
                                  }
                                  setModalState(() => refError = err);
                                },
                                decoration: InputDecoration(
                                  hintText: refRule.hint,
                                  counterText: '',
                                  errorText: refError,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      // Campo PIN de Seguridad (oculto)
                      const Text('PIN de seguridad (4 dÃ­gitos)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155))),
                      const SizedBox(height: 4),
                      TextField(
                        controller: pinCtrl,
                        obscureText: !mostrarPin,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: (val) {
                          final t = val.trim();
                          setModalState(() {
                            pinError = (t.isNotEmpty && !RegExp(r'^\d{4}$').hasMatch(t))
                                ? 'Ingresa tu PIN de 4 dÃ­gitos (${t.length}/4)'
                                : null;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'PIN de 4 dÃ­gitos enviado a tu correo',
                          counterText: '',
                          errorText: pinError,
                          suffixIcon: IconButton(
                            icon: Icon(
                              mostrarPin ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              size: 18,
                              color: const Color(0xFF64748B),
                            ),
                            tooltip: mostrarPin ? 'Ocultar PIN' : 'Mostrar PIN',
                            onPressed: () => setModalState(() => mostrarPin = !mostrarPin),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Para autorizar el pago, ingresa el PIN de 4 dÃ­gitos enviado a tu correo.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                      if (localError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            border: Border.all(color: const Color(0xFFFECACA)),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            localError!,
                            style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                            child: const Text('Cancelar', style: TextStyle(color: Color(0xFF64748B))),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    final montoTxt = montoCtrl.text.trim();
                                    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(montoTxt)) {
                                      setModalState(() => localError = 'Ingresa un monto vÃ¡lido (mÃ¡ximo 2 decimales)');
                                      return;
                                    }
                                    final monto = double.tryParse(montoTxt);
                                    if (monto == null || monto <= 0) {
                                      setModalState(() => localError = 'Ingresa un monto vÃ¡lido mayor a cero');
                                      return;
                                    }
                                    if (producto.montoMinimo != null && monto < producto.montoMinimo!) {
                                      setModalState(() => localError = 'El monto mÃ­nimo es ${_currencyFormat.format(producto.montoMinimo)}');
                                      return;
                                    }
                                    if (producto.montoMaximo != null && monto > producto.montoMaximo!) {
                                      setModalState(() => localError = 'El monto mÃ¡ximo es ${_currencyFormat.format(producto.montoMaximo)}');
                                      return;
                                    }
                                    if (_session != null && monto > _session!.saldo) {
                                      setModalState(() => localError = 'Saldo insuficiente en tu tarjeta. Saldo actual: ${_currencyFormat.format(_session!.saldo)}, Monto a pagar: ${_currencyFormat.format(monto)}. Solicita una recarga al Administrador.');
                                      return;
                                    }
                                    final refTxt = refCtrl.text.trim();
                                    final refRule = _getReferenciaRule(producto);
                                    final refRegex = refRule.digitsOnly
                                        ? RegExp('^\\d{${refRule.min},${refRule.max}}\$')
                                        : RegExp('^[0-9A-Za-z\\-]{${refRule.min},${refRule.max}}\$');
                                    if (!refRegex.hasMatch(refTxt)) {
                                      setModalState(() => localError = refRule.min == refRule.max
                                          ? '${refRule.tipo}: ingresa exactamente ${refRule.min} ${refRule.digitsOnly ? "dÃ­gitos numÃ©ricos" : "caracteres"}'
                                          : '${refRule.tipo}: ingresa entre ${refRule.min} y ${refRule.max} ${refRule.digitsOnly ? "dÃ­gitos numÃ©ricos" : "caracteres alfanumÃ©ricos"}');
                                      return;
                                    }
                                    final pinTxt = pinCtrl.text.trim();
                                    if (!RegExp(r'^\d{4}$').hasMatch(pinTxt)) {
                                      setModalState(() => localError = 'Ingresa tu PIN de seguridad de 4 dÃ­gitos numÃ©ricos');
                                      return;
                                    }
                                    if (_session == null || _session!.numCuenta.trim().isEmpty || _session!.clienteId <= 0) {
                                      setModalState(() => localError = 'Tu sesiÃ³n no tiene una cuenta bancaria vÃ¡lida asociada.');
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                      localError = null;
                                    });

                                    try {
                                      final req = PagoRequest(
                                        numeroCuenta: _session!.numCuenta.trim(),
                                        clienteId: _session!.clienteId,
                                        idProducto: producto.idProducto,
                                        precio: monto,
                                        telefonoReferencia: refTxt,
                                        pin: pinCtrl.text.trim(),
                                      );
                                      final resp = await HasaniApiService.procesarPago(_session!.token, req);
                                      Navigator.of(ctx).pop();
                                      _mostrarComprobanteDialog(
                                        resp,
                                        productoNombre: producto.descripcion,
                                        monto: monto,
                                        ref: refCtrl.text.trim(),
                                        esAbono: false,
                                      );
                                      // Actualizar saldo
                                      if (resp.saldoPosterior != null) {
                                        setState(() {
                                          _session = UserSessionModel(
                                            token: _session!.token,
                                            correo: _session!.correo,
                                            clienteId: _session!.clienteId,
                                            numCuenta: _session!.numCuenta.trim(),
                                            saldo: resp.saldoPosterior!,
                                            rol: _session!.rol,
                                            pinSeguridad: _session!.pinSeguridad,
                                            sessionId: _session!.sessionId,
                                            nombreTitular: _session!.nombreTitular,
                                          );
                                        });
                                      }
                                      _cargarHistorial();
                                    } catch (err) {
                                      setModalState(() {
                                        isSubmitting = false;
                                        localError = err.toString().replaceAll('Exception:', '').trim();
                                      });
                                    }
                                  },
                            child: Text(isSubmitting ? 'Procesando pagoâ€¦' : 'Pagar Ahora'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ===================== DEPÃ“SITO Y TARJETA MERCADO PAGO =====================

  void _copiarAlPortapapeles(String texto, String mensaje) {
    Clipboard.setData(ClipboardData(text: texto));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Color(0xFF4ADE80), size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(mensaje, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _compartirComprobante({
    required String folio,
    required String tipoOperacion,
    required String concepto,
    required String ref,
    required double monto,
    required bool esAbono,
    required String fecha,
    required double saldoRestante,
  }) {
    final signo = esAbono ? '+' : '-';
    final texto = '''
â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”
  HASANI PAY - COMPROBANTE OFICIAL
â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”â”
Estado: APROBADO / EXITOSO
Folio: $folio
OperaciÃ³n: $tipoOperacion
Concepto: $concepto
Referencia: $ref
Monto: $signo${_currencyFormat.format(monto)} MXN
Titular: Valeria Guadalupe Calvillo Mendoza
Tarjeta: â€¢â€¢â€¢â€¢ 5798 (DÃ©bito Digital)
Fecha: $fecha
â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
Comprobante digital verificado por Hasani Pay & SPEI.
''';

    Clipboard.setData(ClipboardData(text: texto));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: const [
            Icon(Icons.check_circle, color: Color(0xFF4ADE80), size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Â¡Comprobante oficial copiado al portapapeles listo para compartir por WhatsApp o correo!',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _realizarDepositoDiario({String? numeroCuenta, double monto = 3000.0, String? nombreDestino}) async {
    if (_session == null || _procesandoDeposito) return;
    final ctaDestino = (numeroCuenta != null && numeroCuenta.trim().isNotEmpty) ? numeroCuenta.trim() : _session!.numCuenta;
    final bool esMiCuenta = (ctaDestino == _session!.numCuenta);

    setState(() {
      _procesandoDeposito = true;
      _depositoExito = null;
    });

    try {
      final resp = await HasaniApiService.realizarDeposito(
        _session!.token,
        ctaDestino,
        monto: monto,
        concepto: 'DepÃ³sito SPEI - Abono Diario Hasani',
      );

      final nuevoSaldo = resp.saldoPosterior ?? (_session!.saldo + monto);
      setState(() {
        if (esMiCuenta) {
          _session = UserSessionModel(
            token: _session!.token,
            correo: _session!.correo,
            clienteId: _session!.clienteId,
            numCuenta: _session!.numCuenta,
            saldo: nuevoSaldo,
            rol: _session!.rol,
            pinSeguridad: _session!.pinSeguridad,
            sessionId: _session!.sessionId,
            nombreTitular: _session!.nombreTitular,
          );
        } else {
          _adminExito = 'Â¡Se han acreditado ${_currencyFormat.format(monto)} a la cuenta $ctaDestino ${nombreDestino != null ? "($nombreDestino)" : ""}!';
        }
        _procesandoDeposito = false;
        _depositoExito = 'Â¡Se han depositado ${_currencyFormat.format(monto)} a la cuenta $ctaDestino!';
      });

      _cargarHistorial();
      if (!esMiCuenta) {
        _cargarAdminData();
      }
      if (mounted) {
        final ultimos4 = ctaDestino.length >= 4 ? ctaDestino.substring(ctaDestino.length - 4) : '5798';
        _mostrarComprobanteDialog(
          resp,
          productoNombre: 'DepÃ³sito SPEI - ${nombreDestino ?? (esMiCuenta ? _session!.nombreTitular : "Cuenta $ctaDestino")}',
          monto: monto,
          ref: resp.telefonoReferencia ?? 'SPEI-$ultimos4',
          esAbono: true,
        );
      }
    } catch (e) {
      setState(() => _procesandoDeposito = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al procesar depÃ³sito: ${e.toString().replaceAll('Exception:', '').trim()}'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  // ===================== SIMULADOR DE SMS DE RECARGA =====================

  String _detectarCarrier(String desc) {
    final d = desc.toUpperCase();
    if (d.contains('ATT') || d.contains('AT&T')) return 'AT&T';
    if (d.contains('MOVISTAR')) return 'MOVISTAR';
    if (d.contains('TELMEX')) return 'TELMEX';
    if (d.contains('CFE')) return 'CFE';
    return 'TELCEL';
  }

  String _generarTextoSmsRecarga({
    required String carrier,
    required String numero,
    required String producto,
    required double monto,
    required String folio,
  }) {
    final montoStr = _currencyFormat.format(monto);
    final desc = producto.toUpperCase();

    if (carrier == 'TELCEL') {
      if (desc.contains('4 H') || (monto - 25.0).abs() < 0.1) {
        return 'TELCEL te informa: Tu recarga de $montoStr MXN para el nÃºmero $numero ha sido exitosa.\n\n'
            'Tu Paquete Internet por Tiempo 4 Horas estÃ¡ activo a partir de este momento.\n'
            'Vigencia: 4 Horas continuas de navegaciÃ³n ilimitada.\n'
            'Folio de autorizaciÃ³n: $folio\n'
            'Medio de pago: Tarjeta Hasani Pay DÃ©bito\n\n'
            'Consulta saldo marcando al *133# o desde la App Mi Telcel. Gracias por recargar con Telcel.';
      } else if (desc.contains('2 H') || (monto - 15.0).abs() < 0.1) {
        return 'TELCEL te informa: Tu recarga de $montoStr MXN para el nÃºmero $numero ha sido exitosa.\n\n'
            'Tu Paquete Internet por Tiempo 2 Horas estÃ¡ activo.\n'
            'Vigencia: 2 Horas continuas.\n'
            'Folio de autorizaciÃ³n: $folio\n\n'
            'Consulta saldo al *133# o Mi Telcel.';
      } else if (desc.contains('50') || (monto - 50.0).abs() < 0.1) {
        return 'TELCEL te informa: Tu recarga de $montoStr MXN para el nÃºmero $numero fue exitosa.\n\n'
            'Paquete Amigo Sin LÃ­mite 50 ACTIVO con 500 MB + WhatsApp, Facebook y X ilimitados + Minutos y SMS sin costo.\n'
            'Vigencia: 7 DÃ­as.\n'
            'Folio de autorizaciÃ³n: $folio\n\n'
            'Consulta saldo al *133# o Mi Telcel.';
      } else if (desc.contains('100') || (monto - 100.0).abs() < 0.1) {
        return 'TELCEL te informa: Tu recarga de $montoStr MXN para el nÃºmero $numero fue exitosa.\n\n'
            'Paquete Amigo Sin LÃ­mite 100 ACTIVO con 1.5 GB + Redes Sociales y llamadas ilimitadas.\n'
            'Vigencia: 15 DÃ­as.\n'
            'Folio de autorizaciÃ³n: $folio\n\n'
            'Consulta saldo al *133# o Mi Telcel.';
      } else if (desc.contains('200') || (monto - 200.0).abs() < 0.1) {
        return 'TELCEL te informa: Tu recarga de $montoStr MXN para el nÃºmero $numero fue exitosa.\n\n'
            'Paquete Amigo Sin LÃ­mite 200 ACTIVO con 3 GB + Redes Sociales y llamadas ilimitadas.\n'
            'Vigencia: 30 DÃ­as.\n'
            'Folio de autorizaciÃ³n: $folio\n\n'
            'Consulta saldo al *133# o Mi Telcel.';
      } else {
        return 'TELCEL te informa: Tu recarga de $montoStr MXN para el nÃºmero $numero ha sido exitosa y abonada a tu Saldo Amigo.\n\n'
            'Folio de autorizaciÃ³n: $folio\n'
            'Pagado con: Tarjeta Hasani Pay\n\n'
            'Consulta tu saldo marcando al *133# o desde Mi Telcel.';
      }
    } else if (carrier == 'AT&T') {
      return 'AT&T te informa: Tu recarga de $montoStr MXN para el nÃºmero $numero se aplicÃ³ con Ã©xito.\n\n'
          'Beneficios activos de navegaciÃ³n, redes sociales y llamadas sin lÃ­mite.\n'
          'Folio de autorizaciÃ³n: $folio\n\n'
          'Consulta tu saldo marcando al *611 o desde la app Mi AT&T.';
    } else if (carrier == 'MOVISTAR') {
      return 'Movistar te informa: Recarga de $montoStr MXN para el nÃºmero $numero exitosa.\n\n'
          'Disfruta de tus beneficios de datos, redes sociales y llamadas ilimitadas.\n'
          'Folio de autorizaciÃ³n: $folio\n\n'
          'Consulta saldo marcando al *SALDO (*72536) o en Movistar MX.';
    } else {
      return 'Hasani Pay Notificaciones: Tu pago de $montoStr MXN para el servicio $producto con referencia $numero fue autorizado con Ã©xito.\n\n'
          'Folio de operaciÃ³n: $folio\n'
          'Tarjeta Digital: Hasani Pay DÃ©bito\n'
          'Conserva este mensaje para cualquier aclaraciÃ³n.';
    }
  }

  void _dispararBannerSmsFlotante({
    required String numeroTelefono,
    required String productoNombre,
    required double monto,
    required String folio,
  }) {
    final carrier = _detectarCarrier(productoNombre);
    final textoSms = _generarTextoSmsRecarga(
      carrier: carrier,
      numero: numeroTelefono,
      producto: productoNombre,
      monto: monto,
      folio: folio,
    );
    final primeraLinea = textoSms.split('\n').first;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        backgroundColor: const Color(0xFF0F172A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 8),
        content: InkWell(
          onTap: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            _mostrarMensajeSmsSimulado(
              numeroTelefono: numeroTelefono,
              productoNombre: productoNombre,
              monto: monto,
              folio: folio,
            );
          },
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Color(0xFF2563EB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sms_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$carrier (500) â€¢ ahora',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          'para +52 $numeroTelefono',
                          style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      primeraLinea,
                      style: const TextStyle(color: Color(0xFFCBD5E1), fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFF38BDF8)),
                ),
                child: const Text('Ver SMS', style: TextStyle(color: Color(0xFF38BDF8), fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _smsChannel = MethodChannel('com.hasani.pago/sms_nativo');

  Future<void> _enviarSmsNativoDispositivo({
    required String numeroTelefono,
    required String productoNombre,
    required double monto,
    required String folio,
  }) async {
    final carrier = _detectarCarrier(productoNombre);
    final textoSms = _generarTextoSmsRecarga(
      carrier: carrier,
      numero: numeroTelefono,
      producto: productoNombre,
      monto: monto,
      folio: folio,
    );

    try {
      final res = await _smsChannel.invokeMethod<dynamic>('enviarSmsNativo', {
        'numero': numeroTelefono,
        'mensaje': textoSms,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.mark_chat_read, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'SMS de $carrier transmitido exitosamente al $numeroTelefono vÃ­a Chip Celular.',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('No se pudo enviar SMS nativo vÃ­a MethodChannel: $e');
    }
  }

  Future<void> _abrirAppMensajesNativa({
    required String numeroTelefono,
    required String productoNombre,
    required double monto,
    required String folio,
  }) async {
    final carrier = _detectarCarrier(productoNombre);
    final textoSms = _generarTextoSmsRecarga(
      carrier: carrier,
      numero: numeroTelefono,
      producto: productoNombre,
      monto: monto,
      folio: folio,
    );

    try {
      await _smsChannel.invokeMethod('abrirAppMensajes', {
        'numero': numeroTelefono,
        'mensaje': textoSms,
      });
    } catch (e) {
      debugPrint('No se pudo abrir app nativa de mensajes: $e');
    }
  }

  void _mostrarMensajeSmsSimulado({
    required String numeroTelefono,
    required String productoNombre,
    required double monto,
    required String folio,
  }) {
    final carrier = _detectarCarrier(productoNombre);
    final textoSms = _generarTextoSmsRecarga(
      carrier: carrier,
      numero: numeroTelefono,
      producto: productoNombre,
      monto: monto,
      folio: folio,
    );
    final hora = DateFormat('hh:mm a').format(DateTime.now());

    Color carrierColor = const Color(0xFF002F6C); // Telcel blue
    String carrierRemitente = 'TELCEL (500)';
    if (carrier == 'AT&T') {
      carrierColor = const Color(0xFF009FDB);
      carrierRemitente = 'AT&T (111)';
    } else if (carrier == 'MOVISTAR') {
      carrierColor = const Color(0xFF019BF2);
      carrierRemitente = 'Movistar (611)';
    } else if (carrier == 'TELMEX') {
      carrierColor = const Color(0xFF0072CE);
      carrierRemitente = 'TELMEX';
    } else if (carrier == 'CFE') {
      carrierColor = const Color(0xFF007A33);
      carrierRemitente = 'CFE';
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Encabezado tipo Google Messages / iOS Mensajes
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: carrierColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            carrier.substring(0, 1),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  carrierRemitente,
                                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.verified, size: 16, color: Color(0xFF2563EB)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Mensaje de texto oficial â€¢ LÃ­nea: +52 $numeroTelefono',
                              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  // PÃ­ldora de Fecha
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Hoy, $hora â€¢ Mensaje SMS entrante',
                        style: const TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Burbuja de SMS estilo Android Messages
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 420),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                          bottomRight: Radius.circular(16),
                          bottomLeft: Radius.circular(4),
                        ),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: SelectableText(
                        textoSms,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF1E293B),
                          height: 1.45,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.done_all, size: 14, color: Color(0xFF2563EB)),
                        const SizedBox(width: 4),
                        Text(
                          'Entregado a la red celular de +52 $numeroTelefono â€¢ $hora',
                          style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // BotÃ³n Copiar SMS
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _copiarAlPortapapeles(textoSms, 'Â¡Mensaje SMS copiado al portapapeles!');
                      },
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copiar Texto del SMS'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // BotÃ³n Compartir
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _compartirComprobante(
                          folio: folio,
                          tipoOperacion: 'Recarga SMS',
                          concepto: productoNombre,
                          ref: numeroTelefono,
                          monto: monto,
                          esAbono: false,
                          fecha: DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now()),
                          saldoRestante: _session?.saldo ?? 0.0,
                        );
                      },
                      icon: const Icon(Icons.share, size: 16, color: Color(0xFF2563EB)),
                      label: const Text('Compartir SMS por WhatsApp / Redes', style: TextStyle(color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: Color(0xFF2563EB)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _maskCuenta(String? cuenta) {
    final c = (cuenta ?? '').trim();
    if (c.isEmpty) return 'â€”';
    return c.length >= 4 ? 'â€¢â€¢â€¢â€¢ ${c.substring(c.length - 4)}' : c;
  }

  void _mostrarComprobanteDialog(
    PagoResponse resp, {
    String? productoNombre,
    double? monto,
    String? ref,
    bool esAbono = false,
  }) {
    final montoFinal = monto ?? resp.precio ?? (esAbono ? 3000.0 : 0.0);
    final refFinal = ref ?? resp.telefonoReferencia ?? 'SPEI-5798';
    final folioFinal = resp.folioAutorizacion ?? 'AUT-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';
    final conceptoFinal = productoNombre ?? resp.mensajeRespuesta ?? (esAbono ? 'DepÃ³sito SPEI Abono Diario' : 'Servicio Digital');
    final fechaFinal = resp.fecha != null ? DateFormat('dd/MM/yyyy HH:mm:ss').format(resp.fecha!) : DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now());
    final saldoFinal = resp.saldoPosterior ?? _session?.saldo ?? 0.0;
    final titular = _session?.nombreTitular ?? 'Valeria Guadalupe Calvillo Mendoza';

    final estatusUpper = (resp.estatusTransaccion ?? '').toUpperCase();
    final esRechazada = !esAbono &&
        (estatusUpper == 'RECHAZADA' ||
            estatusUpper == 'REVERSADA' ||
            resp.codigoRespuesta == -1 ||
            (resp.codigoRespuesta != null && resp.codigoRespuesta != 0));
    final esPendiente = !esAbono && !esRechazada && (estatusUpper == 'PENDIENTE' || estatusUpper == 'PENDIENTE_CONCILIACION');

    if (!esAbono && !esRechazada && !esPendiente) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          _dispararBannerSmsFlotante(
            numeroTelefono: refFinal,
            productoNombre: conceptoFinal,
            monto: montoFinal,
            folio: folioFinal,
          );
          // Transmitir SMS real automÃ¡ticamente si el dispositivo cuenta con Chip/SIM
          _enviarSmsNativoDispositivo(
            numeroTelefono: refFinal,
            productoNombre: conceptoFinal,
            monto: montoFinal,
            folio: folioFinal,
          );
        });
      });
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ãcono de estado (Ã©xito / rechazo -1 / pendiente)
                  Center(
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: esRechazada
                            ? const Color(0xFFFEE2E2)
                            : esPendiente
                                ? const Color(0xFFFEF3C7)
                                : esAbono
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFEFF6FF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: esRechazada
                              ? const Color(0xFFFCA5A5)
                              : esPendiente
                                  ? const Color(0xFFFCD34D)
                                  : esAbono
                                      ? const Color(0xFF86EFAC)
                                      : const Color(0xFF93C5FD),
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        esRechazada
                            ? Icons.cancel_rounded
                            : esPendiente
                                ? Icons.hourglass_top_rounded
                                : esAbono
                                    ? Icons.arrow_downward_rounded
                                    : Icons.check_circle_rounded,
                        color: esRechazada
                            ? const Color(0xFFDC2626)
                            : esPendiente
                                ? const Color(0xFFD97706)
                                : esAbono
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFF2563EB),
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      esRechazada
                          ? (resp.ticket?.titulo ?? 'COMPROBANTE DE PAGO RECHAZADO')
                          : esPendiente
                              ? 'Pago en Proceso de ConciliaciÃ³n'
                              : esAbono
                                  ? 'Â¡DepÃ³sito Acreditado!'
                                  : 'Â¡Pago Realizado con Ã‰xito!',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: esRechazada ? const Color(0xFF991B1B) : const Color(0xFF0F172A),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Center(
                    child: Text(
                      esRechazada
                          ? (resp.ticket?.leyenda ??
                              'OperaciÃ³n rechazada por GestoPago (CÃ³digo ${resp.codigoRespuesta ?? -1}). No se aplicÃ³ ningÃºn cargo a tu cuenta.')
                          : esPendiente
                              ? 'No repitas la operaciÃ³n; revisa tu historial mÃ¡s tarde.'
                              : esAbono
                                  ? 'Transferencia SPEI recibida en tu cuenta Hasani'
                                  : 'OperaciÃ³n autorizada y aplicada en tu tarjeta digital',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Monto destacado
                  Center(
                    child: Text(
                      '${esRechazada ? "" : (esAbono ? "+" : "-")}${_currencyFormat.format(montoFinal)}',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: esRechazada
                            ? const Color(0xFFDC2626)
                            : esAbono
                                ? const Color(0xFF16A34A)
                                : const Color(0xFF0F172A),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Tarjeta tipo Recibo Bancario
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        _buildReceiptRow('Folio de Control', '#$folioFinal', isBold: true),
                        _buildReceiptRow('Tipo', esAbono ? 'DepÃ³sito / Abono SPEI' : 'Pago de Servicio'),
                        _buildReceiptRow('Concepto', conceptoFinal),
                        _buildReceiptRow('Referencia / TelÃ©fono', refFinal),
                        if (resp.ticket?.upc != null) _buildReceiptRow('CÃ³digo UPC', resp.ticket!.upc!),
                        if (resp.ticket?.numeroAutorizacion != null)
                          _buildReceiptRow('No. AutorizaciÃ³n', resp.ticket!.numeroAutorizacion!),
                        if (resp.ticket?.idTransaccionProveedor != null)
                          _buildReceiptRow('ID TransacciÃ³n Proveedor', resp.ticket!.idTransaccionProveedor!),
                        if (!esAbono)
                          _buildReceiptRow('CÃ³digo GestoPago', '${resp.codigoRespuesta ?? (esRechazada ? -1 : 0)}'),
                        _buildReceiptRow('Titular', titular),
                        _buildReceiptRow('Cuenta Bancaria', _maskCuenta(resp.numeroCuenta ?? _session?.numCuenta)),
                        _buildReceiptRow('Fecha y Hora', fechaFinal),
                        _buildReceiptRow('ComisiÃ³n', r'$0.00 MXN', isHighlight: true),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Estatus', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: esRechazada
                                    ? const Color(0xFFFEE2E2)
                                    : esPendiente
                                        ? const Color(0xFFFEF3C7)
                                        : const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: esRechazada
                                      ? const Color(0xFFFCA5A5)
                                      : esPendiente
                                          ? const Color(0xFFFCD34D)
                                          : const Color(0xFF86EFAC),
                                ),
                              ),
                              child: Text(
                                esRechazada
                                    ? 'âœ• RECHAZADA'
                                    : esPendiente
                                        ? 'â³ EN CONCILIACIÃ“N'
                                        : 'âœ“ APROBADO',
                                style: TextStyle(
                                  color: esRechazada
                                      ? const Color(0xFF991B1B)
                                      : esPendiente
                                          ? const Color(0xFF92400E)
                                          : const Color(0xFF15803D),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Sello Digital (solo operaciones aprobadas)
                  if (!esRechazada)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.verified_user_outlined, size: 14, color: Color(0xFF64748B)),
                        SizedBox(width: 6),
                        Text(
                          'Sello Digital Bancario Hasani Pay Â· Verificado vÃ­a SPEI',
                          style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                  if (!esAbono && !esRechazada && !esPendiente) ...[
                    const SizedBox(height: 12),
                    // Tarjeta SMS Simulado para el nÃºmero
                    InkWell(
                      onTap: () {
                        _mostrarMensajeSmsSimulado(
                          numeroTelefono: refFinal,
                          productoNombre: conceptoFinal,
                          monto: montoFinal,
                          folio: folioFinal,
                        );
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF86EFAC)),
                          boxShadow: const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: Color(0xFF16A34A),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.mark_email_read_rounded, color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'SMS Recibido en tu LÃ­nea',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF15803D)),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFDCFCE7),
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: const Color(0xFF86EFAC)),
                                        ),
                                        child: const Text('SIMULADO', style: TextStyle(fontSize: 8, fontWeight: FontWeight.w900, color: Color(0xFF15803D))),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Mensaje de texto oficial entregado al nÃºmero $refFinal',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF166534)),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF16A34A)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (!esAbono) ...[
                    const SizedBox(height: 10),
                    InkWell(
                      onTap: () {
                        _abrirAppMensajesNativa(
                          numeroTelefono: refFinal,
                          productoNombre: conceptoFinal,
                          monto: montoFinal,
                          folio: folioFinal,
                        );
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF86EFAC)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.send_to_mobile_rounded, color: Color(0xFF16A34A), size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Transmitir SMS vÃ­a Chip/SIM (Mensajes de Texto)',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF15803D)),
                                  ),
                                  Text(
                                    'Toca para enviar o abrir en la app de Mensajes para $refFinal',
                                    style: const TextStyle(fontSize: 10, color: Color(0xFF166534)),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF16A34A)),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  // Botones de AcciÃ³n: Compartir y Aceptar
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _compartirComprobante(
                              folio: folioFinal,
                              tipoOperacion: esAbono ? 'DepÃ³sito SPEI' : 'Pago de Servicio',
                              concepto: conceptoFinal,
                              ref: refFinal,
                              monto: montoFinal,
                              esAbono: esAbono,
                              fecha: fechaFinal,
                              saldoRestante: saldoFinal,
                            );
                          },
                          icon: const Icon(Icons.share, size: 18, color: Color(0xFF2563EB)),
                          label: const Text('Compartir Comprobante', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: Color(0xFF2563EB)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20)),
                        child: const Text('Aceptar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false, bool isHighlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: isHighlight ? 15 : 13,
                fontWeight: (isBold || isHighlight) ? FontWeight.bold : FontWeight.w500,
                color: isHighlight ? const Color(0xFF047857) : const Color(0xFF0F172A),
                fontFamily: isBold ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===================== INTERFAZ PRINCIPAL =====================

  @override
  Widget build(BuildContext context) {
    if (_session == null) {
      return Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0B0F19), // Deep Midnight
                Color(0xFF0F172A), // Slate 900
                Color(0xFF1E1B4B), // Indigo 950
                Color(0xFF0F172A),
              ],
              stops: [0.0, 0.35, 0.75, 1.0],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: MediaQuery.of(context).size.width < 600 ? 12 : 16,
                  vertical: MediaQuery.of(context).size.width < 600 ? 16 : 32,
                ),
                child: _isRegistering
                    ? _buildRegisterForm()
                    : (_isRecoveringPassword
                        ? _buildForgotPasswordForm()
                        : (_challenge == null ? _buildLoginForm() : _buildTwoFactorForm())),
              ),
            ),
          ),
        ),
      );
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFF3B49DF), // Azul institucional Hasani Web
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
          ),
          padding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24),
          child: SafeArea(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: (screenWidth - (isMobile ? 24 : 48)).clamp(0.0, double.infinity)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Hasani Pay',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isMobile ? 16 : 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        SizedBox(width: isMobile ? 8 : 16),
                        _buildNavBtn('CatÃ¡logo', 0),
                        const SizedBox(width: 4),
                        _buildNavBtn('Historial', 1),
                        if (_session!.rol == 'ADMIN') ...[
                          const SizedBox(width: 4),
                          _buildNavBtn('Admin', 2, isHighlight: true),
                        ],
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isMobile) ...[
                          const SizedBox(width: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Text(
                              _session!.correo,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: _handleLogout,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Salir', style: TextStyle(decoration: TextDecoration.underline, fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: EdgeInsets.all(isMobile ? 12 : 20),
            child: _buildActiveTabBody(),
          ),
        ),
      ),
    );
  }

  Widget _buildNavBtn(String title, int index, {bool isHighlight = false}) {
    final isSelected = _activeNavIndex == index;
    return InkWell(
      onTap: () {
        setState(() => _activeNavIndex = index);
        if (index == 0 && _productos.isEmpty) _cargarCatalogo();
        if (index == 1) _cargarHistorial();
        if (index == 2) _cargarAdminData();
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isHighlight ? const Color(0xFFFDE047) : Colors.white,
            fontWeight: isSelected || isHighlight ? FontWeight.bold : FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildActiveTabBody() {
    switch (_activeNavIndex) {
      case 0:
        return _buildCatalogoTab();
      case 1:
        return _buildHistorialTab();
      case 2:
        return _buildAdminTab();
      default:
        return _buildCatalogoTab();
    }
  }

  // ===================== TARJETA DIGITAL FINTECH & PESTAÃ‘A INICIO =====================

  Widget _buildTarjetaDigitalMercadoPago() {
    final titular = _session?.nombreTitular ?? 'Valeria Guadalupe Calvillo Mendoza';
    final rawCuenta = _session?.numCuenta ?? '0075875798';
    final ultimos4 = rawCuenta.length >= 4 ? rawCuenta.substring(rawCuenta.length - 4) : '5798';
    final numeroTarjetaVisible = '4152 3140 ${rawCuenta.padLeft(8, "0").substring(0, 4)} $ultimos4';
    final numeroTarjetaOculto = '4152 â€¢â€¢â€¢â€¢ â€¢â€¢â€¢â€¢ $ultimos4';

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner de NotificaciÃ³n de DepÃ³sito
          if (_depositoExito != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                border: Border.all(color: const Color(0xFFA7F3D0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bolt, color: Color(0xFF059669), size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _depositoExito!,
                      style: const TextStyle(color: Color(0xFF065F46), fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: Color(0xFF065F46)),
                    onPressed: () => setState(() => _depositoExito = null),
                  ),
                ],
              ),
            ),
          ],

          // TARJETA DIGITAL FINTECH (Estilo Mercado Pago)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                height: 250,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF003882), // Azul vibrante fintech
                      Color(0xFF091F44), // Azul marino noche
                      Color(0xFF040A18), // Profundo elegante
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF002F6C).withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Fila Superior: Marca y Contactless
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.white.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: const [
                                  Icon(Icons.shield_outlined, color: Color(0xFF38BDF8), size: 14),
                                  SizedBox(width: 4),
                                  Text(
                                    'HASANI PAY',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF59E0B).withOpacity(0.25),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'DÃ‰BITO DIGITAL',
                                style: TextStyle(color: Color(0xFFFDE68A), fontSize: 9, fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        const Icon(Icons.contactless, color: Colors.white70, size: 28),
                      ],
                    ),

                    // Chip EMV Dorado Inteligente
                    Row(
                      children: [
                        Container(
                          width: 46,
                          height: 34,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFDF00), Color(0xFFD4AF37), Color(0xFFAA771C)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2))],
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                top: 12,
                                left: 0,
                                right: 0,
                                child: Container(height: 1, color: const Color(0xFF6B4C00)),
                              ),
                              Positioned(
                                top: 20,
                                left: 0,
                                right: 0,
                                child: Container(height: 1, color: const Color(0xFF6B4C00)),
                              ),
                              Positioned(
                                top: 0,
                                bottom: 0,
                                left: 16,
                                child: Container(width: 1, color: const Color(0xFF6B4C00)),
                              ),
                              Positioned(
                                top: 0,
                                bottom: 0,
                                right: 16,
                                child: Container(width: 1, color: const Color(0xFF6B4C00)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.lock_outline, color: Colors.white38, size: 16),
                      ],
                    ),

                    // NÃºmero de Tarjeta (FittedBox para responsividad sin desbordamiento)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: FittedBox(
                            alignment: Alignment.centerLeft,
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _ocultarDatosTarjeta ? numeroTarjetaOculto : numeroTarjetaVisible,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                                letterSpacing: 2,
                                shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
                              ),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                _ocultarDatosTarjeta ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                color: Colors.white70,
                                size: 18,
                              ),
                              visualDensity: VisualDensity.compact,
                              tooltip: _ocultarDatosTarjeta ? 'Mostrar datos' : 'Ocultar datos',
                              onPressed: () => setState(() => _ocultarDatosTarjeta = !_ocultarDatosTarjeta),
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy_outlined, color: Colors.white70, size: 17),
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Copiar nÃºmero de tarjeta',
                              onPressed: () => _copiarAlPortapapeles(
                                numeroTarjetaVisible.replaceAll(' ', ''),
                                'Â¡NÃºmero de tarjeta digital copiado al portapapeles!',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Fila Inferior: Titular, Vencimiento, CVV y Franquicia
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Titular
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'TITULAR',
                                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9, letterSpacing: 0.8),
                              ),
                              Text(
                                titular.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Vencimiento
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'VENCE',
                                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9, letterSpacing: 0.8),
                              ),
                              Text(
                                '11/29',
                                style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                              ),
                            ],
                          ),
                        ),
                        // CVV DinÃ¡mico
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'CVV',
                                style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9, letterSpacing: 0.8),
                              ),
                              Text(
                                _ocultarDatosTarjeta ? 'â€¢â€¢â€¢' : '734',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'monospace'),
                              ),
                            ],
                          ),
                        ),
                        // Franquicia Mastercard
                        SizedBox(
                          width: 44,
                          height: 28,
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: const BoxDecoration(color: Color(0xFFEB001B), shape: BoxShape.circle),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(color: const Color(0xFFF79E1B).withOpacity(0.85), shape: BoxShape.circle),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // PANEL DE SALDO, CLABE Y DEPÃ“SITO DIARIO AUTOMÃTICO (+$3,000 MXN)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 2))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  'Saldo disponible en tarjeta',
                                  style: TextStyle(color: Color(0xFF64748B), fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 4),
                                InkWell(
                                  onTap: () => setState(() => _ocultarSaldo = !_ocultarSaldo),
                                  child: Icon(
                                    _ocultarSaldo ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                    size: 16,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _ocultarSaldo ? '\$ â€¢â€¢â€¢â€¢â€¢â€¢ MXN' : _currencyFormat.format(_session?.saldo ?? 0),
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                                letterSpacing: -0.5,
                              ),
                            ),
                          ],
                        ),
                        // Badge de Cuenta
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('CLABE SPEI', style: TextStyle(color: Color(0xFF64748B), fontSize: 10)),
                            InkWell(
                              onTap: () => _copiarAlPortapapeles('012180007587579801', 'Â¡CLABE interbancaria copiada!'),
                              child: Row(
                                children: const [
                                  Text(
                                    '012180007587579801',
                                    style: TextStyle(fontSize: 11, fontFamily: 'monospace', fontWeight: FontWeight.bold, color: Color(0xFF2563EB)),
                                  ),
                                  SizedBox(width: 4),
                                  Icon(Icons.copy, size: 12, color: Color(0xFF2563EB)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const Divider(height: 24),

                    // CONTROL DE DEPÃ“SITO: SOLO EL ADMIN PUEDE DEPOSITAR
                    if (_session?.rol == 'ADMIN') ...[
                      ElevatedButton.icon(
                        onPressed: _procesandoDeposito ? null : () => _realizarDepositoDiario(monto: 3000.0),
                        icon: _procesandoDeposito
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.bolt, color: Color(0xFFFDE047), size: 22),
                        label: Text(
                          _procesandoDeposito ? 'Acreditando depÃ³sito SPEIâ€¦' : 'Depositar Saldo (+\$3,000 MXN)',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.admin_panel_settings, size: 14, color: Color(0xFF16A34A)),
                          SizedBox(width: 4),
                          Text(
                            'FunciÃ³n exclusiva de Administrador Â· Abono diario SPEI directo',
                            style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.shield_outlined, size: 18, color: Color(0xFF2563EB)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Tarjeta activa y protegida. Solo el Administrador puede realizar depÃ³sitos o recargas a esta cuenta.',
                                style: TextStyle(fontSize: 11, color: Color(0xFF334155), fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }


  // ===================== REELS DE RECARGAS Y SELECCIÃ“N DE COMPAÃ‘ÃA =====================

  ProductModel _resolverProductoParaCompania(String companiaId) {
    final cid = companiaId.toUpperCase();
    final match = _productos.firstWhere(
      (p) => p.descripcion.toUpperCase().contains(cid) || p.codigo.toUpperCase().contains(cid),
      orElse: () {
        if (cid == 'TELCEL') {
          return ProductModel(
            idProducto: 101,
            codigo: 'PROD-101',
            descripcion: 'Recarga Tiempo Aire Telcel',
            categoria: 'TELEFONÃA',
            montoMinimo: 10.0,
            montoMaximo: 500.0,
          );
        } else if (cid == 'ATT' || cid == 'AT&T') {
          return ProductModel(
            idProducto: 102,
            codigo: 'PROD-ATT',
            descripcion: 'Recarga Tiempo Aire AT&T',
            categoria: 'TELEFONÃA',
            montoMinimo: 10.0,
            montoMaximo: 500.0,
          );
        } else if (cid == 'MOVISTAR') {
          return ProductModel(
            idProducto: 103,
            codigo: 'PROD-MOVISTAR',
            descripcion: 'Recarga Tiempo Aire Movistar',
            categoria: 'TELEFONÃA',
            montoMinimo: 10.0,
            montoMaximo: 500.0,
          );
        } else if (cid == 'BAIT') {
          return ProductModel(
            idProducto: 109,
            codigo: 'PROD-BAIT',
            descripcion: 'Recarga Saldo e Internet Bait',
            categoria: 'TELEFONÃA',
            montoMinimo: 10.0,
            montoMaximo: 500.0,
          );
        } else if (cid == 'UNEFON') {
          return ProductModel(
            idProducto: 110,
            codigo: 'PROD-UNEFON',
            descripcion: 'Recarga Tiempo Aire Unefon',
            categoria: 'TELEFONÃA',
            montoMinimo: 10.0,
            montoMaximo: 500.0,
          );
        } else {
          return ProductModel(
            idProducto: 111,
            codigo: 'PROD-VIRGIN',
            descripcion: 'Recarga Virgin Mobile MÃ©xico',
            categoria: 'TELEFONÃA',
            montoMinimo: 10.0,
            montoMaximo: 500.0,
          );
        }
      },
    );
    return match;
  }

  Widget _buildReelsRecargasCompanias() {
    final companias = [
      {
        'id': 'TELCEL',
        'nombre': 'Telcel',
        'tag': 'Sin LÃ­mite',
        'sub': 'Paquetes y Saldo',
        'color': const Color(0xFF002F6C),
        'gradient': [const Color(0xFF002F6C), const Color(0xFF0056B3)],
        'icon': Icons.phone_android,
      },
      {
        'id': 'ATT',
        'nombre': 'AT&T',
        'tag': 'AT&T MÃ¡s',
        'sub': 'Tiempo Aire y GB',
        'color': const Color(0xFF00A8E0),
        'gradient': [const Color(0xFF0072CE), const Color(0xFF00A8E0)],
        'icon': Icons.cell_tower,
      },
      {
        'id': 'MOVISTAR',
        'nombre': 'Movistar',
        'tag': 'Ilimitado',
        'sub': 'Prepago y Datos',
        'color': const Color(0xFF0B8043),
        'gradient': [const Color(0xFF065F46), const Color(0xFF10B981)],
        'icon': Icons.wifi_calling_3,
      },
      {
        'id': 'BAIT',
        'nombre': 'Bait',
        'tag': 'Red AltÃ¡n',
        'sub': 'Internet Ilimitado',
        'color': const Color(0xFF7C3AED),
        'gradient': [const Color(0xFF5B21B6), const Color(0xFF8B5CF6)],
        'icon': Icons.bolt,
      },
      {
        'id': 'UNEFON',
        'nombre': 'Unefon',
        'tag': 'Ilimitado',
        'sub': 'Por DÃ­a o Mes',
        'color': const Color(0xFFD97706),
        'gradient': [const Color(0xFFB45309), const Color(0xFFF59E0B)],
        'icon': Icons.wb_sunny_outlined,
      },
      {
        'id': 'VIRGIN',
        'nombre': 'Virgin',
        'tag': 'Rock & Data',
        'sub': 'MÃºsica Ilimitada',
        'color': const Color(0xFFE11D48),
        'gradient': [const Color(0xFF9F1239), const Color(0xFFF43F5E)],
        'icon': Icons.music_note,
      },
    ];

    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF7C3AED)]),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.flash_on, color: Colors.white, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Recargas TelefÃ³nicas RÃ¡pidas (Reels)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                      Text(
                        'Toca tu compaÃ±Ã­a para recargar saldo o paquetes al instante',
                        style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () => _abrirModalRecargaCompania(companiaId: 'TELCEL'),
                icon: const Icon(Icons.add_shopping_cart, size: 16),
                label: const Text('Nueva Recarga'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 145,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: companias.length,
              itemBuilder: (context, index) {
                final c = companias[index];
                final isSelected = _filtroBusqueda.toUpperCase() == (c['id'] as String);
                final grad = c['gradient'] as List<Color>;

                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: InkWell(
                    onTap: () => _abrirModalRecargaCompania(companiaId: c['id'] as String),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 115,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: grad,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected ? Colors.white : Colors.white.withOpacity(0.2),
                          width: isSelected ? 2.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (c['color'] as Color).withOpacity(0.35),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.white,
                              child: Icon(c['icon'] as IconData, color: c['color'] as Color, size: 20),
                            ),
                          ),
                          Column(
                            children: [
                              Text(
                                c['nombre'] as String,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 13,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  c['tag'] as String,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.bolt, size: 12, color: c['color'] as Color),
                                Text(
                                  'Recargar',
                                  style: TextStyle(
                                    color: c['color'] as Color,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _abrirModalRecargaCompania({String companiaId = 'TELCEL'}) {
    String companiaActual = companiaId.toUpperCase();
    ProductModel prodActual = _resolverProductoParaCompania(companiaActual);
    List<PlanItem> planesActuales = CatalogoPlanes.obtenerPlanesParaProducto(prodActual);
    String montoInicial = planesActuales.isNotEmpty ? planesActuales.first.precio.toStringAsFixed(2) : '100.00';

    final telCtrl = TextEditingController();
    final montoCtrl = TextEditingController(text: montoInicial);
    final pinCtrl = TextEditingController(text: _session?.pinSeguridad ?? '1234');
    String? localError;
    bool isSubmitting = false;
    bool mostrarPin = false;

    final companiasList = [
      {'id': 'TELCEL', 'nombre': 'Telcel', 'color': const Color(0xFF002F6C), 'icon': Icons.phone_android},
      {'id': 'ATT', 'nombre': 'AT&T', 'color': const Color(0xFF00A8E0), 'icon': Icons.cell_tower},
      {'id': 'MOVISTAR', 'nombre': 'Movistar', 'color': const Color(0xFF0B8043), 'icon': Icons.wifi_calling_3},
      {'id': 'BAIT', 'nombre': 'Bait', 'color': const Color(0xFF7C3AED), 'icon': Icons.bolt},
      {'id': 'UNEFON', 'nombre': 'Unefon', 'color': const Color(0xFFD97706), 'icon': Icons.wb_sunny_outlined},
      {'id': 'VIRGIN', 'nombre': 'Virgin', 'color': const Color(0xFFE11D48), 'icon': Icons.music_note},
    ];

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final compInfo = companiasList.firstWhere((c) => c['id'] == companiaActual, orElse: () => companiasList.first);
          final colorTema = compInfo['color'] as Color;

          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Encabezado
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: colorTema.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: colorTema.withOpacity(0.3)),
                                ),
                                child: Icon(compInfo['icon'] as IconData, color: colorTema, size: 24),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Recargas ' + (compInfo['nombre'] as String),
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colorTema),
                                  ),
                                  const Text(
                                    'Tiempo aire y paquetes al instante',
                                    style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                            onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Selector de CompaÃ±Ã­as
                      const Text(
                        'Elige tu compaÃ±Ã­a telefÃ³nica:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 42,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: companiasList.map((comp) {
                            final isSel = comp['id'] == companiaActual;
                            final col = comp['color'] as Color;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(comp['icon'] as IconData, size: 14, color: isSel ? Colors.white : col),
                                    const SizedBox(width: 6),
                                    Text(
                                      comp['nombre'] as String,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isSel ? Colors.white : const Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                                selected: isSel,
                                selectedColor: col,
                                backgroundColor: const Color(0xFFF1F5F9),
                                onSelected: isSubmitting
                                    ? null
                                    : (selected) {
                                        if (selected) {
                                          setModalState(() {
                                            companiaActual = comp['id'] as String;
                                            prodActual = _resolverProductoParaCompania(companiaActual);
                                            planesActuales = CatalogoPlanes.obtenerPlanesParaProducto(prodActual);
                                            if (planesActuales.isNotEmpty) {
                                              montoCtrl.text = planesActuales.first.precio.toStringAsFixed(2);
                                            }
                                          });
                                        }
                                      },
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // NÃºmero Celular
                      const Text(
                        'NÃºmero celular a recargar (10 dÃ­gitos)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: telCtrl,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1),
                        decoration: InputDecoration(
                          prefixIcon: Icon(Icons.phone_iphone, color: colorTema),
                          hintText: 'Ej. 5512345678',
                          counterText: '',
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Montos RÃ¡pidos
                      const Text(
                        'Montos rÃ¡pidos comunes:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [20.0, 30.0, 50.0, 100.0, 150.0, 200.0, 300.0, 500.0].map((m) {
                          final isSel = (double.tryParse(montoCtrl.text) ?? 0) == m;
                          return InkWell(
                            onTap: isSubmitting
                                ? null
                                : () => setModalState(() => montoCtrl.text = m.toStringAsFixed(2)),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isSel ? colorTema : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: isSel ? colorTema : const Color(0xFFCBD5E1)),
                              ),
                              child: Text(
                                _currencyFormat.format(m),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSel ? Colors.white : const Color(0xFF1E293B),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),

                      // Paquetes destacados de la compaÃ±Ã­a
                      if (planesActuales.isNotEmpty) ...[
                        Row(
                          children: [
                            Icon(Icons.inventory_2_outlined, size: 14, color: colorTema),
                            const SizedBox(width: 6),
                            Text(
                              'Paquetes recomendados de ' + (compInfo['nombre'] as String) + ':',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 100,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: planesActuales.length,
                            itemBuilder: (context, idx) {
                              final plan = planesActuales[idx];
                              final isSel = (double.tryParse(montoCtrl.text) ?? 0) == plan.precio;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: InkWell(
                                  onTap: isSubmitting
                                      ? null
                                      : () => setModalState(() => montoCtrl.text = plan.precio.toStringAsFixed(2)),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 170,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: isSel ? colorTema.withOpacity(0.08) : Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isSel ? colorTema : const Color(0xFFE2E8F0),
                                        width: isSel ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          plan.titulo,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: isSel ? colorTema : const Color(0xFF0F172A),
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _currencyFormat.format(plan.precio),
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w900,
                                                color: colorTema,
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF1F5F9),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                plan.vigencia,
                                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF475569)),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Resumen de Saldo y Tarjeta Digital
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('MÃ‰TODO DE PAGO', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9, letterSpacing: 0.5)),
                                const SizedBox(height: 2),
                                Text(
                                  'Tarjeta Hasani â€¢â€¢â€¢â€¢ ' + (_session != null && _session!.numCuenta.length >= 4 ? _session!.numCuenta.substring(_session!.numCuenta.length - 4) : '5798'),
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text('SALDO DISPONIBLE', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 9, letterSpacing: 0.5)),
                                const SizedBox(height: 2),
                                Text(
                                  _currencyFormat.format(_session?.saldo ?? 0),
                                  style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 13, fontWeight: FontWeight.w900),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // PIN y Monto
                      Row(
                        children: [
                          Expanded(
                            flex: 1,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('PIN (4 dÃ­gitos)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF334155))),
                                const SizedBox(height: 4),
                                TextField(
                                  controller: pinCtrl,
                                  obscureText: !mostrarPin,
                                  keyboardType: TextInputType.number,
                                  maxLength: 4,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 2),
                                  decoration: InputDecoration(
                                    counterText: '',
                                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        mostrarPin ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                        size: 16,
                                        color: const Color(0xFF64748B),
                                      ),
                                      onPressed: () => setModalState(() => mostrarPin = !mostrarPin),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Monto final', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF334155))),
                                const SizedBox(height: 4),
                                TextField(
                                  controller: montoCtrl,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.allow(RegExp(r'^\d{0,10}(\.\d{0,2})?$')),
                                  ],
                                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Color(0xFF0F172A)),
                                  decoration: InputDecoration(
                                    prefixText: '\$ ',
                                    contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      if (localError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            border: Border.all(color: const Color(0xFFFECACA)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            localError!,
                            style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // Botones de acciÃ³n
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                            child: const Text('Cancelar', style: TextStyle(color: Color(0xFF64748B))),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorTema,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: isSubmitting
                                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : const Icon(Icons.flash_on, size: 18),
                            label: Text(
                              isSubmitting ? 'Procesando...' : 'Recargar Celular',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    final montoTxt = montoCtrl.text.trim();
                                    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(montoTxt)) {
                                      setModalState(() => localError = 'Ingresa un monto vÃ¡lido (mÃ¡ximo 2 decimales)');
                                      return;
                                    }
                                    final monto = double.tryParse(montoTxt);
                                    if (monto == null || monto <= 0) {
                                      setModalState(() => localError = 'Ingresa un monto vÃ¡lido mayor a cero');
                                      return;
                                    }
                                    if (prodActual.montoMinimo != null && monto < prodActual.montoMinimo!) {
                                      setModalState(() => localError = 'El monto mÃ­nimo es ${_currencyFormat.format(prodActual.montoMinimo)}');
                                      return;
                                    }
                                    if (prodActual.montoMaximo != null && monto > prodActual.montoMaximo!) {
                                      setModalState(() => localError = 'El monto mÃ¡ximo es ${_currencyFormat.format(prodActual.montoMaximo)}');
                                      return;
                                    }
                                    final tel = telCtrl.text.trim();
                                    if (!RegExp(r'^\d{10}$').hasMatch(tel)) {
                                      setModalState(() => localError = 'Ingresa un nÃºmero celular vÃ¡lido de 10 dÃ­gitos numÃ©ricos');
                                      return;
                                    }
                                    if (!RegExp(r'^\d{4}$').hasMatch(pinCtrl.text.trim())) {
                                      setModalState(() => localError = 'Ingresa tu PIN de seguridad de 4 dÃ­gitos numÃ©ricos');
                                      return;
                                    }
                                    if (_session != null && monto > _session!.saldo) {
                                      setModalState(() => localError = 'Saldo insuficiente. Saldo disponible: ' + _currencyFormat.format(_session!.saldo));
                                      return;
                                    }
                                    if (_session == null || _session!.numCuenta.trim().isEmpty || _session!.clienteId <= 0) {
                                      setModalState(() => localError = 'Tu sesiÃ³n no tiene una cuenta bancaria vÃ¡lida asociada.');
                                      return;
                                    }

                                    setModalState(() {
                                      isSubmitting = true;
                                      localError = null;
                                    });

                                    try {
                                      final req = PagoRequest(
                                        numeroCuenta: _session!.numCuenta.trim(),
                                        clienteId: _session!.clienteId,
                                        idProducto: prodActual.idProducto,
                                        precio: monto,
                                        telefonoReferencia: tel,
                                        pin: pinCtrl.text.trim(),
                                      );

                                      final resp = await HasaniApiService.procesarPago(_session!.token, req);
                                      Navigator.of(ctx).pop();
                                      _mostrarComprobanteDialog(
                                        resp,
                                        productoNombre: prodActual.descripcion + ' - ' + companiaActual,
                                        monto: monto,
                                        ref: tel,
                                        esAbono: false,
                                      );

                                      if (resp.saldoPosterior != null) {
                                        setState(() {
                                          _session = UserSessionModel(
                                            token: _session!.token,
                                            correo: _session!.correo,
                                            clienteId: _session!.clienteId,
                                            numCuenta: _session!.numCuenta.trim(),
                                            saldo: resp.saldoPosterior!,
                                            rol: _session!.rol,
                                            pinSeguridad: _session!.pinSeguridad,
                                            sessionId: _session!.sessionId,
                                            nombreTitular: _session!.nombreTitular,
                                          );
                                        });
                                      }
                                      _cargarHistorial();
                                    } catch (err) {
                                      setModalState(() {
                                        isSubmitting = false;
                                        localError = err.toString().replaceAll('Exception:', '').trim();
                                      });
                                    }
                                  },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ===================== PESTAÃ‘A CATÃLOGO =====================

  Widget _buildCatalogoTab() {
    final prodsFiltrados = _productos.where((p) {
      final matchText = _filtroBusqueda.isEmpty ||
          p.descripcion.toLowerCase().contains(_filtroBusqueda.toLowerCase()) ||
          p.codigo.toLowerCase().contains(_filtroBusqueda.toLowerCase());
      final matchCat = _filtroCategoria == 'Todas' || p.categoria.toUpperCase() == _filtroCategoria.toUpperCase();
      return matchText && matchCat;
    }).toList();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tarjeta Digital estilo Mercado Pago & Acciones RÃ¡pidas
          _buildTarjetaDigitalMercadoPago(),

          // Reels de Recargas MÃ³viles y SelecciÃ³n de CompaÃ±Ã­a
          _buildReelsRecargasCompanias(),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'CatÃ¡logo GestoPago',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Servicios, recargas telefÃ³nicas y entretenimiento con cargo directo',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Color(0xFF64748B)),
                tooltip: 'Actualizar catÃ¡logo',
                onPressed: _cargarCatalogo,
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['Todas', 'TELEFONIA', 'SERVICIOS', 'ENTRETENIMIENTO'].map((cat) {
                final selected = _filtroCategoria == cat;
                final label = cat == 'Todas'
                    ? 'Todos'
                    : cat == 'TELEFONIA'
                        ? 'TelefonÃ­a y Recargas'
                        : cat == 'SERVICIOS'
                            ? 'Pago de Servicios'
                            : 'Entretenimiento';
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setState(() => _filtroCategoria = cat),
                    selectedColor: const Color(0xFF3A2FD0),
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : const Color(0xFF334155),
                    ),
                    side: BorderSide(color: selected ? const Color(0xFF3A2FD0) : const Color(0xFFE2E8F0)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          // Buscador y Filtros en tarjeta
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: LayoutBuilder(
              builder: (context, filterConstraints) {
                final searchField = TextField(
                  onChanged: (val) => setState(() => _filtroBusqueda = val),
                  decoration: const InputDecoration(
                    hintText: 'Buscar servicios (Telcel, CFE, Netflix, etc.)...',
                    prefixIcon: Icon(Icons.search, size: 20, color: Color(0xFF64748B)),
                    isDense: true,
                  ),
                );
                final categoryDropdown = DropdownButtonFormField<String>(
                  value: _filtroCategoria,
                  isExpanded: true,
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10), isDense: true),
                  items: ['Todas', 'ENTRETENIMIENTO', 'TELEFONIA', 'SERVICIOS']
                      .map((cat) => DropdownMenuItem(value: cat, child: Text(cat, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _filtroCategoria = val);
                  },
                );
                if (filterConstraints.maxWidth < 560) {
                  return Column(
                    children: [
                      searchField,
                      const SizedBox(height: 10),
                      categoryDropdown,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(flex: 2, child: searchField),
                    const SizedBox(width: 12),
                    Expanded(child: categoryDropdown),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          _loadingProductos
              ? const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
              : prodsFiltrados.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.inventory_2_outlined, size: 48, color: Color(0xFF94A3B8)),
                            const SizedBox(height: 8),
                            const Text('No se encontraron productos', style: TextStyle(color: Color(0xFF64748B))),
                            const SizedBox(height: 12),
                            ElevatedButton(onPressed: _cargarCatalogo, child: const Text('Reintentar')),
                          ],
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        int crossAxisCount = 3;
                        if (constraints.maxWidth < 600) {
                          crossAxisCount = 1;
                        } else if (constraints.maxWidth < 900) {
                          crossAxisCount = 2;
                        }
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            mainAxisExtent: crossAxisCount == 1 ? 305 : 320,
                          ),
                          itemCount: prodsFiltrados.length,
                          itemBuilder: (context, index) {
                            final p = prodsFiltrados[index];
                            return _buildProductCard(p);
                          },
                        );
                      },
                    ),
        ],
      ),
    );
  }

  Widget _buildProductCard(ProductModel p) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Contenedor Logo / Imagen
            Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Center(
                child: _buildProductImage(p),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              ProductModel.sanitizar(p.descripcion),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${ProductModel.sanitizar(p.categoria)} Â· ${p.codigo}',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF3A2FD0)),
              ),
            ),
            Builder(
              builder: (context) {
                final planesCard = CatalogoPlanes.obtenerPlanesParaProducto(p);
                if (planesCard.isEmpty) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFBFDBFE)),
                  ),
                  child: Text(
                    '${planesCard.first.titulo}: ${_currencyFormat.format(planesCard.first.precio)}',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF1D4ED8)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              },
            ),
            const Spacer(),
            if (p.montoMinimo != null && p.montoMaximo != null)
              Text(
                'Rango: ${_currencyFormat.format(p.montoMinimo)} â€“ ${_currencyFormat.format(p.montoMaximo)}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
              ),
            Text(
              'ComisiÃ³n: ${_currencyFormat.format(p.comision ?? 0)}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => _abrirModalCompra(p),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
                child: const Text('Comprar / Pagar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductImage(ProductModel p) {
    final fallback = _buildBrandBadge(ProductModel.sanitizar(p.descripcion), p.codigo);
    final rawUrl = p.imagenUrl?.trim() ?? '';
    if (rawUrl.isEmpty || rawUrl.endsWith('.svg')) {
      return fallback;
    }
    final resolvedUrl = rawUrl.startsWith('http://') || rawUrl.startsWith('https://')
        ? rawUrl
        : '${HasaniApiService.currentBaseUrl}${rawUrl.startsWith('/') ? rawUrl : '/$rawUrl'}';

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.network(
        resolvedUrl,
        height: 82,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  Widget _buildBrandBadge(String desc, String cod) {
    final s = '${desc.toUpperCase()} ${cod.toUpperCase()}';
    String label = 'HASANI';
    Color color = const Color(0xFF2563EB);

    if (s.contains('NETFLIX')) {
      label = 'NETFLIX';
      color = const Color(0xFFE50914);
    } else if (s.contains('SPOTIFY')) {
      label = 'SPOTIFY';
      color = const Color(0xFF1DB954);
    } else if (s.contains('TELCEL')) {
      label = 'TELCEL';
      color = const Color(0xFF002F6C);
    } else if (s.contains('CFE')) {
      label = 'CFE';
      color = const Color(0xFF007A33);
    } else if (s.contains('TELMEX')) {
      label = 'TELMEX';
      color = const Color(0xFF0072CE);
    } else if (s.contains('ATT') || s.contains('AT&T')) {
      label = 'AT&T';
      color = const Color(0xFF00A8E0);
    } else if (s.contains('MOVISTAR')) {
      label = 'MOVISTAR';
      color = const Color(0xFF019DF4);
    } else if (s.contains('IZZI')) {
      label = 'IZZI';
      color = const Color(0xFFFF5900);
    } else if (s.contains('TOTALPLAY')) {
      label = 'TOTALPLAY';
      color = const Color(0xFFEE2737);
    } else if (s.contains('BAIT')) {
      label = 'BAIT';
      color = const Color(0xFF7C3AED);
    } else if (s.contains('UNEFON')) {
      label = 'UNEFON';
      color = const Color(0xFFD97706);
    } else if (s.contains('VIRGIN')) {
      label = 'VIRGIN';
      color = const Color(0xFFE11D48);
    } else if (!s.contains('HASANI')) {
      final sep = desc.indexOf(' - ');
      final extracted = (sep > 0 ? desc.substring(0, sep) : desc).trim();
      if (extracted.isNotEmpty) {
        label = extracted.length > 18 ? '${extracted.substring(0, 18)}â€¦' : extracted;
        const palette = [
          Color(0xFF1D4ED8),
          Color(0xFF0F766E),
          Color(0xFF7C3AED),
          Color(0xFFB45309),
          Color(0xFFBE123C),
          Color(0xFF0369A1),
        ];
        color = palette[extracted.hashCode.abs() % palette.length];
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color, letterSpacing: 1),
      ),
    );
  }

  // ===================== PESTAÃ‘A HISTORIAL =====================

  Widget _buildHistorialTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Historial y Movimientos',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                  ),
                  Text(
                    'Toca cualquier operaciÃ³n para abrir y compartir su comprobante digital',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, color: Color(0xFF64748B)),
              tooltip: 'Actualizar movimientos',
              onPressed: _cargarHistorial,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: _loadingHistorial
              ? const Center(child: CircularProgressIndicator())
              : _historial.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.receipt_long_outlined, size: 48, color: Color(0xFF94A3B8)),
                          SizedBox(height: 8),
                          Text('No tienes transacciones registradas', style: TextStyle(color: Color(0xFF64748B))),
                        ],
                      ),
                    )
                  : Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                      child: ListView.separated(
                        itemCount: _historial.length,
                        separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        itemBuilder: (context, index) {
                          final t = _historial[index];
                          final esAbono = t.esAbono;
                          final est = (t.estatusTransaccion ?? '').toUpperCase();
                          final esRechazada = est == 'RECHAZADA' || est == 'REVERSADA' || t.codigoRespuesta == -1;
                          final esPendiente = est == 'PENDIENTE' || est == 'EN_CONCILIACION';
                          final montoStr = _currencyFormat.format(t.precio ?? (esAbono ? 3000.0 : 0.0));
                          final colorMonto = esRechazada
                              ? const Color(0xFF94A3B8)
                              : (esAbono ? const Color(0xFF16A34A) : const Color(0xFF0F172A));
                          final bgIcon = esRechazada
                              ? const Color(0xFFFEE2E2)
                              : (esAbono ? const Color(0xFFDCFCE7) : const Color(0xFFEFF6FF));
                          final icon = esRechazada
                              ? Icons.cancel_outlined
                              : (esAbono ? Icons.arrow_downward_rounded : Icons.shopping_bag_outlined);
                          final titulo = t.productoDescripcion ?? t.mensajeRespuesta ?? (esAbono ? 'DepÃ³sito SPEI Abono Diario' : 'Pago de Servicio');
                          final refStr = t.telefonoReferencia ?? (esAbono ? 'SPEI-5798' : 'N/A');
                          final fechaStr = t.fecha != null ? DateFormat('dd/MM/yyyy HH:mm').format(t.fecha!) : 'Hoy';

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            onTap: () => _mostrarComprobanteDialog(
                              t,
                              productoNombre: titulo,
                              monto: t.precio,
                              ref: refStr,
                              esAbono: esAbono,
                            ),
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(color: bgIcon, shape: BoxShape.circle),
                              child: Icon(
                                icon,
                                color: esRechazada
                                    ? const Color(0xFFDC2626)
                                    : (esAbono ? const Color(0xFF16A34A) : const Color(0xFF2563EB)),
                                size: 22,
                              ),
                            ),
                            title: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    titulo,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  '${esAbono ? "+" : esRechazada ? "" : "-"}$montoStr',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                    color: colorMonto,
                                    decoration: esRechazada ? TextDecoration.lineThrough : null,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Ref: $refStr Â· $fechaStr',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: esRechazada
                                          ? const Color(0xFFFEE2E2)
                                          : esPendiente
                                              ? const Color(0xFFFEF3C7)
                                              : const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      esRechazada ? 'Rechazada' : (esPendiente ? 'En proceso' : 'Aprobada'),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: esRechazada
                                            ? const Color(0xFF991B1B)
                                            : esPendiente
                                                ? const Color(0xFF92400E)
                                                : const Color(0xFF15803D),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF94A3B8)),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  // ===================== PESTAÃ‘A ADMINISTRACIÃ“N =====================

  Widget _buildAdminTab() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Panel de AdministraciÃ³n Hasani Pay',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                    ),
                    Text(
                      'GestiÃ³n de usuarios, saldos, datos y auditorÃ­a de transacciones',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Color(0xFF64748B)),
                onPressed: _cargarAdminData,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_adminExito != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                border: Border.all(color: const Color(0xFFA7F3D0)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Color(0xFF065F46), size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_adminExito!, style: const TextStyle(color: Color(0xFF065F46), fontSize: 13, fontWeight: FontWeight.w500))),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: Color(0xFF065F46)),
                    onPressed: () => setState(() => _adminExito = null),
                  ),
                ],
              ),
            ),
          if (_adminError != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                border: Border.all(color: const Color(0xFFFCA5A5)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_adminError!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13, fontWeight: FontWeight.w500))),
                  IconButton(
                    icon: const Icon(Icons.close, size: 16, color: Color(0xFF991B1B)),
                    onPressed: () => setState(() => _adminError = null),
                  ),
                ],
              ),
            ),
          // KPI CARDS RESPONSIVAS
          if (_adminDashboard != null)
            LayoutBuilder(
              builder: (context, constraints) {
                final double cardWidth = constraints.maxWidth < 650
                    ? (constraints.maxWidth - 12) / 2
                    : (constraints.maxWidth - 36) / 4;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(width: cardWidth, child: _buildKpiCard('Total Usuarios', '${_adminDashboard!.totalUsuarios}', 'Registrados', Colors.blue)),
                    SizedBox(width: cardWidth, child: _buildKpiCard('Saldo en Cuentas', _currencyFormat.format(_adminDashboard!.saldoTotalSistema), 'Fondos totales', Colors.green)),
                    SizedBox(width: cardWidth, child: _buildKpiCard('Total Operaciones', '${_adminDashboard!.totalTransacciones}', 'Procesadas', Colors.purple)),
                    SizedBox(width: cardWidth, child: _buildKpiCard('Operaciones Exitosas', '${_adminDashboard!.transaccionesExitosas}', 'Aprobadas', Colors.teal)),
                  ],
                );
              },
            ),
          const SizedBox(height: 24),
          // SECCIÃ“N USUARIOS
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text('Usuarios y Cuentas (Dar los datos)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                          SizedBox(height: 4),
                          Text('Consulta tarjeta, saldo disponible y PIN de seguridad de cada usuario', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: _abrirModalAdminCrearCliente,
                        icon: const Icon(Icons.person_add_alt_1, size: 18),
                        label: const Text('Agregar Nuevo Cliente'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _loadingAdmin
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('ID', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('Correo', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('Cliente', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('Tarjeta / Cuenta', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('Saldo Actual', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('PIN Seguridad', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('Rol', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('Estatus', style: TextStyle(fontWeight: FontWeight.bold))),
                              DataColumn(label: Text('AcciÃ³n', style: TextStyle(fontWeight: FontWeight.bold))),
                            ],
                            rows: _adminUsuarios.map((u) {
                              return DataRow(cells: [
                                DataCell(Text('${u.id}')),
                                DataCell(Text(u.correo, style: const TextStyle(fontWeight: FontWeight.w600))),
                                DataCell(Text(u.nombreCliente)),
                                DataCell(Text(u.numCuenta ?? 'N/A', style: const TextStyle(fontFamily: 'monospace'))),
                                DataCell(Text(_currencyFormat.format(u.saldo), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF047857)))),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(4)),
                                        child: Text(u.pinSeguridad, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        icon: const Icon(Icons.copy, size: 16, color: Color(0xFF64748B)),
                                        tooltip: 'Copiar PIN',
                                        onPressed: () {
                                          Clipboard.setData(ClipboardData(text: u.pinSeguridad));
                                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('PIN copiado: ${u.pinSeguridad}')));
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: u.rol == 'ADMIN' ? const Color(0xFFDBEAFE) : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(u.rol, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: u.rol == 'ADMIN' ? const Color(0xFF1E40AF) : const Color(0xFF475569))),
                                  ),
                                ),
                                DataCell(
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: u.activo ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: u.activo ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5)),
                                    ),
                                    child: Text(
                                      u.activo ? 'ACTIVO' : 'BAJA',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: u.activo ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                                      ),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ElevatedButton(
                                        onPressed: (u.numCuenta == null || _procesandoDeposito)
                                            ? null
                                            : () => _realizarDepositoDiario(
                                                  numeroCuenta: u.numCuenta,
                                                  monto: 3000.0,
                                                  nombreDestino: u.nombreCliente,
                                                ),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF16A34A),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        ),
                                        child: const Text('+\$3,000', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 6),
                                      OutlinedButton(
                                        onPressed: () => _abrirModalRecarga(u),
                                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4)),
                                        child: const Text('Recargar', style: TextStyle(fontSize: 11)),
                                      ),
                                      const SizedBox(width: 6),
                                      ElevatedButton(
                                        onPressed: () => _confirmarCambioEstado(u),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: u.activo ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        ),
                                        child: Text(
                                          u.activo ? 'Dar de Baja' : 'Dar de Alta',
                                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ]);
                            }).toList(),
                          ),
                        ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),


          // SECCIÃ“N TRANSACCIONES GLOBALES
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Historial General de Transacciones', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Folio', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Fecha', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Cuenta', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Referencia', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Monto', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Estatus', style: TextStyle(fontWeight: FontWeight.bold))),
                      ],
                      rows: _adminTransacciones.map((t) {
                        final isSuccess = t.estatus == 'EXITOSA';
                        return DataRow(cells: [
                          DataCell(Text(t.folio, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold))),
                          DataCell(Text(t.fechaCreacion != null ? DateFormat('dd/MM/yyyy HH:mm').format(t.fechaCreacion!) : 'N/A')),
                          DataCell(Text(t.numeroCuenta, style: const TextStyle(fontFamily: 'monospace'))),
                          DataCell(Text(t.telefonoReferencia)),
                          DataCell(Text(_currencyFormat.format(t.precio), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isSuccess ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                t.estatus,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isSuccess ? const Color(0xFF15803D) : const Color(0xFFB91C1C)),
                              ),
                            ),
                          ),
                        ]);
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiCard(String label, String valor, String subtitulo, MaterialColor color) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(valor, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
            const SizedBox(height: 2),
            Text(subtitulo, style: TextStyle(fontSize: 11, color: color[700])),
          ],
        ),
      ),
    );
  }

  void _confirmarCambioEstado(AdminUsuarioModel user) {
    final nuevoActivo = !user.activo;
    final accion = nuevoActivo ? 'Dar de Alta' : 'Dar de Baja';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$accion a ${user.correo}'),
        content: Text(
          nuevoActivo
              ? 'Â¿Deseas reactivar a este usuario? PodrÃ¡ volver a iniciar sesiÃ³n y realizar operaciones normalmente.'
              : 'Â¿Deseas dar de baja a este usuario? Se suspenderÃ¡ su acceso, cuentas y no podrÃ¡ realizar pagos ni iniciar sesiÃ³n.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              try {
                final updated = await HasaniApiService.cambiarEstadoUsuario(
                  _session!.token,
                  user.id,
                  nuevoActivo,
                );
                setState(() {
                  _adminExito = 'Usuario ${user.correo} ${nuevoActivo ? "dado de ALTA exitosamente" : "dado de BAJA exitosamente"}.';
                  final idx = _adminUsuarios.indexWhere((x) => x.id == user.id);
                  if (idx != -1) {
                    _adminUsuarios[idx] = updated;
                  }
                });
                _cargarAdminData();
              } catch (e) {
                setState(() {
                  _adminError = 'Error al cambiar estado: $e';
                });
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: nuevoActivo ? const Color(0xFF10B981) : const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            child: Text(accion),
          ),
        ],
      ),
    );
  }

  void _abrirModalRecarga(AdminUsuarioModel user) {
    final recargaCtrl = TextEditingController(text: '1000.00');
    bool isSaving = false;
    String? err;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModal) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Recargar Saldo a ${user.correo}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text('Cuenta: ${user.numCuenta} | Saldo actual: ${_currencyFormat.format(user.saldo)}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    const SizedBox(height: 16),
                    TextField(
                      controller: recargaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Monto a abonar (\$ MXN)'),
                    ),
                    if (err != null) ...[
                      const SizedBox(height: 8),
                      Text(err!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(onPressed: isSaving ? null : () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final val = double.tryParse(recargaCtrl.text.trim());
                                  if (val == null || val <= 0) {
                                    setModal(() => err = 'Ingresa un monto vÃ¡lido mayor a 0');
                                    return;
                                  }
                                  setModal(() => isSaving = true);
                                  try {
                                    final updated = await HasaniApiService.recargarSaldo(_session!.token, user.id, val);
                                    Navigator.of(ctx).pop();
                                    setState(() {
                                      _adminExito = 'Se han abonado ${_currencyFormat.format(val)} a ${user.correo}. Nuevo saldo: ${_currencyFormat.format(updated.saldo)}';
                                    });
                                    _cargarAdminData();
                                  } catch (e) {
                                    setModal(() {
                                      isSaving = false;
                                      err = e.toString().replaceAll('Exception:', '').trim();
                                    });
                                  }
                                },
                          child: Text(isSaving ? 'Aplicandoâ€¦' : 'Confirmar Recarga'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ===================== MODAL ALTA DE CLIENTE (ADMIN) =====================

  void _abrirModalAdminCrearCliente() {
    final nombreCtrl = TextEditingController();
    final segNombreCtrl = TextEditingController();
    final apePatCtrl = TextEditingController();
    final apeMatCtrl = TextEditingController();
    final fechaNacCtrl = TextEditingController(text: '1996-06-15');
    String sexo = 'FEMENINO';
    String estadoCivil = 'SOLTERO';
    final curpCtrl = TextEditingController();
    final rfcCtrl = TextEditingController();
    final correoCtrl = TextEditingController();
    final telCtrl = TextEditingController();
    final calleCtrl = TextEditingController(text: 'Av. Paseo de la Reforma');
    final numExtCtrl = TextEditingController(text: '450');
    final colCtrl = TextEditingController(text: 'JuÃ¡rez');
    final munCtrl = TextEditingController(text: 'CuauhtÃ©moc');
    final edoCtrl = TextEditingController(text: 'Ciudad de MÃ©xico');
    final cpCtrl = TextEditingController(text: '06600');
    final ocupCtrl = TextEditingController(text: 'Ejecutiva Comercial');
    final empCtrl = TextEditingController(text: 'Corporativo Financiero Hasani');
    final ingresoCtrl = TextEditingController(text: '42000.00');
    final saldoInicialCtrl = TextEditingController(text: '2500.00');
    final passwordCtrl = TextEditingController(text: '@Valeria-3211@*');

    bool isSubmitting = false;
    bool showPass = false;
    String? localError;

    void llenarDatosAleatorios(void Function(void Function()) setModal) {
      final rnd = (DateTime.now().millisecondsSinceEpoch % 899) + 100;
      setModal(() {
        nombreCtrl.text = 'Sofia';
        segNombreCtrl.text = 'Elena';
        apePatCtrl.text = 'Morales';
        apeMatCtrl.text = 'Castro';
        fechaNacCtrl.text = '1997-04-12';
        sexo = 'FEMENINO';
        estadoCivil = 'SOLTERO';
        curpCtrl.text = 'MOCS970412MDFRRN${(10 + (rnd % 89)).toString()}';
        rfcCtrl.text = 'MOCS9704128K${rnd % 9}';
        correoCtrl.text = 'sofia.morales$rnd@gmail.com';
        telCtrl.text = '55${(10000000 + rnd).toString().padLeft(8, '0')}';
        calleCtrl.text = 'Insurgentes Sur';
        numExtCtrl.text = '1205';
        colCtrl.text = 'Del Valle';
        munCtrl.text = 'Benito JuÃ¡rez';
        edoCtrl.text = 'Ciudad de MÃ©xico';
        cpCtrl.text = '03100';
        ocupCtrl.text = 'Consultora Financiera';
        empCtrl.text = 'Grupo Asesores S.C.';
        ingresoCtrl.text = '48000.00';
        saldoInicialCtrl.text = '3000.00';
        passwordCtrl.text = '@Valeria-3211@*';
        localError = null;
      });
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModal) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.person_add_alt_1, color: Color(0xFF2563EB), size: 22),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Alta de Cliente Institucional',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                                ),
                                Text(
                                  'Crea expediente, cuenta bancaria, tarjeta y usuario con saldo inicial',
                                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                          onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildSectionHeader('1. Datos Personales del Cliente'),
                            _buildGridRow(
                              _buildField(label: 'Nombre *', controller: nombreCtrl, hintText: 'Ej. Sofia', soloLetras: true, maxLength: 50),
                              _buildField(label: 'Segundo Nombre (opcional)', controller: segNombreCtrl, hintText: 'Ej. Elena', soloLetras: true, maxLength: 50),
                            ),
                            const SizedBox(height: 10),
                            _buildGridRow(
                              _buildField(label: 'Apellido Paterno *', controller: apePatCtrl, hintText: 'Ej. Morales', soloLetras: true, maxLength: 50),
                              _buildField(label: 'Apellido Materno *', controller: apeMatCtrl, hintText: 'Ej. Castro', soloLetras: true, maxLength: 50),
                            ),
                            const SizedBox(height: 10),
                            _buildGridRow(
                              _buildField(
                                label: 'Fecha de Nacimiento *',
                                controller: fechaNacCtrl,
                                hintText: 'YYYY-MM-DD',
                                readOnly: true,
                                suffixIcon: const Icon(Icons.calendar_today, size: 16, color: Color(0xFF64748B)),
                                onTap: () async {
                                  final now = DateTime.now();
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: DateTime(now.year - 25, 1, 1),
                                    firstDate: DateTime(now.year - 100, 1, 1),
                                    lastDate: DateTime(now.year - 18, now.month, now.day),
                                  );
                                  if (picked != null) {
                                    setModal(() {
                                      fechaNacCtrl.text = DateFormat('yyyy-MM-dd').format(picked);
                                    });
                                  }
                                },
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Sexo *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155))),
                                  const SizedBox(height: 5),
                                  DropdownButtonFormField<String>(
                                    value: sexo,
                                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                                    items: const [
                                      DropdownMenuItem(value: 'FEMENINO', child: Text('Femenino')),
                                      DropdownMenuItem(value: 'MASCULINO', child: Text('Masculino')),
                                      DropdownMenuItem(value: 'OTRO', child: Text('Otro')),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) setModal(() => sexo = val);
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            _buildGridRow(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Estado Civil *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155))),
                                  const SizedBox(height: 5),
                                  DropdownButtonFormField<String>(
                                    value: estadoCivil,
                                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                                    items: const [
                                      DropdownMenuItem(value: 'SOLTERO', child: Text('Soltero(a)')),
                                      DropdownMenuItem(value: 'CASADO', child: Text('Casado(a)')),
                                      DropdownMenuItem(value: 'DIVORCIADO', child: Text('Divorciado(a)')),
                                      DropdownMenuItem(value: 'VIUDO', child: Text('Viudo(a)')),
                                      DropdownMenuItem(value: 'UNION_LIBRE', child: Text('UniÃ³n libre')),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) setModal(() => estadoCivil = val);
                                    },
                                  ),
                                ],
                              ),
                              _buildField(label: 'CURP (18 caracteres) *', controller: curpCtrl, hintText: 'Oficial mexicana', soloMayusculas: true, maxLength: 18),
                            ),
                            const SizedBox(height: 10),
                            _buildField(label: 'RFC con Homoclave (12 o 13 caracteres) *', controller: rfcCtrl, hintText: 'Ej. MOCS9704128K4', soloMayusculas: true, maxLength: 13),

                            _buildSectionHeader('2. InformaciÃ³n de Contacto'),
                            _buildGridRow(
                              _buildField(label: 'Correo ElectrÃ³nico *', controller: correoCtrl, hintText: 'titular@empresa.com', keyboardType: TextInputType.emailAddress, maxLength: 100),
                              _buildField(label: 'TelÃ©fono MÃ³vil (10 dÃ­gitos) *', controller: telCtrl, hintText: '5512345678', keyboardType: TextInputType.phone, esTelefono: true, maxLength: 10),
                            ),

                            _buildSectionHeader('3. Domicilio Particular / Fiscal'),
                            _buildGridRow(
                              _buildField(label: 'Calle *', controller: calleCtrl, hintText: 'Calle o Avenida', maxLength: 100),
                              _buildField(label: 'NÃºmero Exterior *', controller: numExtCtrl, hintText: 'Ej. 123', maxLength: 20),
                            ),
                            const SizedBox(height: 10),
                            _buildGridRow(
                              _buildField(label: 'Colonia *', controller: colCtrl, hintText: 'Colonia', maxLength: 100),
                              _buildField(label: 'Municipio o AlcaldÃ­a *', controller: munCtrl, hintText: 'Municipio / AlcaldÃ­a', maxLength: 100),
                            ),
                            const SizedBox(height: 10),
                            _buildGridRow(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Estado *', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155))),
                                  const SizedBox(height: 5),
                                  DropdownButtonFormField<String>(
                                    value: _estadosMexico.contains(edoCtrl.text) ? edoCtrl.text : 'Ciudad de MÃ©xico',
                                    isExpanded: true,
                                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                                    items: _estadosMexico
                                        .map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis)))
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) setModal(() => edoCtrl.text = val);
                                    },
                                  ),
                                ],
                              ),
                              _buildField(label: 'CÃ³digo Postal (5 dÃ­gitos) *', controller: cpCtrl, hintText: '06600', keyboardType: TextInputType.number, maxLength: 5),
                            ),

                            _buildSectionHeader('4. InformaciÃ³n Laboral y Apertura de Cuenta'),
                            _buildGridRow(
                              _buildField(label: 'OcupaciÃ³n *', controller: ocupCtrl, hintText: 'Ej. Analista', maxLength: 100),
                              _buildField(label: 'Empresa o RazÃ³n Social *', controller: empCtrl, hintText: 'Ej. Grupo Financiero', maxLength: 100),
                            ),
                            const SizedBox(height: 10),
                            _buildGridRow(
                              _buildField(label: 'Ingreso Mensual (\$ MXN) *', controller: ingresoCtrl, hintText: '35000.00', keyboardType: const TextInputType.numberWithOptions(decimal: true), esMoneda: true, maxLength: 13),
                              _buildField(label: 'Saldo Inicial de Apertura (\$ MXN) *', controller: saldoInicialCtrl, hintText: '1000.00', keyboardType: const TextInputType.numberWithOptions(decimal: true), esMoneda: true, maxLength: 13),
                            ),

                            _buildSectionHeader('5. Credenciales de Acceso a la Plataforma'),
                            _buildField(
                              label: 'ContraseÃ±a Provisional de Acceso *',
                              controller: passwordCtrl,
                              hintText: '8 a 72 caracteres (mayÃºs, min, nÃºm, sÃ­mb)',
                              maxLength: 72,
                              isPassword: true,
                              showPasswordToggle: true,
                              isPasswordVisible: showPass,
                              onTogglePassword: () => setModal(() => showPass = !showPass),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'El cliente podrÃ¡ ingresar con este correo y contraseÃ±a para recibir su OTP y PIN de seguridad.',
                              style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (localError != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          border: Border.all(color: const Color(0xFFFECACA)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, size: 18, color: Color(0xFFDC2626)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(localError!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12, fontWeight: FontWeight.w500))),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: isSubmitting ? null : () => Navigator.of(ctx).pop(),
                          child: const Text('Cancelar', style: TextStyle(color: Color(0xFF64748B))),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: isSubmitting
                              ? null
                              : () async {
                                  final nom = nombreCtrl.text.trim();
                                  final apPat = apePatCtrl.text.trim();
                                  final apMat = apeMatCtrl.text.trim();
                                  final curp = curpCtrl.text.trim().toUpperCase();
                                  final rfc = rfcCtrl.text.trim().toUpperCase();
                                  final cor = correoCtrl.text.trim().toLowerCase();
                                  final tel = telCtrl.text.trim();
                                  final pass = passwordCtrl.text;
                                  final saldoIn = double.tryParse(saldoInicialCtrl.text.trim()) ?? 1000.00;

                                  if (nom.length < 2 || apPat.length < 2 || apMat.length < 2) {
                                    setModal(() => localError = 'El nombre y apellidos son obligatorios');
                                    return;
                                  }
                                  try {
                                    final fn = DateTime.parse(fechaNacCtrl.text.trim());
                                    final hoy = DateTime.now();
                                    var edad = hoy.year - fn.year;
                                    if (hoy.month < fn.month || (hoy.month == fn.month && hoy.day < fn.day)) {
                                      edad--;
                                    }
                                    if (edad < 18) {
                                      setModal(() => localError = 'El cliente debe ser mayor de 18 aÃ±os');
                                      return;
                                    }
                                  } catch (_) {
                                    setModal(() => localError = 'Fecha de nacimiento invÃ¡lida (formato YYYY-MM-DD)');
                                    return;
                                  }
                                  if (!RegExp(r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$').hasMatch(curp)) {
                                    setModal(() => localError = 'La CURP debe contener 18 caracteres en formato oficial mexicano');
                                    return;
                                  }
                                  if (!RegExp(r'^[A-ZÃ‘&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$').hasMatch(rfc)) {
                                    setModal(() => localError = 'El RFC debe contener 12 o 13 caracteres con homoclave');
                                    return;
                                  }
                                  if (!RegExp(r'^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$').hasMatch(cor)) {
                                    setModal(() => localError = 'Ingrese un correo electrÃ³nico vÃ¡lido');
                                    return;
                                  }
                                  if (!RegExp(r'^\d{10}$').hasMatch(tel)) {
                                    setModal(() => localError = 'El telÃ©fono mÃ³vil debe tener exactamente 10 dÃ­gitos');
                                    return;
                                  }
                                  if (!RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&._#-])[A-Za-z\d@$!%*?&._#-]{8,72}$').hasMatch(pass)) {
                                    setModal(() => localError = 'La contraseÃ±a debe tener 8-72 caracteres con mayÃºscula, minÃºscula, nÃºmero y sÃ­mbolo');
                                    return;
                                  }

                                  setModal(() {
                                    isSubmitting = true;
                                    localError = null;
                                  });

                                  try {
                                    final res = await HasaniApiService.registrarCliente({
                                      'nombre': nom,
                                      if (segNombreCtrl.text.trim().isNotEmpty) 'segundoNombre': segNombreCtrl.text.trim(),
                                      'apellidoPaterno': apPat,
                                      'apellidoMaterno': apMat,
                                      'fechaNacimiento': fechaNacCtrl.text.trim(),
                                      'sexo': sexo,
                                      'nacionalidad': 'Mexicana',
                                      'estadoCivil': estadoCivil,
                                      'curp': curp,
                                      'rfc': rfc,
                                      'correo': cor,
                                      'telefonoMovil': tel,
                                      'domicilio': {
                                        'calle': calleCtrl.text.trim(),
                                        'numeroExterior': numExtCtrl.text.trim(),
                                        'colonia': colCtrl.text.trim(),
                                        'municipio': munCtrl.text.trim(),
                                        'estado': edoCtrl.text.trim(),
                                        'codigoPostal': cpCtrl.text.trim(),
                                        'pais': 'MÃ©xico',
                                      },
                                      'ocupacion': ocupCtrl.text.trim(),
                                      'empresa': empCtrl.text.trim(),
                                      'ingresoMensual': double.tryParse(ingresoCtrl.text.trim()) ?? 35000.00,
                                      'password': pass,
                                      'saldoInicial': saldoIn,
                                    });

                                    final ctas = res['cuentas'] as List<dynamic>? ?? [];
                                    final ctaNum = ctas.isNotEmpty ? (ctas[0]['numeroCuenta'] ?? '') : '';

                                    Navigator.of(ctx).pop();
                                    setState(() {
                                      _adminExito = 'Â¡Cliente "$nom $apPat $apMat" registrado exitosamente! Cuenta bancaria $ctaNum asignada con saldo inicial de ${_currencyFormat.format(saldoIn)}.';
                                    });
                                    _cargarAdminData();
                                  } catch (e) {
                                    setModal(() {
                                      isSubmitting = false;
                                      localError = e.toString().replaceFirst('Exception: ', '').trim();
                                    });
                                  }
                                },
                          icon: isSubmitting
                              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.check, size: 18),
                          label: Text(isSubmitting ? 'Registrando en el sistemaâ€¦' : 'Crear y Asignar Cuenta'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ===================== FORMULARIO RECUPERAR CONTRASEÃ‘A =====================

  Widget _buildForgotPasswordForm() {
    final isMobile = MediaQuery.of(context).size.width < 480;
    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x0D0F172A), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Color(0x402563EB), blurRadius: 12, offset: Offset(0, 4)),
                ],
              ),
              child: const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Recuperar ContraseÃ±a',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            _recuperarPaso == 1
                ? 'Ingresa tu correo registrado y te enviaremos tu cÃ³digo/PIN con letras en un correo separado para restablecer tu contraseÃ±a.'
                : 'Te enviamos 2 correos por separado a ${_recuperarCorreoCtrl.text.trim()}: uno con tu cÃ³digo de letras y otro con tu PIN. IngrÃ©salo a continuaciÃ³n.',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 18),

          if (_recuperarError != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                border: Border.all(color: const Color(0xFFFECACA)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _recuperarError!,
                      style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_recuperarExito != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                border: Border.all(color: const Color(0xFFA7F3D0)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF059669), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _recuperarExito!,
                      style: const TextStyle(color: Color(0xFF065F46), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_recuperarPaso == 1) ...[
            TextField(
              controller: _recuperarCorreoCtrl,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A), fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Correo electrÃ³nico registrado',
                hintText: 'ejemplo@correo.com',
                prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20, color: Color(0xFF2563EB)),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.8)),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _recuperarLoading ? null : _solicitarCodigoRecuperacion,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                child: _recuperarLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_rounded, size: 18),
                          SizedBox(width: 8),
                          Text('Enviar cÃ³digo a mi correo', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
          ] else ...[
            // Paso 2: CÃ³digo/PIN con letras + Nueva ContraseÃ±a + Confirmar
            TextField(
              controller: _recuperarCodigoCtrl,
              keyboardType: TextInputType.text,
              textCapitalization: TextCapitalization.characters,
              maxLength: 8,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 6, color: Color(0xFF0F172A)),
              decoration: InputDecoration(
                labelText: 'CÃ³digo / PIN con letras recibido en tu correo',
                hintText: 'Ej. H7K2P9',
                counterText: '',
                prefixIcon: const Icon(Icons.security_rounded, size: 20, color: Color(0xFF2563EB)),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.8)),
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _recuperarNuevaPassCtrl,
              obscureText: !_recuperarShowPass,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A), fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Nueva contraseÃ±a',
                hintText: 'MÃ­nimo 8 caracteres',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: Color(0xFF2563EB)),
                suffixIcon: IconButton(
                  icon: Icon(_recuperarShowPass ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                  onPressed: () => setState(() => _recuperarShowPass = !_recuperarShowPass),
                ),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.8)),
              ),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _recuperarConfirmPassCtrl,
              obscureText: !_recuperarShowConfirm,
              style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A), fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Confirmar nueva contraseÃ±a',
                hintText: 'Repite la contraseÃ±a',
                prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: Color(0xFF2563EB)),
                suffixIcon: IconButton(
                  icon: Icon(_recuperarShowConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                  onPressed: () => setState(() => _recuperarShowConfirm = !_recuperarShowConfirm),
                ),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.8)),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _recuperarLoading ? null : _confirmarNuevaPassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                child: _recuperarLoading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_rounded, size: 20),
                          SizedBox(width: 8),
                          Text('Restablecer y Guardar', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        ],
                      ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          Center(
            child: TextButton.icon(
              onPressed: () {
                setState(() {
                  _isRecoveringPassword = false;
                  _recuperarError = null;
                  _recuperarExito = null;
                });
              },
              icon: const Icon(Icons.arrow_back_rounded, size: 16, color: Color(0xFF64748B)),
              label: const Text(
                'Volver a iniciar sesiÃ³n',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===================== FORMULARIO LOGIN =====================

  Widget _buildLoginBrandPanel() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF312E81)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B82F6), Color(0xFF10B981)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Center(
                  child: Text(
                    'HP',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'HASANI PAY',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1.0),
                  ),
                  Text(
                    'Banca Digital & Servicios',
                    style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tu banca digital y pagos de servicios en un solo lugar.',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.25),
              ),
              const SizedBox(height: 10),
              const Text(
                'Administra tu cuenta, realiza recargas y paga servicios con validaciÃ³n en tiempo real y comprobantes oficiales.',
                style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 18),
              ...[
                'VerificaciÃ³n en dos pasos (2FA) y PIN de seguridad',
                'CatÃ¡logo GestoPago con respuesta inmediata',
                'Comprobantes descargables y envÃ­o por correo',
              ].map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white.withOpacity(0.12)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(color: Color(0xFF34D399), shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(item, style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.white.withOpacity(0.14))),
            ),
            child: const Text(
              'SesiÃ³n protegida Â· Cifrado de extremo a extremo',
              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginForm() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 780;
        final formPanel = Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'ACCESO INSTITUCIONAL',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF3A2FD0), letterSpacing: 0.7),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Iniciar sesiÃ³n',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ingresa tus credenciales para acceder a tu cuenta Hasani Pay.',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 18),



          // Campo Correo ElectrÃ³nico
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A), fontSize: 14),
            onChanged: (val) {
              final t = val.trim();
              setState(() {
                _authError = null;
                _loginEmailError = (t.isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t))
                    ? 'Correo con formato invÃ¡lido'
                    : null;
              });
            },
            decoration: InputDecoration(
              labelText: 'Correo electrÃ³nico',
              hintText: 'ejemplo@correo.com',
              errorText: _loginEmailError,
              prefixIcon: const Icon(Icons.alternate_email_rounded, size: 20, color: Color(0xFF2563EB)),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.8)),
            ),
          ),
          const SizedBox(height: 16),

          // Campo ContraseÃ±a
          TextField(
            controller: _passwordController,
            obscureText: !_mostrarPasswordLogin,
            style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F172A), fontSize: 14),
            onChanged: (val) {
              setState(() {
                _authError = null;
                _loginPasswordError = (val.isNotEmpty && val.length < 8)
                    ? 'MÃ­nimo 8 caracteres (${val.length}/8)'
                    : null;
              });
            },
            decoration: InputDecoration(
              labelText: 'ContraseÃ±a de acceso',
              hintText: 'â€¢â€¢â€¢â€¢â€¢â€¢â€¢â€¢',
              errorText: _loginPasswordError,
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: Color(0xFF2563EB)),
              suffixIcon: IconButton(
                icon: Icon(
                  _mostrarPasswordLogin ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 20,
                  color: const Color(0xFF64748B),
                ),
                onPressed: () => setState(() => _mostrarPasswordLogin = !_mostrarPasswordLogin),
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.8)),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {
                setState(() {
                  _recuperarCorreoCtrl.text = _emailController.text.trim();
                  _isRecoveringPassword = true;
                  _recuperarPaso = 1;
                  _recuperarError = null;
                  _recuperarExito = null;
                });
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Â¿Olvidaste tu contraseÃ±a?',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2563EB),
                ),
              ),
            ),
          ),

          if (_authError != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                border: Border.all(color: const Color(0xFFFECACA)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _authError!,
                      style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_showConflictDialog) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                border: Border.all(color: const Color(0xFFFDE68A)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 18),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'SesiÃ³n activa detectada en otra plataforma.',
                          style: TextStyle(color: Color(0xFF92400E), fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: () => _handleLogin(force: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Cerrar sesiÃ³n previa y entrar'),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 22),

          // BotÃ³n Iniciar SesiÃ³n con Gradiente
          Container(
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Color(0x402563EB), blurRadius: 10, offset: Offset(0, 4)),
              ],
            ),
            child: ElevatedButton(
              onPressed: _authLoading ? null : () => _handleLogin(force: false),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _authLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Iniciar SesiÃ³n',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.3),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 18),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Â¿No tienes cuenta? ',
                style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              InkWell(
                onTap: _abrirFormularioRegistro,
                child: const Text(
                  'Registrarse aquÃ­',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF2563EB),
                    fontWeight: FontWeight.bold,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_rounded, size: 13, color: Color(0xFF94A3B8)),
              SizedBox(width: 4),
              Text(
                'ConexiÃ³n segura SSL Â· Cifrado bancario',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500),
              ),
            ],
          ),
            ],
          ),
        );

        return Center(
          child: Container(
            width: isWide ? 920 : 440,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(color: Color(0x140F172A), blurRadius: 32, offset: Offset(0, 12)),
              ],
            ),
            child: isWide
                ? IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 11, child: _buildLoginBrandPanel()),
                        Expanded(flex: 10, child: formPanel),
                      ],
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildLoginBrandPanel(),
                      formPanel,
                    ],
                  ),
          ),
        );
      },
    );
  }

  // ===================== FORMULARIO CREAR CUENTA =====================

  bool _validarPaso1() {
    final rawNom = _regNombreCtrl.text;
    final nombre = _regNombreCtrl.text.trim();
    final rawApePat = _regApellidoPaternoCtrl.text;
    final apePaterno = _regApellidoPaternoCtrl.text.trim();
    final rawApeMat = _regApellidoMaternoCtrl.text;
    final apeMaterno = _regApellidoMaternoCtrl.text.trim();
    final fechaNac = _regFechaNacimientoCtrl.text.trim();
    final sexo = _regSexo;
    final estadoCivil = _regEstadoCivil;
    final curp = _regCurpCtrl.text.trim().toUpperCase();
    final rfc = _regRfcCtrl.text.trim().toUpperCase();

    final letrasRegex = RegExp(r'^[A-Za-zÃÃ‰ÃÃ“ÃšÃ¡Ã©Ã­Ã³ÃºÃ‘Ã±\s]+$');
    if (rawNom.isNotEmpty && nombre.isEmpty) {
      setState(() => _registerError = 'El nombre no puede contener Ãºnicamente espacios en blanco');
      return false;
    }
    if (nombre.length < 2 || !letrasRegex.hasMatch(nombre)) {
      setState(() => _registerError = 'El nombre no puede estar vacÃ­o ni contener solo espacios (mÃ­nimo 2 letras)');
      return false;
    }
    final segNombre = _regSegundoNombreCtrl.text.trim();
    if (segNombre.isNotEmpty && (segNombre.length > 50 || !letrasRegex.hasMatch(segNombre))) {
      setState(() => _registerError = 'El segundo nombre solo puede contener letras (mÃ¡x. 50)');
      return false;
    }
    if (rawApePat.isNotEmpty && apePaterno.isEmpty) {
      setState(() => _registerError = 'El apellido paterno no puede contener Ãºnicamente espacios en blanco');
      return false;
    }
    if (apePaterno.length < 2 || !letrasRegex.hasMatch(apePaterno)) {
      setState(() => _registerError = 'El apellido paterno no puede estar vacÃ­o ni contener solo espacios (mÃ­nimo 2 letras)');
      return false;
    }
    if (rawApeMat.isNotEmpty && apeMaterno.isEmpty) {
      setState(() => _registerError = 'El apellido materno no puede contener Ãºnicamente espacios en blanco');
      return false;
    }
    if (apeMaterno.length < 2 || !letrasRegex.hasMatch(apeMaterno)) {
      setState(() => _registerError = 'El apellido materno no puede estar vacÃ­o ni contener solo espacios (mÃ­nimo 2 letras)');
      return false;
    }
    if (fechaNac.isEmpty) {
      setState(() => _registerError = 'La fecha de nacimiento es obligatoria');
      return false;
    }
    try {
      final d = DateTime.parse(fechaNac);
      final hoy = DateTime.now();
      var edad = hoy.year - d.year;
      if (hoy.month < d.month || (hoy.month == d.month && hoy.day < d.day)) {
        edad--;
      }
      if (edad < 18) {
        setState(() => _registerError = 'Debes ser mayor de 18 aÃ±os para abrir una cuenta bancaria');
        return false;
      }
    } catch (_) {
      setState(() => _registerError = 'Fecha de nacimiento invÃ¡lida (formato YYYY-MM-DD)');
      return false;
    }
    if (sexo == null || sexo.trim().isEmpty) {
      setState(() => _registerError = 'Selecciona tu sexo');
      return false;
    }
    if (estadoCivil == null || estadoCivil.trim().isEmpty) {
      setState(() => _registerError = 'Selecciona tu estado civil');
      return false;
    }
    final curpRegex = RegExp(r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$');
    if (curp.isEmpty || !curpRegex.hasMatch(curp)) {
      setState(() => _registerError = 'La CURP no puede contener solo espacios y debe tener 18 caracteres en formato oficial');
      return false;
    }
    final rfcRegex = RegExp(r'^[A-ZÃ‘&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$');
    if (rfc.isEmpty || !rfcRegex.hasMatch(rfc)) {
      setState(() => _registerError = 'El RFC no puede contener solo espacios y debe tener 12 o 13 caracteres con homoclave');
      return false;
    }
    setState(() => _registerError = null);
    return true;
  }

  bool _validarPaso2() {
    final rawCp = _regCodigoPostalCtrl.text;
    final cp = _regCodigoPostalCtrl.text.trim();
    final rawEdo = _regEstadoCtrl.text;
    final estado = _regEstadoCtrl.text.trim();
    final rawMun = _regMunicipioCtrl.text;
    final municipio = _regMunicipioCtrl.text.trim();
    final rawCol = _regColoniaCtrl.text;
    final colonia = (_regColonia ?? _regColoniaCtrl.text).trim();
    final rawCalle = _regCalleCtrl.text;
    final calle = _regCalleCtrl.text.trim();
    final rawNumExt = _regNumeroExtCtrl.text;
    final numExt = _regNumeroExtCtrl.text.trim();

    if ((rawCp.isNotEmpty && cp.isEmpty) || cp.isEmpty) {
      setState(() => _registerError = 'El cÃ³digo postal no puede estar vacÃ­o ni contener solo espacios');
      return false;
    }
    if (!RegExp(r'^\d{5}$').hasMatch(cp)) {
      setState(() => _registerError = 'El cÃ³digo postal debe contener exactamente 5 dÃ­gitos numÃ©ricos');
      return false;
    }
    if ((rawEdo.isNotEmpty && estado.isEmpty) || estado.isEmpty) {
      setState(() => _registerError = 'El estado no puede estar vacÃ­o ni contener solo espacios');
      return false;
    }
    if ((rawMun.isNotEmpty && municipio.isEmpty) || municipio.isEmpty) {
      setState(() => _registerError = 'El municipio o alcaldÃ­a no puede estar vacÃ­o ni contener solo espacios');
      return false;
    }
    if ((rawCol.isNotEmpty && colonia.isEmpty) || colonia.isEmpty) {
      setState(() => _registerError = 'La colonia no puede estar vacÃ­a ni contener solo espacios');
      return false;
    }
    if ((rawCalle.isNotEmpty && calle.isEmpty) || calle.isEmpty) {
      setState(() => _registerError = 'La calle no puede estar vacÃ­a ni contener solo espacios');
      return false;
    }
    if ((rawNumExt.isNotEmpty && numExt.isEmpty) || numExt.isEmpty) {
      setState(() => _registerError = 'El nÃºmero exterior no puede estar vacÃ­o ni contener solo espacios');
      return false;
    }
    setState(() => _registerError = null);
    return true;
  }

  bool _validarPaso3() {
    final rawCor = _regCorreoCtrl.text;
    final correo = _regCorreoCtrl.text.trim().toLowerCase();
    final telMovil = _regTelefonoCtrl.text.trim();
    final rawOcup = _regOcupacionCtrl.text;
    final ocupacion = (_regOcupacion ?? _regOcupacionCtrl.text).trim();
    final rawEmp = _regEmpresaCtrl.text;
    final empresa = _regEmpresaCtrl.text.trim();
    final ingresoStr = _regIngresoMensualCtrl.text.trim();
    final password = _regPasswordCtrl.text;
    final confirm = _regConfirmPasswordCtrl.text;

    final emailRegex = RegExp(r'^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
    if ((rawCor.isNotEmpty && correo.isEmpty) || correo.isEmpty || !emailRegex.hasMatch(correo)) {
      setState(() => _registerError = 'El correo no puede estar vacÃ­o ni contener solo espacios (formato vÃ¡lido usuario@dominio.com)');
      return false;
    }
    if (_regCorreoDuplicado) {
      setState(() => _registerError = 'Este correo electrÃ³nico ya estÃ¡ registrado. Ingresa otro correo.');
      return false;
    }
    final telDigits = telMovil.replaceAll(RegExp(r'\D'), '');
    if (telDigits.isNotEmpty && !RegExp(r'^[1-9]\d{9}$').hasMatch(telDigits)) {
      setState(() => _registerError = 'El telÃ©fono mÃ³vil debe contener exactamente 10 dÃ­gitos numÃ©ricos');
      return false;
    }
    if ((rawOcup.isNotEmpty && ocupacion.isEmpty) || ocupacion.isEmpty) {
      setState(() => _registerError = 'La ocupaciÃ³n no puede estar vacÃ­a ni contener solo espacios');
      return false;
    }
    if ((rawEmp.isNotEmpty && empresa.isEmpty) || empresa.isEmpty) {
      setState(() => _registerError = 'La empresa no puede estar vacÃ­a ni contener solo espacios');
      return false;
    }
    final ingreso = double.tryParse(ingresoStr);
    if (ingreso == null || ingreso <= 0) {
      setState(() => _registerError = 'El ingreso mensual debe ser un monto mayor a cero');
      return false;
    }
    if (password.isNotEmpty && password.trim().isEmpty) {
      setState(() => _registerError = 'La contraseÃ±a no puede contener Ãºnicamente espacios en blanco');
      return false;
    }
    final passRegex = RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*(),.?":{}|<>\-_+=/~`]).{8,}$');
    if (!passRegex.hasMatch(password)) {
      setState(() => _registerError = 'La contraseÃ±a no puede ser solo espacios y debe tener mÃ­nimo 8 caracteres (mayÃºscula, minÃºscula, nÃºmero y sÃ­mbolo)');
      return false;
    }
    if (password != confirm) {
      setState(() => _registerError = 'Las contraseÃ±as ingresadas no coinciden');
      return false;
    }
    setState(() => _registerError = null);
    return true;
  }

  Widget _buildStepIndicator() {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          _buildStepItem(1, 'Datos Personales'),
          Expanded(
            child: Container(
              height: 2,
              color: _registroPaso > 1 ? const Color(0xFF10B981) : const Color(0xFFCBD5E1),
              margin: const EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
          _buildStepItem(2, 'Domicilio'),
          Expanded(
            child: Container(
              height: 2,
              color: _registroPaso > 2 ? const Color(0xFF10B981) : const Color(0xFFCBD5E1),
              margin: const EdgeInsets.symmetric(horizontal: 8),
            ),
          ),
          _buildStepItem(3, 'Cuenta y Seguridad'),
        ],
      ),
    );
  }

  Widget _buildStepItem(int step, String title) {
    final isCurrent = _registroPaso == step;
    final isDone = _registroPaso > step;
    return InkWell(
      onTap: () {
        FocusScope.of(context).unfocus();
        if (step == _registroPaso) return;
        if (step < _registroPaso) {
          setState(() {
            _registroPaso = step;
            _registerError = null;
          });
        } else if (step == 2 && _validarPaso1()) {
          setState(() {
            _registroPaso = 2;
            _registerError = null;
          });
        } else if (step == 3 && _validarPaso1() && _validarPaso2()) {
          setState(() {
            _registroPaso = 3;
            _registerError = null;
          });
        }
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCurrent
                  ? const Color(0xFF2563EB)
                  : (isDone ? const Color(0xFF10B981) : const Color(0xFFE2E8F0)),
              boxShadow: isCurrent
                  ? [BoxShadow(color: const Color(0xFF2563EB).withOpacity(0.3), blurRadius: 6, spreadRadius: 1)]
                  : null,
            ),
            child: Center(
              child: isDone
                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                  : Text(
                      '$step',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isCurrent ? Colors.white : const Color(0xFF64748B),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
              color: isCurrent ? const Color(0xFF2563EB) : (isDone ? const Color(0xFF0F172A) : const Color(0xFF64748B)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      constraints: const BoxConstraints(maxWidth: 680),
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(color: Color(0x0D0F172A), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'APERTURA DIGITAL Â· HASANI PAY',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF3A2FD0), letterSpacing: 0.6),
                      ),
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: _llenarDatosDemo,
                      onDoubleTap: _llenarDatosDemo,
                      child: const Text(
                        'Crear cuenta',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cuestionario de apertura en 3 secciones de pasos',
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Stepper de 3 Secciones
          _buildStepIndicator(),

          // ================= PASO 1: DATOS PERSONALES =================
          if (_registroPaso == 1) ...[
            _buildSectionHeader('SecciÃ³n 1: Datos personales e identificaciÃ³n'),
            _buildGridRow(
              _buildField(
                label: 'Nombre *',
                controller: _regNombreCtrl,
                hintText: 'Ej. MarÃ­a',
                soloLetras: true,
                maxLength: 50,
              ),
              _buildField(
                label: 'Segundo nombre (opcional)',
                controller: _regSegundoNombreCtrl,
                hintText: 'Ej. Fernanda',
                soloLetras: true,
                maxLength: 50,
              ),
            ),
            const SizedBox(height: 12),
            _buildGridRow(
              _buildField(
                label: 'Apellido paterno *',
                controller: _regApellidoPaternoCtrl,
                hintText: 'Ej. HernÃ¡ndez',
                soloLetras: true,
                maxLength: 50,
              ),
              _buildField(
                label: 'Apellido materno *',
                controller: _regApellidoMaternoCtrl,
                hintText: 'Ej. Torres',
                soloLetras: true,
                maxLength: 50,
              ),
            ),
            const SizedBox(height: 12),
            _buildGridRow(
              _buildField(
                label: 'Fecha de nacimiento *',
                controller: _regFechaNacimientoCtrl,
                hintText: 'YYYY-MM-DD',
                readOnly: true,
                onTap: _selectFechaNacimiento,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.calendar_today, size: 18, color: Color(0xFF64748B)),
                  onPressed: _selectFechaNacimiento,
                ),
              ),
              _buildSexoDropdown(),
            ),
            const SizedBox(height: 12),
            _buildGridRow(
              _buildEstadoCivilDropdown(),
              _buildField(
                label: 'CURP * (MayÃºsculas)',
                controller: _regCurpCtrl,
                hintText: '18 caracteres oficiales',
                soloMayusculas: true,
                maxLength: 18,
                onChangedExtra: (curp) => _onCurpChanged(curp),
              ),
            ),
            const SizedBox(height: 12),
            _buildField(
              label: 'RFC * (MayÃºsculas - Calculado automÃ¡ticamente desde CURP)',
              controller: _regRfcCtrl,
              hintText: '12 o 13 caracteres con homoclave',
              soloMayusculas: true,
              maxLength: 13,
            ),
          ],

          // ================= PASO 2: DOMICILIO =================
          if (_registroPaso == 2) ...[
            _buildSectionHeader('SecciÃ³n 2: Domicilio y ubicaciÃ³n'),
            _buildGridRow(
              _buildField(
                label: 'CÃ³digo postal (5 dÃ­gitos) *',
                controller: _regCodigoPostalCtrl,
                hintText: 'Ej. 06600 o 37600 (autocompleta zona)',
                keyboardType: TextInputType.number,
                maxLength: 5,
                onChangedExtra: (cp) => _onCodigoPostalChanged(cp),
              ),
              _buildEstadoDropdown(),
            ),
            const SizedBox(height: 12),
            _buildGridRow(
              _buildField(
                label: 'Municipio o alcaldÃ­a *',
                controller: _regMunicipioCtrl,
                hintText: 'CuauhtÃ©moc',
                maxLength: 100,
                onChangedExtra: (mun) => _onMunicipioChanged(mun),
              ),
              _buildColoniaDropdown(),
            ),
            const SizedBox(height: 12),
            _buildGridRow(
              _buildCalleFieldWithSuggestions(),
              _buildField(label: 'NÃºmero exterior *', controller: _regNumeroExtCtrl, hintText: '123', maxLength: 20),
            ),
          ],

          // ================= PASO 3: CONTACTO, EMPLEO Y SEGURIDAD =================
          if (_registroPaso == 3) ...[
            _buildSectionHeader('SecciÃ³n 3: Contacto, empleo y seguridad'),
            _buildGridRow(
              _buildField(
                label: 'Correo electrÃ³nico *',
                controller: _regCorreoCtrl,
                hintText: 'ejemplo@correo.com',
                keyboardType: TextInputType.emailAddress,
                maxLength: 100,
              ),
              _buildField(
                label: 'TelÃ©fono mÃ³vil (opcional - 10 dÃ­gitos)',
                controller: _regTelefonoCtrl,
                hintText: '5512345678 (opcional)',
                keyboardType: TextInputType.phone,
                esTelefono: true,
                maxLength: 10,
              ),
            ),
            const SizedBox(height: 12),
            _buildGridRow(
              _buildOcupacionDropdown(),
              _buildField(label: 'Empresa *', controller: _regEmpresaCtrl, hintText: 'Tech Corp S.A.', maxLength: 100),
            ),
            _buildTabuladorIngresoMensual(),
            _buildField(
              label: 'Ingreso mensual confirmado (MXN) *',
              controller: _regIngresoMensualCtrl,
              hintText: '45000.00',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              esMoneda: true,
              maxLength: 13,
              onChangedExtra: (val) => setState(() {}),
            ),
            const SizedBox(height: 12),
            _buildSectionHeader('Seguridad y ContraseÃ±a'),
            _buildGridRow(
              _buildField(
                label: 'ContraseÃ±a *',
                controller: _regPasswordCtrl,
                hintText: 'MÃ­nimo 8 caracteres (mayÃºs, min, nÃºm, sÃ­mb)',
                isPassword: true,
                showPasswordToggle: true,
                isPasswordVisible: _regShowPassword,
                onTogglePassword: () => setState(() => _regShowPassword = !_regShowPassword),
                maxLength: 128,
              ),
              _buildField(
                label: 'Confirmar contraseÃ±a *',
                controller: _regConfirmPasswordCtrl,
                hintText: 'Repite tu contraseÃ±a',
                isPassword: true,
                showPasswordToggle: true,
                isPasswordVisible: _regShowConfirm,
                onTogglePassword: () => setState(() => _regShowConfirm = !_regShowConfirm),
                maxLength: 128,
              ),
            ),
          ],

          // Banner de Error
          if (_registerError != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                border: Border.all(color: const Color(0xFFFECACA)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 20, color: Color(0xFFDC2626)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _registerError!,
                      style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          // Botones de NavegaciÃ³n entre Pasos
          if (_registroPaso == 1) ...[
            LayoutBuilder(
              builder: (context, btnConstraints) {
                final loginLink = InkWell(
                  onTap: () {
                    setState(() {
                      _isRegistering = false;
                      _registerError = null;
                    });
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'Â¿Ya tienes cuenta? Inicia sesiÃ³n',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF2563EB),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                );
                final nextBtn = ElevatedButton(
                  onPressed: _registerLoading
                      ? null
                      : () async {
                          if (!_validarPaso1()) return;
                          setState(() => _registerLoading = true);
                          final disp = await HasaniApiService.verificarDisponibilidad(
                            curp: _regCurpCtrl.text.trim().toUpperCase(),
                            rfc: _regRfcCtrl.text.trim().toUpperCase(),
                          );
                          if (!mounted) return;
                          setState(() => _registerLoading = false);
                          if (disp['curpDisponible'] == false) {
                            setState(() => _registerError = 'La CURP ingresada ya se encuentra registrada');
                            return;
                          }
                          if (disp['rfcDisponible'] == false) {
                            setState(() => _registerError = 'El RFC ingresado ya se encuentra registrado');
                            return;
                          }
                          setState(() => _registroPaso = 2);
                        },
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Siguiente: Domicilio', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                );
                if (btnConstraints.maxWidth < 460) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      nextBtn,
                      const SizedBox(height: 10),
                      Center(child: loginLink),
                    ],
                  );
                }
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: loginLink),
                    const SizedBox(width: 12),
                    nextBtn,
                  ],
                );
              },
            ),
          ] else if (_registroPaso == 2) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _registroPaso = 1;
                        _registerError = null;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Anterior', style: TextStyle(fontSize: 14, color: Color(0xFF334155), fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () {
                      if (_validarPaso2()) {
                        setState(() => _registroPaso = 3);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Siguiente: Seguridad', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ] else if (_registroPaso == 3) ...[
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _registroPaso = 2;
                        _registerError = null;
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Anterior', style: TextStyle(fontSize: 14, color: Color(0xFF334155), fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _registerLoading ? null : _handleRegistrar,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _registerLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Crear cuenta', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ===================== HELPERS FORMULARIO REGISTRO =====================

  Widget _buildColoniaDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Colonia (CatÃ¡logo de la zona)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        _loadingColonias
            ? Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: const [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Cargando colonias...', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                  ],
                ),
              )
            : DropdownButtonFormField<String>(
                value: (_regColonia != null && _listaColonias.contains(_regColonia)) ? _regColonia : null,
                isExpanded: true,
                decoration: InputDecoration(
                  hintText: _listaColonias.isEmpty ? 'Cargando opciones...' : 'Selecciona una colonia...',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  errorText: _fieldErrors['Colonia'],
                ),
                items: _listaColonias
                    .map((col) => DropdownMenuItem(
                          value: col,
                          child: Text(col, style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)), overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    _regColonia = val;
                    _regColoniaCtrl.text = val ?? '';
                    _fieldErrors.remove('Colonia');
                    if (val != null && _callesPorColonia.containsKey(val)) {
                      _sugerenciasCalles = _callesPorColonia[val]!;
                      if (_sugerenciasCalles.isNotEmpty) {
                        _regCalleCtrl.text = _sugerenciasCalles.first;
                      }
                    }
                  });
                },
              ),
      ],
    );
  }

  Widget _buildOcupacionDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'OcupaciÃ³n (CatÃ¡logo)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        _loadingOcupaciones
            ? Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Row(
                  children: const [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 10),
                    Text('Cargando ocupaciones...', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                  ],
                ),
              )
            : DropdownButtonFormField<String>(
                value: (_regOcupacion != null && _listaOcupaciones.contains(_regOcupacion)) ? _regOcupacion : null,
                isExpanded: true,
                decoration: InputDecoration(
                  hintText: _listaOcupaciones.isEmpty ? 'Cargando opciones...' : 'Selecciona una ocupaciÃ³n...',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  errorText: _fieldErrors['OcupaciÃ³n'],
                ),
                items: _listaOcupaciones
                    .map((oc) => DropdownMenuItem(
                          value: oc,
                          child: Text(oc, style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)), overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (val) {
                  setState(() {
                    _regOcupacion = val;
                    _regOcupacionCtrl.text = val ?? '';
                    _fieldErrors.remove('OcupaciÃ³n');
                  });
                },
              ),
      ],
    );
  }

  Widget _buildCalleFieldWithSuggestions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Calle (Calles existentes de la zona) *',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        if (!_escribirOtraCalle && _sugerenciasCalles.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            value: _sugerenciasCalles.contains(_regCalleCtrl.text) ? _regCalleCtrl.text : (_sugerenciasCalles.isNotEmpty ? _sugerenciasCalles.first : null),
            isExpanded: true,
            decoration: InputDecoration(
              hintText: 'Selecciona una calle existente...',
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              errorText: _fieldErrors['Calle'],
            ),
            items: [
              ..._sugerenciasCalles.map((c) => DropdownMenuItem(
                    value: c,
                    child: Text(c, style: const TextStyle(fontSize: 13, color: Color(0xFF0F172A)), overflow: TextOverflow.ellipsis),
                  )),
              const DropdownMenuItem(
                value: '__OTRA__',
                child: Text('Escribir otra calle distinta...', style: TextStyle(fontSize: 13, color: Color(0xFF2563EB), fontWeight: FontWeight.bold)),
              ),
            ],
            onChanged: (val) {
              if (val == '__OTRA__') {
                setState(() {
                  _escribirOtraCalle = true;
                  _regCalleCtrl.clear();
                });
              } else if (val != null) {
                setState(() {
                  _regCalleCtrl.text = val;
                  _fieldErrors.remove('Calle');
                });
              }
            },
          ),
        ] else ...[
          _buildField(
            label: 'Nombre de la calle',
            controller: _regCalleCtrl,
            hintText: 'Ej. Av. Reforma',
            maxLength: 100,
          ),
          if (_sugerenciasCalles.isNotEmpty) ...[
            const SizedBox(height: 4),
            InkWell(
              onTap: () {
                setState(() {
                  _escribirOtraCalle = false;
                  if (_sugerenciasCalles.isNotEmpty) {
                    _regCalleCtrl.text = _sugerenciasCalles.first;
                  }
                });
              },
              child: const Text(
                'Ver lista de calles existentes de la zona',
                style: TextStyle(fontSize: 12, color: Color(0xFF2563EB), fontWeight: FontWeight.w600, decoration: TextDecoration.underline),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildTabuladorIngresoMensual() {
    const rangos = <Map<String, String>>[
      {'valor': '5000.00', 'label': '\ - \,500 MXN'},
      {'valor': '11000.00', 'label': '\,501 - \,000 MXN'},
      {'valor': '22500.00', 'label': '\,001 - \,000 MXN'},
      {'valor': '40000.00', 'label': '\,001 - \,000 MXN'},
      {'valor': '75000.00', 'label': '\,001 - \,000 MXN'},
      {'valor': '150000.00', 'label': 'Más de \,000 MXN'},
    ];
    final currentVal = _regIngresoMensualCtrl.text.trim();
    final selected = rangos.any((r) => r['valor'] == currentVal) ? currentVal : null;

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Rango de Ingreso *',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
          ),
          const SizedBox(height: 5),
          DropdownButtonFormField<String>(
            value: selected,
            isExpanded: true,
            hint: const Text('Selecciona un rango de ingreso...', style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.attach_money_rounded, size: 20, color: Color(0xFF2563EB)),
            ),
            items: rangos
                .map((r) => DropdownMenuItem<String>(
                      value: r['valor'],
                      child: Text(r['label']!, style: const TextStyle(fontSize: 14)),
                    ))
                .toList(),
            onChanged: (val) {
              if (val == null) return;
              setState(() {
                _regIngresoMensualCtrl.text = val;
                _fieldErrors.remove('Ingreso mensual confirmado (MXN) *');
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    String? hintText,
    bool isPassword = false,
    bool showPasswordToggle = false,
    bool isPasswordVisible = false,
    VoidCallback? onTogglePassword,
    TextInputType? keyboardType,
    int? maxLength,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    bool soloLetras = false,
    bool soloMayusculas = false,
    bool esMoneda = false,
    bool esTelefono = false,
    ValueChanged<String>? onChangedExtra,
  }) {
    List<TextInputFormatter> formatters = [];

    // Bloqueo estricto: no permitir iniciar con espacios ni ingresar Ãºnicamente espacios
    formatters.add(TextInputFormatter.withFunction((oldVal, newVal) {
      if (newVal.text.isNotEmpty && newVal.text.trim().isEmpty) {
        return oldVal;
      }
      if (newVal.text.startsWith(' ')) {
        final stripped = newVal.text.replaceFirst(RegExp(r'^\s+'), '');
        return TextEditingValue(
          text: stripped,
          selection: TextSelection.collapsed(offset: stripped.length < newVal.selection.end ? stripped.length : newVal.selection.end),
        );
      }
      return newVal;
    }));

    if (soloLetras) {
      formatters.add(FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZÃ¡Ã©Ã­Ã³ÃºÃÃ‰ÃÃ“ÃšÃ±Ã‘\s]')));
      formatters.add(TextInputFormatter.withFunction((oldVal, newVal) {
        String t = newVal.text.replaceFirst(RegExp(r'^\s+'), '');
        t = t.replaceAll(RegExp(r'\s+'), ' ');
        if (maxLength != null && t.length > maxLength) {
          _fieldErrors[label] = 'Has superado el lÃ­mite de caracteres permitido';
          return oldVal;
        }
        return TextEditingValue(
          text: t,
          selection: TextSelection.collapsed(offset: t.length < newVal.selection.end ? t.length : newVal.selection.end),
        );
      }));
    } else if (soloMayusculas) {
      formatters.add(FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')));
      formatters.add(TextInputFormatter.withFunction((oldVal, newVal) {
        String t = newVal.text.toUpperCase();
        if (maxLength != null && t.length > maxLength) {
          _fieldErrors[label] = 'Has superado el lÃ­mite de caracteres permitido';
          return oldVal;
        }
        return TextEditingValue(
          text: t,
          selection: TextSelection.collapsed(offset: t.length < newVal.selection.end ? t.length : newVal.selection.end),
        );
      }));
    } else if (esMoneda) {
      formatters.add(FilteringTextInputFormatter.allow(RegExp(r'^[0-9.]*$')));
      formatters.add(TextInputFormatter.withFunction((oldVal, newVal) {
        String t = newVal.text.replaceAll('\t', '').replaceAll(' ', '');
        int dotCount = '.'.allMatches(t).length;
        if (dotCount > 1) return oldVal;
        if (maxLength != null && t.length > maxLength) {
          _fieldErrors[label] = 'Has superado el lÃ­mite de caracteres permitido';
          return oldVal;
        }
        return TextEditingValue(
          text: t,
          selection: TextSelection.collapsed(offset: t.length < newVal.selection.end ? t.length : newVal.selection.end),
        );
      }));
    } else if (esTelefono) {
      formatters.add(FilteringTextInputFormatter.digitsOnly);
      formatters.add(LengthLimitingTextInputFormatter(10));
    } else if (maxLength != null) {
      formatters.add(TextInputFormatter.withFunction((oldVal, newVal) {
        if (newVal.text.length > maxLength) {
          _fieldErrors[label] = 'Has superado el lÃ­mite de caracteres permitido';
          return oldVal;
        }
        return newVal;
      }));
    }

    final fieldErr = _fieldErrors[label];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          obscureText: isPassword && !isPasswordVisible,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          maxLength: maxLength,
          readOnly: readOnly,
          onTap: onTap,
          onChanged: (val) {
            setState(() {
              if (val.isNotEmpty && val.trim().isEmpty) {
                _fieldErrors[label] = 'Este campo no puede contener solo espacios en blanco';
              } else if (_fieldErrors[label] == 'Este campo no puede contener solo espacios en blanco') {
                _fieldErrors.remove(label);
              }
              if (maxLength != null && val.length < maxLength && _fieldErrors[label] == 'Has superado el lÃ­mite de caracteres permitido') {
                _fieldErrors.remove(label);
              }
              if (esTelefono) {
                final digits = val.trim();
                if (digits.isNotEmpty && digits.length != 10) {
                  _fieldErrors[label] = 'El telÃ©fono debe tener exactamente 10 dÃ­gitos';
                } else {
                  _fieldErrors.remove(label);
                }
              }
              final lowerLabel = label.toLowerCase();
              if (lowerLabel.contains('curp')) {
                final c = val.trim().toUpperCase();
                if (c.isNotEmpty && (c.length != 18 || !RegExp(r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$').hasMatch(c))) {
                  _fieldErrors[label] = 'CURP debe tener 18 caracteres en formato oficial';
                } else {
                  _fieldErrors.remove(label);
                }
              }
              if (lowerLabel.contains('rfc')) {
                final r = val.trim().toUpperCase();
                if (r.isNotEmpty && (r.length < 12 || r.length > 13 || !RegExp(r'^[A-ZÃ‘&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$').hasMatch(r))) {
                  _fieldErrors[label] = 'RFC debe tener 12 o 13 caracteres oficiales';
                } else {
                  _fieldErrors.remove(label);
                }
              }
              if (lowerLabel.contains('postal') || lowerLabel.contains('cÃ³digo postal')) {
                final cp = val.trim();
                if (cp.isNotEmpty && (cp.length != 5 || !RegExp(r'^\d{5}$').hasMatch(cp))) {
                  _fieldErrors[label] = 'CÃ³digo postal debe tener exactamente 5 dÃ­gitos';
                } else {
                  _fieldErrors.remove(label);
                }
              }
              if (lowerLabel.contains('correo')) {
                final mail = val.trim();
                _regCorreoDuplicado = false;
                _correoDebounce?.cancel();
                if (mail.isNotEmpty && !RegExp(r'^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$').hasMatch(mail)) {
                  _fieldErrors[label] = 'Formato de correo no vÃ¡lido';
                } else {
                  _fieldErrors.remove(label);
                  if (mail.isNotEmpty) {
                    _correoDebounce = Timer(const Duration(milliseconds: 350), () async {
                      final disp = await HasaniApiService.verificarDisponibilidad(correo: mail);
                      if (!mounted || controller.text.trim() != mail) return;
                      if (disp['correoDisponible'] == false) {
                        setState(() {
                          _regCorreoDuplicado = true;
                          _fieldErrors[label] = 'Este correo ya estÃ¡ registrado. Ingresa otro correo.';
                        });
                      } else {
                        setState(() {
                          _regCorreoDuplicado = false;
                          if (_fieldErrors[label] == 'Este correo ya estÃ¡ registrado. Ingresa otro correo.') {
                            _fieldErrors.remove(label);
                          }
                        });
                      }
                    });
                  }
                }
              }
              if (isPassword && !lowerLabel.contains('confirmar') && !lowerLabel.contains('repetir')) {
                if (val.isNotEmpty && !RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[!@#$%^&*(),.?":{}|<>\-_+=/~`]).{8,}$').hasMatch(val)) {
                  _fieldErrors[label] = 'MÃ­nimo 8 caracteres (mayÃºscula, minÃºscula, nÃºmero y sÃ­mbolo)';
                } else {
                  _fieldErrors.remove(label);
                }
              }
              if (isPassword && lowerLabel.contains('confirmar')) {
                if (val.isNotEmpty && val != _regPasswordCtrl.text) {
                  _fieldErrors[label] = 'Las contraseÃ±as no coinciden';
                } else {
                  _fieldErrors.remove(label);
                }
              }
              if (esMoneda) {
                final m = double.tryParse(val.trim());
                if (val.trim().isNotEmpty && (m == null || m <= 0)) {
                  _fieldErrors[label] = 'Ingresa un monto numÃ©rico mayor a 0';
                } else {
                  _fieldErrors.remove(label);
                }
              }
              final isSpecial = esTelefono ||
                  esMoneda ||
                  isPassword ||
                  lowerLabel.contains('curp') ||
                  lowerLabel.contains('rfc') ||
                  lowerLabel.contains('postal') ||
                  lowerLabel.contains('correo') ||
                  lowerLabel.contains('nacimiento');
              if (!isSpecial && val.trim().isNotEmpty) {
                final minLen = lowerLabel.contains('exterior') ? 1 : 2;
                if (val.trim().length < minLen) {
                  _fieldErrors[label] = 'MÃ­nimo $minLen ${minLen == 1 ? "carÃ¡cter" : "caracteres"} (${val.trim().length}/$minLen)';
                } else if (soloLetras && !RegExp(r'^[a-zA-ZÃ¡Ã©Ã­Ã³ÃºÃÃ‰ÃÃ“ÃšÃ±Ã‘\s]+$').hasMatch(val.trim())) {
                  _fieldErrors[label] = 'Solo se permiten letras';
                } else {
                  _fieldErrors.remove(label);
                }
              } else if (!isSpecial && val.trim().isEmpty) {
                _fieldErrors.remove(label);
              }
            });
            if (onChangedExtra != null) onChangedExtra(val);
          },
          decoration: InputDecoration(
            hintText: hintText,
            counterText: '',
            errorText: fieldErr,
            errorMaxLines: 2,
            suffixIcon: showPasswordToggle
                ? IconButton(
                    icon: Icon(
                      isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                      size: 20,
                      color: const Color(0xFF64748B),
                    ),
                    onPressed: onTogglePassword,
                  )
                : suffixIcon,
          ),
        ),
      ],
    );
  }

  Widget _buildGridRow(Widget w1, Widget w2) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > 500) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: w1),
              const SizedBox(width: 16),
              Expanded(child: w2),
            ],
          );
        } else {
          return Column(
            children: [
              w1,
              const SizedBox(height: 12),
              w2,
            ],
          );
        }
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
          ),
          const SizedBox(height: 4),
          const Divider(color: Color(0xFFE2E8F0), thickness: 1),
        ],
      ),
    );
  }

  Widget _buildSexoDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sexo',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        DropdownButtonFormField<String>(
          value: _regSexo,
          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
          hint: const Text('Seleccionaâ€¦', style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
          items: const [
            DropdownMenuItem(value: null, child: Text('Seleccionaâ€¦')),
            DropdownMenuItem(value: 'FEMENINO', child: Text('Femenino')),
            DropdownMenuItem(value: 'MASCULINO', child: Text('Masculino')),
            DropdownMenuItem(value: 'OTRO', child: Text('Otro')),
          ],
          onChanged: (val) => setState(() => _regSexo = val),
        ),
      ],
    );
  }

  Widget _buildEstadoDropdown() {
    final current = _estadosMexico.contains(_regEstadoCtrl.text.trim()) ? _regEstadoCtrl.text.trim() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Estado (CatÃ¡logo oficial) *',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        DropdownButtonFormField<String>(
          value: current,
          isExpanded: true,
          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
          hint: const Text('Selecciona un estadoâ€¦', style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
          items: _estadosMexico
              .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() => _regEstadoCtrl.text = val);
            }
          },
        ),
      ],
    );
  }

  Widget _buildEstadoCivilDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Estado civil',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 5),
        DropdownButtonFormField<String>(
          value: _regEstadoCivil,
          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
          hint: const Text('Seleccionaâ€¦', style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8))),
          items: const [
            DropdownMenuItem(value: null, child: Text('Seleccionaâ€¦')),
            DropdownMenuItem(value: 'SOLTERO', child: Text('Soltero(a)')),
            DropdownMenuItem(value: 'CASADO', child: Text('Casado(a)')),
            DropdownMenuItem(value: 'DIVORCIADO', child: Text('Divorciado(a)')),
            DropdownMenuItem(value: 'VIUDO', child: Text('Viudo(a)')),
            DropdownMenuItem(value: 'UNION_LIBRE', child: Text('UniÃ³n libre')),
          ],
          onChanged: (val) => setState(() => _regEstadoCivil = val),
        ),
      ],
    );
  }

  // ===================== FORMULARIO 2FA =====================

  Widget _buildTwoFactorForm() {
    final isMobile = MediaQuery.of(context).size.width < 480;
    return Container(
      constraints: const BoxConstraints(maxWidth: 440),
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x66000000), blurRadius: 36, offset: Offset(0, 18)),
          BoxShadow(color: Color(0x1F10B981), blurRadius: 20, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF059669)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x4010B981), blurRadius: 14, offset: Offset(0, 5)),
                ],
              ),
              child: const Icon(Icons.shield_rounded, color: Colors.white, size: 32),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'VerificaciÃ³n de Seguridad',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            _challenge?.mensaje ?? 'Hemos enviado un cÃ³digo de seguridad de 6 dÃ­gitos a tu correo electrÃ³nico registrado. IngrÃ©salo para verificar tu identidad y acceder.',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),

          // NotificaciÃ³n de envÃ­o a correo
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.mark_email_read_outlined, size: 16, color: Color(0xFF2563EB)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _challenge?.correo != null
                        ? 'CÃ³digo y PIN enviados en 2 correos a: ${_challenge!.correo}'
                        : 'Revisa tu bandeja: te enviamos 2 correos por separado (CÃ³digo y PIN)',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),



          TextField(
            controller: _otpController,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 8, color: Color(0xFF0F172A)),
            decoration: InputDecoration(
              hintText: 'â€¢â€¢â€¢â€¢â€¢â€¢',
              counterText: '',
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFCBD5E1))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF10B981), width: 2)),
            ),
          ),

          if (_authError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                border: Border.all(color: const Color(0xFFFECACA)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _authError!,
                style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12, fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ),
          ],

          const SizedBox(height: 20),

          Container(
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF10B981), Color(0xFF059669)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Color(0x4010B981), blurRadius: 10, offset: Offset(0, 4)),
              ],
            ),
            child: ElevatedButton(
              onPressed: _authLoading ? null : _handleVerify2FA,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _authLoading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text(
                      'Verificar y Continuar',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: () => setState(() => _challenge = null),
            icon: const Icon(Icons.arrow_back_rounded, size: 16, color: Color(0xFF64748B)),
            label: const Text('Volver al inicio de sesiÃ³n', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

extension ColorMaterial on ColorScheme {
  static const emerald = Colors.teal;
}
