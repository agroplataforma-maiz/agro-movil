import 'package:flutter/material.dart';
import 'package:Agromaiz/models/investigador_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/models/organizacion_model.dart';
import 'dart:math';

class OrganizacionScreen extends StatefulWidget {
  final String rolUsuario;
  final String? usuarioId;

  const OrganizacionScreen({
    super.key,
    required this.rolUsuario,
    this.usuarioId,
  });

  @override
  State<OrganizacionScreen> createState() => _OrganizacionScreenState();
}

class _OrganizacionScreenState extends State<OrganizacionScreen> {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> organizaciones = [];
  List<Map<String, dynamic>> investigadores = [];
  List<Map<String, dynamic>> investigadoresDisponibles = [];
  final Map<String, bool> organizacionesExpandidas = {};
  final Map<String, Set<String>> usuariosAsignadosLocalmente = {};
  final Map<String, String?> usuarioSeleccionadoPorOrganizacion = {};
  final Map<String, bool> agregandoMiembro = {};
  final Map<String, List<Map<String, dynamic>>> miembrosPorOrganizacion = {};
  final Map<String, bool> cargandoMiembros = {};
  bool cargandoTodosLosMiembros = false;
  String? errorTodosLosMiembros;

  List<Map<String, dynamic>> usuarios = [];

  bool cargandoUsuarios = false;
  String? errorUsuarios;
  bool cargandoInvestigadoresDisponibles = false;
  String? errorInvestigadoresDisponibles;

  String? propietarioSeleccionadoId;

  final Set<String> _investigadoresEliminando = <String>{};

  bool cargandoInvestigadores = false;
  String? errorInvestigadores;

  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController nombreController = TextEditingController();
  final TextEditingController institucionController = TextEditingController();
  final TextEditingController especialidadController = TextEditingController();
  final TextEditingController orcidController = TextEditingController();
  final TextEditingController paisController = TextEditingController();
  final TextEditingController notasController = TextEditingController();
  final TextEditingController nombreOrganizacionController =
      TextEditingController();
  final TextEditingController descripcionOrganizacionController =
      TextEditingController();

  bool mostrarFormularioOrganizacion = false;
  bool mostrarFormularioInvestigador = false;
  bool mostrarPassword = false;
  bool registrandoInvestigador = false;
  bool mostrandoErrorRegistro = false;

  String errorRegistro = '';

  int _seccionActual = 0;

  bool cargandoOrganizaciones = false;
  bool registrandoOrganizacion = false;
  String? errorOrganizaciones;

  static const Color verde = Color(0xFF356B4F);
  static const Color verdeClaro = Color(0xFFEAF1EC);
  static const Color fondo = Color(0xFFF7F8F6);
  static const Color texto = Color(0xFF202820);
  static const Color textoSecundario = Color(0xFF6D756E);
  static const Color borde = Color(0xFFE1E5E1);
  static const Color naranja = Color(0xFFE68A00);
  static const tierra = Color(0xFFF4EFE4);

  String _generarOrcid() {
    final random = Random();

    final parte1 = '0000';

    final parte2 = (1000 + random.nextInt(9000)).toString();

    final parte3 = (1000 + random.nextInt(9000)).toString();

    final parte4 = (1000 + random.nextInt(9000)).toString();

    return '$parte1-$parte2-$parte3-$parte4';
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    nombreController.dispose();
    institucionController.dispose();
    especialidadController.dispose();
    orcidController.dispose();
    paisController.dispose();
    notasController.dispose();
    nombreOrganizacionController.dispose();
    descripcionOrganizacionController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();

    _cargarDatosIniciales();
  }

  Future<void> _cargarDatosIniciales() async {
    final tareas = <Future>[
      _cargarInvestigadores(),
      _cargarInvestigadoresDisponibles(),
      _cargarOrganizaciones(),
    ];

    final puedeGestionarMiembros =
        widget.rolUsuario == 'administrador' ||
        widget.rolUsuario == 'investigador';

    if (puedeGestionarMiembros) {
      tareas.add(_cargarUsuarios());
    }

    await Future.wait(tareas);

    if (puedeGestionarMiembros && mounted && organizaciones.isNotEmpty) {
      await _cargarTodosLosMiembros();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tierra,
      appBar: AppBar(
        backgroundColor: tierra,
        foregroundColor: texto,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Organizaciones',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: verde,
          onRefresh: _actualizar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
            children: [
              _encabezado(),
              const SizedBox(height: 18),
              if (mostrarFormularioOrganizacion) _formularioOrganizacion(),
              if (mostrarFormularioOrganizacion) const SizedBox(height: 18),
              if (mostrarFormularioInvestigador) _formularioInvestigador(),
              if (mostrarFormularioInvestigador) const SizedBox(height: 18),
              if (mostrandoErrorRegistro) _errorRegistro(),
              if (mostrandoErrorRegistro) const SizedBox(height: 18),
              _tituloSeccion('Resumen', 'Vista general del sistema'),
              const SizedBox(height: 12),
              _resumen(),
              const SizedBox(height: 24),

              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _seccionActual = 0;
                        });
                      },
                      child: const Text('Organizaciones'),
                    ),
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _seccionActual = 1;
                        });
                      },
                      child: const Text('Investigadores'),
                    ),
                  ),
                ],
              ),
              if (_seccionActual == 0)
                _listaOrganizaciones()
              else
                _listaInvestigadores(),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  String _obtenerNombrePropietario(String? propietarioId) {
    if (propietarioId == null || propietarioId.trim().isEmpty) {
      return 'Sin propietario';
    }

    final id = propietarioId.trim();

    Map<String, dynamic>? investigador;

    for (final item in investigadores) {
      final investigadorId = item['id']?.toString().trim();
      final investigadorUserId = item['user_id']?.toString().trim();

      if (investigadorId == id || investigadorUserId == id) {
        investigador = item;
        break;
      }
    }

    if (investigador == null) {
      final usuario = usuarios.cast<Map<String, dynamic>?>().firstWhere(
        (usuario) => usuario?['id']?.toString().trim() == id,
        orElse: () => null,
      );

      if (usuario != null) {
        final nombre = usuario['nombre_completo']?.toString().trim() ?? '';
        final username = usuario['username']?.toString().trim() ?? '';

        if (nombre.isNotEmpty && username.isNotEmpty) {
          return '$nombre (@$username)';
        }

        if (nombre.isNotEmpty) {
          return nombre;
        }

        if (username.isNotEmpty) {
          return '@$username';
        }

        return 'Propietario';
      }
    }

    if (investigador == null) {
      return 'Propietario no encontrado';
    }

    final nombre = investigador['nombre_completo']?.toString().trim() ?? '';
    final username = investigador['username']?.toString().trim() ?? '';
    final email = investigador['email']?.toString().trim() ?? '';

    if (nombre.isNotEmpty && username.isNotEmpty) {
      return '$nombre (@$username)';
    }

    if (nombre.isNotEmpty) {
      return nombre;
    }

    if (username.isNotEmpty) {
      return '@$username';
    }

    if (email.isNotEmpty) {
      return email;
    }

    return 'Investigador sin nombre';
  }

  bool _esPropietario(Map<String, dynamic> organizacion) {
    final usuarioIdActual = widget.usuarioId?.trim();

    final propietarioId = organizacion['propietario_id']?.toString().trim();

    if (usuarioIdActual == null ||
        usuarioIdActual.isEmpty ||
        propietarioId == null ||
        propietarioId.isEmpty) {
      return false;
    }

    if (propietarioId == usuarioIdActual) {
      return true;
    }

    for (final investigador in investigadores) {
      final investigadorId = investigador['id']?.toString().trim();

      final investigadorUserId = investigador['user_id']?.toString().trim();

      if (investigadorId == propietarioId &&
          investigadorUserId == usuarioIdActual) {
        return true;
      }

      if (investigadorId == propietarioId &&
          investigadorId == usuarioIdActual) {
        return true;
      }

      if (investigadorUserId == propietarioId &&
          investigadorUserId == usuarioIdActual) {
        return true;
      }
    }

    for (final usuario in usuarios) {
      final usuarioId = usuario['id']?.toString().trim();

      if (usuarioId == propietarioId && usuarioId == usuarioIdActual) {
        return true;
      }
    }

    return false;
  }

  bool _puedeGestionarOrganizacion(Map<String, dynamic> organizacion) {
    return widget.rolUsuario == 'administrador' || _esPropietario(organizacion);
  }

  void _mostrarAviso(
    String mensaje, {
    bool esError = false,
    String? detalleTecnico,
  }) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    final tieneDetalle =
        detalleTecnico != null && detalleTecnico.trim().isNotEmpty;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: esError
                      ? const Color(0xFFFFE8E3)
                      : const Color(0xFFEAF1DE),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  esError
                      ? Icons.error_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color: esError
                      ? const Color(0xFFB44A3C)
                      : const Color(0xFF5B7F35),
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mensaje,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: esError
                            ? const Color(0xFF5A2D27)
                            : const Color(0xFF26351F),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    if (tieneDetalle) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () {
                          messenger.hideCurrentSnackBar();
                          _mostrarErrorTecnico(detalleTecnico!);
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: esError ? verde : texto,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Ver error tecnico',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          duration: Duration(seconds: tieneDetalle ? 4 : 2),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 18),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          backgroundColor: const Color(0xFFFFFEF9),
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: BorderSide(
              color: esError
                  ? const Color(0xFFF0CFC8)
                  : const Color(0xFFDDE5D2),
            ),
          ),
        ),
      );
  }

  void _mostrarErrorTecnico(String error) {
    if (!mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.bug_report_outlined, color: Color(0xFFB44A3C)),
              SizedBox(width: 10),
              Expanded(child: Text('Detalle tecnico')),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 500),
            child: SingleChildScrollView(
              child: SelectableText(
                error,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  String _mensajeAmigableError(Object error) {
    final mensaje = error.toString().toLowerCase();

    if (mensaje.contains('socketexception') ||
        mensaje.contains('failed host lookup') ||
        mensaje.contains('connection refused') ||
        mensaje.contains('connection reset') ||
        mensaje.contains('connection timed out') ||
        mensaje.contains('network is unreachable') ||
        mensaje.contains('clientexception') ||
        mensaje.contains('timeout')) {
      return 'No se pudo conectar con el servidor. Verifica tu conexion a internet e intenta nuevamente.';
    }

    if (mensaje.contains('401') ||
        mensaje.contains('unauthorized') ||
        mensaje.contains('token')) {
      return 'Tu sesion ya no es valida. Inicia sesion nuevamente para continuar.';
    }

    if (mensaje.contains('403') || mensaje.contains('forbidden')) {
      return 'No tienes permisos suficientes para realizar esta accion.';
    }

    if (mensaje.contains('404') || mensaje.contains('not found')) {
      return 'No se encontro la informacion solicitada en el servidor.';
    }

    if (mensaje.contains('422')) {
      return 'Los datos enviados no son validos. Revisa la informacion e intenta nuevamente.';
    }

    if (mensaje.contains('500') ||
        mensaje.contains('502') ||
        mensaje.contains('503') ||
        mensaje.contains('504')) {
      return 'El servidor no esta disponible en este momento. Intenta nuevamente mas tarde.';
    }

    return 'Ocurrio un problema al comunicarse con el servidor. Intenta nuevamente.';
  }

  Future<void> _cargarUsuarios() async {
    if (!mounted) return;

    setState(() {
      cargandoUsuarios = true;
      errorUsuarios = null;
    });

    try {
      final resultado = await _apiService.obtenerUsuariosServidor();

      if (resultado is! List) {
        throw Exception('El servidor no devolvio una lista de usuarios.');
      }

      final lista = resultado
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        usuarios = lista;
        cargandoUsuarios = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoUsuarios = false;
        errorUsuarios = e.toString();
      });
    }
  }

  Future<void> _cargarInvestigadoresDisponibles() async {
    if (!mounted) return;

    setState(() {
      cargandoInvestigadoresDisponibles = true;
      errorInvestigadoresDisponibles = null;
    });

    try {
      final resultado = await _apiService.obtenerInvestigadoresDisponibles();

      if (resultado is! List) {
        throw Exception(
          'El servidor no devolvio una lista de investigadores disponibles.',
        );
      }

      final lista = resultado
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        investigadoresDisponibles = lista;
        cargandoInvestigadoresDisponibles = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoInvestigadoresDisponibles = false;
        errorInvestigadoresDisponibles = e.toString();
      });
    }
  }

  Future<void> _cargarInvestigadores() async {
    if (!mounted) return;

    setState(() {
      cargandoInvestigadores = true;
      errorInvestigadores = null;
    });

    try {
      final resultado = await _apiService.obtenerInvestigadores();

      if (resultado is! List) {
        throw Exception('El servidor no devolvio una lista de investigadores.');
      }

      final lista = resultado
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        investigadores = lista;
        cargandoInvestigadores = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoInvestigadores = false;
        errorInvestigadores = e.toString();
      });
    }
  }

  Future<void> _cargarOrganizaciones() async {
    if (!mounted) return;

    setState(() {
      cargandoOrganizaciones = true;
      errorOrganizaciones = null;
    });

    try {
      final resultado = await _apiService.obtenerOrganizaciones();

      if (resultado is! List) {
        throw Exception('El servidor no devolvio una lista de organizaciones.');
      }

      final lista = resultado
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        organizaciones = lista;
        cargandoOrganizaciones = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoOrganizaciones = false;
        errorOrganizaciones = e.toString();
      });
    }
  }

  Future<void> _actualizar() async {
    final tareas = <Future>[
      _cargarOrganizaciones(),
      _cargarInvestigadores(),
      _cargarInvestigadoresDisponibles(),
    ];

    final puedeGestionarMiembros =
        widget.rolUsuario == 'administrador' ||
        widget.rolUsuario == 'investigador';

    if (puedeGestionarMiembros) {
      tareas.add(_cargarUsuarios());
    }

    await Future.wait(tareas);

    if (puedeGestionarMiembros && mounted && organizaciones.isNotEmpty) {
      await _cargarTodosLosMiembros();
    }

    if (!mounted) return;

    _mostrarAviso('Datos actualizados correctamente.');
  }

  Widget _encabezado() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: verdeClaro,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.business_outlined,
                  color: verde,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Organizaciones e investigadores',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: texto,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Administra las organizaciones, registra investigadores y asignalos a una organizacion.',
            style: TextStyle(
              fontSize: 13,
              color: textoSecundario,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          if (widget.rolUsuario == 'administrador') ...[
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    mostrarFormularioOrganizacion =
                        !mostrarFormularioOrganizacion;
                    mostrarFormularioInvestigador = false;
                    mostrandoErrorRegistro = false;
                  });
                },
                icon: Icon(
                  mostrarFormularioOrganizacion ? Icons.close : Icons.add,
                  size: 20,
                ),
                label: Text(
                  mostrarFormularioOrganizacion
                      ? 'Cerrar formulario'
                      : 'Nueva organizacion',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: verde,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: registrandoInvestigador
                  ? null
                  : () {
                      setState(() {
                        mostrarFormularioInvestigador =
                            !mostrarFormularioInvestigador;
                        mostrarFormularioOrganizacion = false;
                        mostrandoErrorRegistro = false;

                        if (mostrarFormularioInvestigador) {
                          orcidController.text = _generarOrcid();
                        } else {
                          orcidController.clear();
                        }
                      });
                    },
              icon: Icon(
                mostrarFormularioInvestigador
                    ? Icons.close
                    : Icons.person_add_alt_1,
                size: 20,
              ),
              label: Text(
                mostrarFormularioInvestigador
                    ? 'Cerrar formulario'
                    : 'Nuevo investigador',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: verde,
                side: const BorderSide(color: verde),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tituloSeccion(String titulo, String subtitulo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: texto,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitulo,
          style: const TextStyle(fontSize: 12, color: textoSecundario),
        ),
      ],
    );
  }

  Widget _resumen() {
    return Column(
      children: [
        _tarjetaResumen(
          titulo: 'Organizaciones',
          valor: organizaciones.length.toString(),
          icono: Icons.business_outlined,
        ),

        const SizedBox(height: 10),

        _tarjetaResumen(
          titulo: 'Investigadores',
          valor: investigadores.length.toString(),
          icono: Icons.science_outlined,
        ),
      ],
    );
  }

  Widget _tarjetaResumen({
    required String titulo,
    required String valor,
    required IconData icono,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: verdeClaro,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icono, color: verde, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titulo,
              style: const TextStyle(fontSize: 13, color: textoSecundario),
            ),
          ),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: texto,
            ),
          ),
        ],
      ),
    );
  }

  Widget _formularioOrganizacion() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.business_outlined, color: verde),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Nueva organizacion',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: texto,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          _campoOrganizacion(
            controller: nombreOrganizacionController,
            label: 'Nombre',
            hint: 'Nombre de la organizacion',
            icono: Icons.business_outlined,
          ),

          const SizedBox(height: 12),

          TextField(
            controller: descripcionOrganizacionController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Descripcion',
              hintText: 'Descripcion de la organizacion',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 60),
                child: Icon(Icons.description_outlined),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: borde),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: verde, width: 1.5),
              ),
              filled: true,
              fillColor: fondo,
            ),
          ),

          const SizedBox(height: 18),

          if (cargandoInvestigadoresDisponibles)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(color: verde),
              ),
            )
          else if (errorInvestigadoresDisponibles != null)
            _tarjetaErrorServidor(
              titulo: 'No se pudieron cargar los investigadores',
              mensajeTecnico: errorInvestigadoresDisponibles!,
              onReintentar: _cargarInvestigadoresDisponibles,
            )
          else if (investigadoresDisponibles.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: fondo,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borde),
              ),
              child: const Row(
                children: [
                  Icon(Icons.person_search_outlined, color: textoSecundario),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No hay investigadores disponibles para ser propietarios.',
                      style: TextStyle(fontSize: 12, color: textoSecundario),
                    ),
                  ),
                ],
              ),
            )
          else
            DropdownButtonFormField<String>(
              value:
                  investigadoresDisponibles
                      .map((investigador) => investigador['id']?.toString())
                      .whereType<String>()
                      .contains(propietarioSeleccionadoId)
                  ? propietarioSeleccionadoId
                  : null,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Propietario',
                hintText: 'Selecciona el investigador propietario',
                prefixIcon: const Icon(Icons.science_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: borde),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: verde, width: 1.5),
                ),
                filled: true,
                fillColor: fondo,
              ),
              items: investigadoresDisponibles
                  .map((investigador) {
                    final id = investigador['id']?.toString();

                    if (id == null || id.isEmpty) {
                      return null;
                    }

                    final nombre =
                        investigador['nombre_completo']?.toString().trim() ??
                        '';

                    final email =
                        investigador['email']?.toString().trim() ?? '';

                    final texto = nombre.isNotEmpty
                        ? nombre
                        : email.isNotEmpty
                        ? email
                        : 'Investigador';

                    return DropdownMenuItem<String>(
                      value: id,
                      child: SizedBox(
                        width: double.infinity,
                        child: Text(
                          email.isNotEmpty && nombre.isNotEmpty
                              ? '$nombre — $email'
                              : texto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    );
                  })
                  .whereType<DropdownMenuItem<String>>()
                  .toList(),
              onChanged: (valor) {
                setState(() {
                  propietarioSeleccionadoId = valor;
                });
              },
            ),

          const SizedBox(height: 18),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: registrandoOrganizacion
                  ? null
                  : _registrarOrganizacion,
              icon: registrandoOrganizacion
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.business),
              label: Text(
                registrandoOrganizacion
                    ? 'Registrando...'
                    : 'Registrar organizacion',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: verde,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                disabledForegroundColor: Colors.grey.shade600,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: registrandoOrganizacion
                  ? null
                  : _cancelarRegistroOrganizacion,
              style: OutlinedButton.styleFrom(
                foregroundColor: texto,
                side: const BorderSide(color: borde),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Cancelar'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _campoOrganizacion({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icono,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icono),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: verde, width: 1.5),
        ),
        filled: true,
        fillColor: fondo,
      ),
    );
  }

  Future<void> _registrarOrganizacion() async {
    FocusScope.of(context).unfocus();

    final nombre = nombreOrganizacionController.text.trim();
    final descripcion = descripcionOrganizacionController.text.trim();

    if (nombre.isEmpty || descripcion.isEmpty) {
      _mostrarAviso(
        'Completa el nombre y la descripcion de la organizacion.',
        esError: true,
      );
      return;
    }

    if (propietarioSeleccionadoId == null ||
        propietarioSeleccionadoId!.isEmpty) {
      _mostrarAviso(
        'Selecciona el propietario de la organizacion.',
        esError: true,
      );
      return;
    }

    setState(() {
      registrandoOrganizacion = true;
      mostrandoErrorRegistro = false;
    });

    try {
      await _apiService.crearOrganizacion(
        nombre: nombre,
        descripcion: descripcion,
        propietarioId: propietarioSeleccionadoId!,
      );

      if (!mounted) return;

      nombreOrganizacionController.clear();
      descripcionOrganizacionController.clear();

      setState(() {
        propietarioSeleccionadoId = null;
        registrandoOrganizacion = false;
        mostrarFormularioOrganizacion = false;
      });

      await Future.wait([
        _cargarInvestigadoresDisponibles(),
        _cargarOrganizaciones(),
      ]);

      if (!mounted) return;

      _mostrarAviso('La organizacion fue registrada correctamente.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        registrandoOrganizacion = false;
        mostrandoErrorRegistro = true;
        errorRegistro = e.toString();
      });
    }
  }

  void _cancelarRegistroOrganizacion() {
    nombreOrganizacionController.clear();
    descripcionOrganizacionController.clear();

    setState(() {
      propietarioSeleccionadoId = null;
      mostrarFormularioOrganizacion = false;
      mostrandoErrorRegistro = false;
    });
  }

  Widget _formularioInvestigador() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.science_outlined, color: verde),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Registrar investigador',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: texto,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Ingresa los datos del investigador para registrarlo en el sistema.',
            style: TextStyle(fontSize: 12, color: textoSecundario, height: 1.4),
          ),
          const SizedBox(height: 18),
          _campo(
            controller: usernameController,
            label: 'Usuario',
            hint: 'Nombre de usuario',
            icono: Icons.person_outline,
          ),
          const SizedBox(height: 12),
          _campo(
            controller: emailController,
            label: 'Correo electronico',
            hint: 'correo@ejemplo.com',
            icono: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          _campoPassword(),
          const SizedBox(height: 12),
          _campo(
            controller: nombreController,
            label: 'Nombre completo',
            hint: 'Nombre y apellidos',
            icono: Icons.badge_outlined,
          ),
          const SizedBox(height: 12),
          _campo(
            controller: institucionController,
            label: 'Institucion',
            hint: 'Institucion a la que pertenece',
            icono: Icons.account_balance_outlined,
          ),
          const SizedBox(height: 12),
          _campo(
            controller: especialidadController,
            label: 'Especialidad',
            hint: 'Area de especialidad',
            icono: Icons.school_outlined,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: orcidController,
            readOnly: true,
            decoration: InputDecoration(
              labelText: 'ORCID',
              hintText: 'Identificador generado automáticamente',
              prefixIcon: const Icon(Icons.badge_outlined),
              suffixIcon: const Icon(Icons.lock_outline),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _campo(
            controller: paisController,
            label: 'Pais',
            hint: 'Pais del investigador',
            icono: Icons.public_outlined,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notasController,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Notas',
              hintText: 'Informacion adicional',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 60),
                child: Icon(Icons.notes_outlined),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: borde),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: verde, width: 1.5),
              ),
              filled: true,
              fillColor: fondo,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: registrandoInvestigador
                  ? null
                  : _registrarInvestigador,
              icon: registrandoInvestigador
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.person_add_alt_1),
              label: Text(
                registrandoInvestigador
                    ? 'Registrando...'
                    : 'Registrar investigador',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: verde,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                disabledForegroundColor: Colors.grey.shade600,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: registrandoInvestigador
                  ? null
                  : _cancelarRegistroInvestigador,
              style: OutlinedButton.styleFrom(
                foregroundColor: texto,
                side: const BorderSide(color: borde),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Cancelar'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _campoPassword() {
    return TextField(
      controller: passwordController,
      obscureText: !mostrarPassword,
      decoration: InputDecoration(
        labelText: 'Password',
        hintText: 'Password del investigador',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          onPressed: () {
            setState(() {
              mostrarPassword = !mostrarPassword;
            });
          },
          icon: Icon(
            mostrarPassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: verde, width: 1.5),
        ),
        filled: true,
        fillColor: fondo,
      ),
    );
  }

  Widget _campo({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icono,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icono),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: verde, width: 1.5),
        ),
        filled: true,
        fillColor: fondo,
      ),
    );
  }

  Widget _errorRegistro() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFFFD9A8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_off_outlined, color: naranja),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No se pudo registrar el investigador',
                  style: TextStyle(fontWeight: FontWeight.w700, color: texto),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _mensajeAmigableError(errorRegistro),
            style: const TextStyle(
              fontSize: 13,
              color: textoSecundario,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {
              _mostrarErrorTecnico(errorRegistro);
            },
            icon: const Icon(Icons.code, size: 18),
            label: const Text('Ver error tecnico'),
            style: TextButton.styleFrom(
              foregroundColor: texto,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _registrarInvestigador() async {
    FocusScope.of(context).unfocus();

    if (!_formularioValido()) {
      return;
    }

    setState(() {
      registrandoInvestigador = true;
      mostrandoErrorRegistro = false;
    });

    try {
      final investigador = Investigador(
        username: usernameController.text.trim(),
        email: emailController.text.trim(),
        password: passwordController.text,
        nombreCompleto: nombreController.text.trim(),
        institucion: institucionController.text.trim(),
        especialidad: especialidadController.text.trim(),
        orcid: orcidController.text.trim(),
        pais: paisController.text.trim(),
        notas: notasController.text.trim(),
      );

      await _apiService.crearInvestigador(investigador);

      if (!mounted) return;

      await _cargarInvestigadores();

      _limpiarFormulario();

      setState(() {
        registrandoInvestigador = false;
        mostrarFormularioInvestigador = false;
        mostrandoErrorRegistro = false;
      });

      _mostrarAviso('El investigador fue registrado correctamente.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        registrandoInvestigador = false;
        mostrandoErrorRegistro = true;
        errorRegistro = e.toString();
      });
    }
  }

  bool _formularioValido() {
    if (usernameController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.isEmpty ||
        nombreController.text.trim().isEmpty ||
        institucionController.text.trim().isEmpty ||
        especialidadController.text.trim().isEmpty ||
        paisController.text.trim().isEmpty) {
      _mostrarAviso(
        'Completa los campos obligatorios para continuar.',
        esError: true,
      );

      return false;
    }
    return true;
  }

  void _cancelarRegistroInvestigador() {
    _limpiarFormulario();

    setState(() {
      mostrarFormularioInvestigador = false;
      mostrandoErrorRegistro = false;
    });
  }

  void _limpiarFormulario() {
    usernameController.clear();
    emailController.clear();
    passwordController.clear();
    nombreController.clear();
    institucionController.clear();
    especialidadController.clear();
    orcidController.clear();
    paisController.clear();
    notasController.clear();

    mostrarPassword = false;
  }

  Widget _tarjetaErrorServidor({
    required String titulo,
    required String mensajeTecnico,
    required VoidCallback onReintentar,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFD9A8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEED8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.cloud_off_outlined,
                  color: naranja,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: texto,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _mensajeAmigableError(mensajeTecnico),
            style: const TextStyle(
              fontSize: 13,
              color: textoSecundario,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onReintentar,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reintentar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: verde,
                    side: const BorderSide(color: verde),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Ver detalle tecnico',
                onPressed: () => _mostrarErrorTecnico(mensajeTecnico),
                icon: const Icon(Icons.info_outline, color: textoSecundario),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _listaOrganizaciones() {
    if (cargandoOrganizaciones) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorOrganizaciones != null) {
      return _tarjetaErrorServidor(
        titulo: 'No se pudieron cargar las organizaciones',
        mensajeTecnico: errorOrganizaciones!,
        onReintentar: _cargarOrganizaciones,
      );
    }

    if (organizaciones.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borde),
        ),
        child: const Column(
          children: [
            Icon(Icons.business_outlined, size: 45, color: textoSecundario),
            SizedBox(height: 12),
            Text(
              'No hay organizaciones registradas.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: texto,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Las organizaciones que registres apareceran aquí.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: textoSecundario),
            ),
          ],
        ),
      );
    }

    return Column(children: organizaciones.map(_tarjetaOrganizacion).toList());
  }

  Widget _tarjetaOrganizacion(Map<String, dynamic> organizacion) {
    final organizacionId = organizacion['id']?.toString() ?? '';
    final propietarioId = organizacion['propietario_id']?.toString();
    final propietario = _obtenerNombrePropietario(propietarioId);
    final nombre = organizacion['nombre']?.toString() ?? '';
    final descripcion = organizacion['descripcion']?.toString() ?? '';
    final activo = organizacion['activo'] == true;
    final estaExpandida = organizacionesExpandidas[organizacionId] ?? false;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: verdeClaro,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.business_outlined,
                  color: verde,
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre.isEmpty ? 'Organizacion sin nombre' : nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: texto,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: activo ? verdeClaro : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        activo ? 'Activa' : 'Inactiva',
                        style: TextStyle(
                          color: activo ? verde : textoSecundario,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (descripcion.isNotEmpty) ...[
            const SizedBox(height: 14),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: fondo,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.description_outlined,
                    color: verde,
                    size: 19,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      descripcion,
                      style: const TextStyle(
                        fontSize: 12,
                        color: textoSecundario,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: fondo,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.person_outline, color: verde, size: 19),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Propietario',
                        style: TextStyle(fontSize: 10, color: textoSecundario),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        propietario,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: texto,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (_puedeGestionarOrganizacion(organizacion))
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: organizacionId.isEmpty
                    ? null
                    : () => _alternarOrganizacion(organizacion),
                icon: Icon(
                  estaExpandida ? Icons.expand_less : Icons.group_outlined,
                ),
                label: Text(
                  estaExpandida ? 'Ocultar miembros' : 'Gestionar miembros',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: verde,
                  side: const BorderSide(color: verde),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

          if (_puedeGestionarOrganizacion(organizacion) && estaExpandida)
            _panelMiembrosOrganizacion(organizacion),
        ],
      ),
    );
  }

  Widget _panelMiembrosOrganizacion(Map<String, dynamic> organizacion) {
    final organizacionId = organizacion['id']?.toString();

    if (organizacionId == null || organizacionId.isEmpty) {
      return const SizedBox.shrink();
    }

    final usuariosAsignados =
        usuariosAsignadosLocalmente[organizacionId] ?? <String>{};

    final propietariosDeOrganizaciones = <String>{};

    for (final otraOrganizacion in organizaciones) {
      final propietarioUsuarioId = _obtenerUsuarioIdPropietario(
        otraOrganizacion,
      );

      if (propietarioUsuarioId != null && propietarioUsuarioId.isNotEmpty) {
        propietariosDeOrganizaciones.add(propietarioUsuarioId);
      }
    }

    final miembrosDeOtrasOrganizaciones = <String>{};

    for (final entry in miembrosPorOrganizacion.entries) {
      if (entry.key == organizacionId) {
        continue;
      }

      for (final miembro in entry.value) {
        final miembroId = miembro['usuario_id']?.toString().trim();

        if (miembroId != null && miembroId.isNotEmpty) {
          miembrosDeOtrasOrganizaciones.add(miembroId);
        }
      }
    }

    final miembrosDeEstaOrganizacion = <String>{
      ...usuariosAsignados,
      ..._obtenerIdsMiembros(organizacionId),
    };

    final usuariosDisponibles = usuarios.where((usuario) {
      final usuarioId = usuario['id']?.toString().trim();

      if (usuarioId == null || usuarioId.isEmpty) {
        return false;
      }

      if (propietariosDeOrganizaciones.contains(usuarioId)) {
        return false;
      }

      if (miembrosDeEstaOrganizacion.contains(usuarioId)) {
        return false;
      }

      if (miembrosDeOtrasOrganizaciones.contains(usuarioId)) {
        return false;
      }

      return true;
    }).toList();

    final usuarioSeleccionado =
        usuarioSeleccionadoPorOrganizacion[organizacionId];

    final estaAgregando = agregandoMiembro[organizacionId] ?? false;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: verdeClaro,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.group_outlined, color: verde, size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Miembros de la organizacion',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: texto,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          const Text(
            'Miembros actuales',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: texto,
            ),
          ),

          const SizedBox(height: 8),

          _listaMiembrosOrganizacion(organizacionId),

          const SizedBox(height: 14),

          const SizedBox(height: 14),

          const Text(
            'Agregar miembro',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: texto,
            ),
          ),

          const SizedBox(height: 8),

          if (cargandoUsuarios || cargandoTodosLosMiembros)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(color: verde),
              ),
            )
          else if (errorTodosLosMiembros != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8F0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFD9A8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'No se puede verificar la disponibilidad de los usuarios.',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: texto,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Se debe comprobar que no pertenezcan a otra organizacion antes de agregarlos.',
                    style: TextStyle(
                      fontSize: 11,
                      color: textoSecundario,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _cargarTodosLosMiembros,
                    icon: const Icon(Icons.refresh, size: 17),
                    label: const Text('Verificar nuevamente'),
                    style: TextButton.styleFrom(
                      foregroundColor: verde,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            )
          else if (usuariosDisponibles.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borde),
              ),
              child: const Text(
                'No hay usuarios disponibles para agregar.',
                style: TextStyle(fontSize: 12, color: textoSecundario),
              ),
            )
          else
            DropdownButtonFormField<String>(
              value: usuarioSeleccionado,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Usuario',
                hintText: 'Selecciona un usuario',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: borde),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: verde, width: 1.5),
                ),
                filled: true,
                fillColor: fondo,
              ),
              items: usuariosDisponibles.map((usuario) {
                final id = usuario['id']?.toString() ?? '';
                final nombre =
                    usuario['nombre_completo']?.toString().trim() ?? '';
                final username = usuario['username']?.toString().trim() ?? '';

                final textoUsuario = nombre.isNotEmpty
                    ? nombre
                    : username.isNotEmpty
                    ? username
                    : 'Usuario';

                return DropdownMenuItem<String>(
                  value: id,
                  child: Text(
                    username.isNotEmpty
                        ? '$textoUsuario (@$username)'
                        : textoUsuario,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: estaAgregando
                  ? null
                  : (valor) {
                      setState(() {
                        usuarioSeleccionadoPorOrganizacion[organizacionId] =
                            valor;
                      });
                    },
            ),

          const SizedBox(height: 10),

          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: estaAgregando || usuarioSeleccionado == null
                  ? null
                  : () => _agregarMiembro(organizacion, usuarioSeleccionado!),
              icon: estaAgregando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.person_add_alt_1),
              label: Text(estaAgregando ? 'Agregando...' : 'Agregar miembro'),
              style: ElevatedButton.styleFrom(
                backgroundColor: verde,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade300,
                disabledForegroundColor: Colors.grey.shade600,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _agregarMiembro(
    Map<String, dynamic> organizacion,
    String usuarioId,
  ) async {
    final organizacionId = organizacion['id']?.toString();

    if (organizacionId == null || organizacionId.isEmpty) {
      return;
    }

    setState(() {
      agregandoMiembro[organizacionId] = true;
    });

    try {
      await _apiService.agregarMiembroOrganizacion(
        organizacionId: organizacionId,
        usuarioId: usuarioId,
      );

      if (!mounted) return;

      setState(() {
        usuariosAsignadosLocalmente
            .putIfAbsent(organizacionId, () => <String>{})
            .add(usuarioId);

        miembrosPorOrganizacion
            .putIfAbsent(organizacionId, () => <Map<String, dynamic>>[])
            .add({
              'usuario_id': usuarioId,
              'activo': true,
              'fecha_ingreso': DateTime.now().toIso8601String(),
            });

        usuarioSeleccionadoPorOrganizacion[organizacionId] = null;
        agregandoMiembro[organizacionId] = false;
      });

      final usuario = usuarios.firstWhere(
        (item) => item['id']?.toString() == usuarioId,
        orElse: () => <String, dynamic>{},
      );

      final nombreUsuario =
          usuario['nombre_completo']?.toString().trim().isNotEmpty == true
          ? usuario['nombre_completo'].toString()
          : usuario['username']?.toString() ?? 'Usuario';

      _mostrarAviso('$nombreUsuario fue agregado a ${organizacion['nombre']}.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        agregandoMiembro[organizacionId] = false;
      });

      _mostrarAviso(
        _mensajeAmigableError(e),
        esError: true,
        detalleTecnico: e.toString(),
      );
    }
  }

  Future<void> _eliminarInvestigador(Map<String, dynamic> investigador) async {
    if (widget.rolUsuario != 'administrador') return;

    final id = investigador['id']?.toString().trim() ?? '';
    final nombre = investigador['nombre_completo']?.toString().trim() ?? '';
    if (id.isEmpty) {
      _mostrarAviso('El investigador no tiene un ID valido.', esError: true);
      return;
    }
    if (_investigadoresEliminando.contains(id)) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar investigador'),
        content: Text(
          '¿Deseas eliminar permanentemente a ${nombre.isEmpty ? 'este investigador' : nombre}?\n\n'
          'Esta accion no se puede deshacer.',
          style: const TextStyle(fontSize: 16, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    setState(() => _investigadoresEliminando.add(id));
    try {
      await _apiService.eliminarInvestigador(id);
      if (!mounted) return;
      setState(() {
        investigadores.removeWhere((item) => item['id']?.toString() == id);
        investigadoresDisponibles.removeWhere(
          (item) => item['id']?.toString() == id,
        );
        _investigadoresEliminando.remove(id);
      });
      await Future.wait([
        _cargarInvestigadores(),
        _cargarInvestigadoresDisponibles(),
        _cargarOrganizaciones(),
      ]);
      if (!mounted) return;
      _mostrarAviso('Investigador eliminado correctamente.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _investigadoresEliminando.remove(id));
      _mostrarAviso(
        _mensajeAmigableError(e),
        esError: true,
        detalleTecnico: e.toString(),
      );
    }
  }

  Widget _tarjetaInvestigador(Map<String, dynamic> investigador) {
    final nombre = investigador['nombre_completo']?.toString().trim() ?? '';

    final username = investigador['username']?.toString().trim() ?? '';

    final email = investigador['email']?.toString().trim() ?? '';

    final institucion = investigador['institucion']?.toString().trim() ?? '';

    final especialidad = investigador['especialidad']?.toString().trim() ?? '';

    final pais = investigador['pais']?.toString().trim() ?? '';

    final orcid = investigador['orcid']?.toString().trim() ?? '';

    final activo = investigador['activo'] == true;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: verdeClaro,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.science_outlined,
                  color: verde,
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre.isEmpty ? 'Investigador sin nombre' : nombre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: texto,
                      ),
                    ),

                    const SizedBox(height: 4),

                    if (username.isNotEmpty)
                      Text(
                        '@$username',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: textoSecundario,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: activo ? verdeClaro : Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  activo ? 'Activo' : 'Inactivo',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: activo ? verde : textoSecundario,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          if (email.isNotEmpty) _datoInvestigador(Icons.email_outlined, email),

          if (institucion.isNotEmpty) ...[
            const SizedBox(height: 10),
            _datoInvestigador(Icons.account_balance_outlined, institucion),
          ],

          if (especialidad.isNotEmpty) ...[
            const SizedBox(height: 10),
            _datoInvestigador(Icons.school_outlined, especialidad),
          ],

          if (pais.isNotEmpty) ...[
            const SizedBox(height: 10),
            _datoInvestigador(Icons.public_outlined, pais),
          ],

          if (orcid.isNotEmpty) ...[
            const SizedBox(height: 10),
            _datoInvestigador(Icons.fingerprint, 'ORCID: $orcid'),
          ],

          if (widget.rolUsuario == 'administrador') ...[
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    _investigadoresEliminando.contains(
                      investigador['id']?.toString() ?? '',
                    )
                    ? null
                    : () => _eliminarInvestigador(investigador),
                icon:
                    _investigadoresEliminando.contains(
                      investigador['id']?.toString() ?? '',
                    )
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_outline_rounded, size: 22),
                label: Text(
                  _investigadoresEliminando.contains(
                        investigador['id']?.toString() ?? '',
                      )
                      ? 'Eliminando...'
                      : 'Eliminar investigador',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade300),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _datoInvestigador(IconData icono, String textoDato) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 18, color: textoSecundario),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            textoDato,
            style: const TextStyle(
              fontSize: 11,
              color: textoSecundario,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  Widget _listaInvestigadores() {
    if (cargandoInvestigadores) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorInvestigadores != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borde),
        ),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 42, color: naranja),

            const SizedBox(height: 12),

            const Text(
              'No se pudieron cargar los investigadores',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: texto,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              errorInvestigadores!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: textoSecundario),
            ),

            const SizedBox(height: 16),

            ElevatedButton.icon(
              onPressed: _cargarInvestigadores,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: verde,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
            ),
          ],
        ),
      );
    }

    if (investigadores.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borde),
        ),
        child: const Column(
          children: [
            Icon(Icons.science_outlined, size: 45, color: textoSecundario),

            SizedBox(height: 12),

            Text(
              'No hay investigadores registrados.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: texto,
              ),
            ),

            SizedBox(height: 6),

            Text(
              'Los nuevos investigadores registrados aparecerán aquí.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: textoSecundario),
            ),
          ],
        ),
      );
    }

    return Column(children: investigadores.map(_tarjetaInvestigador).toList());
  }

  Widget _estado(String estado) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: verdeClaro,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        estado,
        style: const TextStyle(
          color: verde,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  void _mostrarAsignarInvestigador(Map<String, dynamic> organizacion) {
    Map<String, dynamic>? seleccionado;

    final disponibles = investigadores
        .where((investigador) => investigador['organizacion'] == null)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.72,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: borde,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 10, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: verdeClaro,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1,
                            color: verde,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Asignar investigador',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: texto,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                          },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: fondo,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        organizacion['nombre'].toString(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: texto,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: disponibles.isEmpty
                        ? _sinInvestigadores()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                            itemCount: disponibles.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final investigador = disponibles[index];

                              final estaSeleccionado =
                                  seleccionado?['id'] == investigador['id'];

                              return InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () {
                                  setSheetState(() {
                                    seleccionado = investigador;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: estaSeleccionado
                                        ? verdeClaro
                                        : fondo,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: estaSeleccionado ? verde : borde,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.person_outline,
                                          color: verde,
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              investigador['nombre_completo']
                                                  .toString(),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: texto,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              '@${investigador['username']}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: textoSecundario,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        estaSeleccionado
                                            ? Icons.check_circle
                                            : Icons.radio_button_unchecked,
                                        color: estaSeleccionado
                                            ? verde
                                            : Colors.grey,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  if (seleccionado != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      child: SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () {
                            _asignarInvestigador(
                              organizacion,
                              seleccionado!,
                              sheetContext,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: verde,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: const Text('Asignar investigador'),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _sinInvestigadores() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(25),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_search_outlined,
              size: 45,
              color: textoSecundario,
            ),
            SizedBox(height: 12),
            Text(
              'No hay investigadores disponibles.',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600, color: texto),
            ),
            SizedBox(height: 5),
            Text(
              'Registra un investigador para poder asignarlo a una organizacion.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: textoSecundario),
            ),
          ],
        ),
      ),
    );
  }

  void _asignarInvestigador(
    Map<String, dynamic> organizacion,
    Map<String, dynamic> investigador,
    BuildContext sheetContext,
  ) {
    final index = investigadores.indexWhere(
      (item) => item['id'] == investigador['id'],
    );

    if (index != -1) {
      setState(() {
        investigadores[index]['organizacion'] = organizacion['id'];

        final organizacionIndex = organizaciones.indexWhere(
          (item) => item['id'] == organizacion['id'],
        );

        if (organizacionIndex != -1) {
          final cantidadActual =
              organizaciones[organizacionIndex]['investigadores'] ?? 0;

          organizaciones[organizacionIndex]['investigadores'] =
              cantidadActual + 1;
        }
      });
    }

    Navigator.pop(sheetContext);

    _mostrarAviso(
      '${investigador['nombre_completo']} fue asignado a ${organizacion['nombre']}.',
    );
  }

  String? _obtenerUsuarioIdPropietario(Map<String, dynamic> organizacion) {
    final propietarioId = organizacion['propietario_id']?.toString().trim();

    if (propietarioId == null || propietarioId.isEmpty) {
      return null;
    }

    final usuarioDirecto = usuarios.cast<Map<String, dynamic>?>().firstWhere(
      (usuario) => usuario?['id']?.toString().trim() == propietarioId,
      orElse: () => null,
    );

    if (usuarioDirecto != null) {
      return propietarioId;
    }

    for (final investigador in investigadores) {
      final investigadorId = investigador['id']?.toString().trim();
      final investigadorUserId = investigador['user_id']?.toString().trim();

      if (investigadorId == propietarioId &&
          investigadorUserId != null &&
          investigadorUserId.isNotEmpty) {
        return investigadorUserId;
      }

      if (investigadorUserId == propietarioId &&
          investigadorUserId != null &&
          investigadorUserId.isNotEmpty) {
        return investigadorUserId;
      }
    }

    return propietarioId;
  }

  Set<String> _obtenerIdsMiembros(String organizacionId) {
    final ids = <String>{};

    final miembros =
        miembrosPorOrganizacion[organizacionId] ?? <Map<String, dynamic>>[];

    for (final miembro in miembros) {
      final usuarioId = miembro['usuario_id']?.toString().trim();

      if (usuarioId != null && usuarioId.isNotEmpty) {
        ids.add(usuarioId);
      }
    }

    return ids;
  }

  Future<void> _cargarTodosLosMiembros() async {
    if (!mounted) return;

    setState(() {
      cargandoTodosLosMiembros = true;
      errorTodosLosMiembros = null;
    });

    try {
      final organizacionesActuales = organizaciones
          .map((item) => item['id']?.toString())
          .whereType<String>();

      for (final organizacionId in organizacionesActuales) {
        if (organizacionId.isEmpty) {
          continue;
        }

        final resultado = await _apiService.obtenerMiembrosOrganizacion(
          organizacionId,
        );

        final lista = resultado
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        miembrosPorOrganizacion[organizacionId] = lista;
      }

      if (!mounted) return;

      setState(() {
        cargandoTodosLosMiembros = false;
        errorTodosLosMiembros = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoTodosLosMiembros = false;
        errorTodosLosMiembros = e.toString();
      });
    }
  }

  Future<void> _cargarMiembros(String organizacionId) async {
    if (!mounted) return;

    setState(() {
      cargandoMiembros[organizacionId] = true;
    });

    try {
      final resultado = await _apiService.obtenerMiembrosOrganizacion(
        organizacionId,
      );

      final lista = resultado
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        miembrosPorOrganizacion[organizacionId] = lista;
        cargandoMiembros[organizacionId] = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoMiembros[organizacionId] = false;
      });

      _mostrarAviso(
        _mensajeAmigableError(e),
        esError: true,
        detalleTecnico: e.toString(),
      );
    }
  }

  Widget _listaMiembrosOrganizacion(String organizacionId) {
    final miembros =
        miembrosPorOrganizacion[organizacionId] ?? <Map<String, dynamic>>[];

    if (miembros.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borde),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: verdeClaro,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.group_outlined, color: verde, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Sin miembros registrados',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: texto,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Esta organización todavía no tiene miembros.',
                    style: TextStyle(fontSize: 11, color: textoSecundario),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: miembros.map((miembro) {
        final usuarioId = miembro['usuario_id']?.toString().trim();

        final usuario = usuarios.cast<Map<String, dynamic>?>().firstWhere(
          (u) => u?['id']?.toString().trim() == usuarioId,
          orElse: () => null,
        );

        final nombre = usuario?['nombre_completo']?.toString().trim() ?? '';
        final username = usuario?['username']?.toString().trim() ?? '';
        final email = usuario?['email']?.toString().trim() ?? '';
        final rol = usuario?['rol']?.toString().trim() ?? '';

        final activo = miembro['activo'] == true;

        final fechaIngresoTexto =
            miembro['fecha_ingreso']?.toString().trim() ?? '';

        String fechaIngreso = 'Fecha no disponible';

        if (fechaIngresoTexto.isNotEmpty) {
          try {
            final fecha = DateTime.parse(fechaIngresoTexto).toLocal();

            final dia = fecha.day.toString().padLeft(2, '0');
            final mes = fecha.month.toString().padLeft(2, '0');
            final anio = fecha.year.toString();

            fechaIngreso = '$dia/$mes/$anio';
          } catch (_) {
            fechaIngreso = 'Fecha no disponible';
          }
        }

        final nombreMostrar = nombre.isNotEmpty
            ? nombre
            : username.isNotEmpty
            ? '@$username'
            : 'Usuario sin nombre';

        String iniciales = 'U';

        if (nombre.isNotEmpty) {
          final partes = nombre
              .split(' ')
              .where((parte) => parte.trim().isNotEmpty)
              .toList();

          if (partes.length >= 2) {
            iniciales = '${partes.first[0]}${partes.last[0]}'.toUpperCase();
          } else if (partes.isNotEmpty) {
            iniciales = partes.first[0].toUpperCase();
          }
        } else if (username.isNotEmpty) {
          iniciales = username[0].toUpperCase();
        }

        String rolMostrar = rol;

        switch (rol) {
          case 'administrador':
            rolMostrar = 'Administrador';
            break;
          case 'investigador':
            rolMostrar = 'Investigador';
            break;
          case 'tecnico_campo':
            rolMostrar = 'Técnico de campo';
            break;
          case 'productor':
            rolMostrar = 'Productor';
            break;
          case 'visualizador':
            rolMostrar = 'Visualizador';
            break;
          default:
            if (rol.isNotEmpty) {
              rolMostrar = rol.replaceAll('_', ' ');
            } else {
              rolMostrar = 'Sin rol';
            }
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: borde),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.035),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: verdeClaro,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      iniciales,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: verde,
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nombreMostrar,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: texto,
                          ),
                        ),

                        if (username.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(
                                Icons.alternate_email,
                                size: 13,
                                color: textoSecundario,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  username,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: textoSecundario,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Estado
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: activo ? verdeClaro : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          activo ? Icons.check_circle : Icons.cancel_outlined,
                          size: 13,
                          color: activo ? verde : textoSecundario,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          activo ? 'Activo' : 'Inactivo',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: activo ? verde : textoSecundario,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 13),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: fondo,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    if (email.isNotEmpty)
                      Row(
                        children: [
                          const SizedBox(
                            width: 22,
                            child: Icon(
                              Icons.email_outlined,
                              size: 16,
                              color: textoSecundario,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Correo electrónico',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: textoSecundario,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: texto,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                    if (email.isNotEmpty && rol.isNotEmpty)
                      const SizedBox(height: 10),

                    if (rol.isNotEmpty)
                      Row(
                        children: [
                          const SizedBox(
                            width: 22,
                            child: Icon(
                              Icons.badge_outlined,
                              size: 16,
                              color: textoSecundario,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Rol',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: textoSecundario,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: verdeClaro,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      rolMostrar,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: verde,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                    if ((email.isNotEmpty || rol.isNotEmpty))
                      const SizedBox(height: 10),

                    Row(
                      children: [
                        const SizedBox(
                          width: 22,
                          child: Icon(
                            Icons.calendar_today_outlined,
                            size: 15,
                            color: textoSecundario,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Miembro desde',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  color: textoSecundario,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                fechaIngreso,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: texto,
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
            ],
          ),
        );
      }).toList(),
    );
  }

  Future<void> _alternarOrganizacion(Map<String, dynamic> organizacion) async {
    final organizacionId = organizacion['id']?.toString();

    if (organizacionId == null || organizacionId.isEmpty) {
      _mostrarAviso('La organizacion no tiene un ID valido.', esError: true);
      return;
    }

    final estaAbierta = organizacionesExpandidas[organizacionId] ?? false;

    setState(() {
      organizacionesExpandidas[organizacionId] = !estaAbierta;
    });

    if (!estaAbierta) {
      await _cargarMiembros(organizacionId);
    }
  }
}