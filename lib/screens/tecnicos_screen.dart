import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import 'package:Agromaiz/models/tecnico_model.dart';
import 'package:Agromaiz/models/tecnico-productor_model.dart';
import 'package:Agromaiz/models/asignaciones_tecnico_model.dart';
import 'package:Agromaiz/widgets/error_servidor_widget.dart';

class TecnicosScreen extends StatefulWidget {
  final String rolUsuario;

  const TecnicosScreen({super.key, required this.rolUsuario});

  @override
  State<TecnicosScreen> createState() => _TecnicosScreenState();
}

class _TecnicosScreenState extends State<TecnicosScreen> {
  static const verdeCultivo = Color(0xFF356B4F);
  static const tierra = Color(0xFFF4EFE4);
  static const doradoMaiz = Color(0xFFD4A73A);
  static const textoPrincipal = Color(0xFF26332C);
  static const textoSecundario = Color(0xFF68736C);
  static const borde = Color(0xFFD7DED8);
  static const verdeSuave = Color(0xFFE8F0EA);

  final ApiService _apiService = ApiService();

  final PageController _pageController = PageController();

  List<Map<String, dynamic>> tecnicos = [];
  List<Map<String, dynamic>> productores = [];

  final _formKey = GlobalKey<FormState>();

  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nombreCompletoController = TextEditingController();
  final _institucionController = TextEditingController();
  final _especialidadController = TextEditingController();
  final _notasController = TextEditingController();

  bool _enviandoTecnico = false;
  bool _ocultarPassword = true;

  bool cargandoTecnicos = false;
  bool cargandoProductores = false;

  String? errorTecnicos;
  String? errorProductores;
  String? errorRegistroTecnico;

  int _paginaActual = 0;

  List<AsignacionTecnicoProductor> asignaciones = [];

  bool cargandoAsignaciones = false;
  String? errorAsignaciones;

  @override
  void initState() {
    super.initState();

    _cargarTecnicos();
    _cargarProductores();
    _cargarAsignaciones();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nombreCompletoController.dispose();
    _institucionController.dispose();
    _especialidadController.dispose();
    _notasController.dispose();
    super.dispose();
  }

  Future<void> _cargarTecnicos() async {
    if (!mounted) return;

    setState(() {
      cargandoTecnicos = true;
      errorTecnicos = null;
    });

    try {
      final resultado = await _apiService.obtenerTecnicos();

      final lista = resultado
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        tecnicos = lista;
        cargandoTecnicos = false;
      });
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoTecnicos = false;
        errorTecnicos = e.toString();
      });
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoTecnicos = false;
        errorTecnicos = e.toString();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoTecnicos = false;
        errorTecnicos = 'Error inesperado: $e';
      });
    }
  }

  Future<void> _cargarProductores() async {
    if (!mounted) return;

    setState(() {
      cargandoProductores = true;
      errorProductores = null;
    });

    try {
      final resultado = await _apiService.obtenerProductores();

      if (resultado is! List) {
        throw Exception('El servidor no devolvio una lista de productores.');
      }

      final lista = resultado
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        productores = lista;
        cargandoProductores = false;
      });
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoProductores = false;
        errorProductores = e.toString();
      });
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoProductores = false;
        errorProductores = e.toString();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoProductores = false;
        errorProductores = 'Error inesperado: $e';
      });
    }
  }

  Future<void> _cargarAsignaciones() async {
    setState(() {
      cargandoAsignaciones = true;
      errorAsignaciones = null;
    });

    try {
      final resultado = await _apiService.obtenerAsignacionesTecnicoProductor();

      if (!mounted) return;

      setState(() {
        asignaciones = resultado;
      });
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      setState(() {
        errorAsignaciones = e.toString();
      });
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      setState(() {
        errorAsignaciones = e.toString();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorAsignaciones = 'Ocurrio un error al obtener las asignaciones.';
      });
    } finally {
      if (mounted) {
        setState(() {
          cargandoAsignaciones = false;
        });
      }
    }
  }

  Future<void> _crearTecnico() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _enviandoTecnico = true;
      errorRegistroTecnico = null;
    });

    try {
      final tecnico = Tecnico(
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        nombreCompleto: _nombreCompletoController.text.trim(),
        institucion: _institucionController.text.trim(),
        especialidad: _especialidadController.text.trim(),
        notas: _notasController.text.trim(),
      );

      await _apiService.crearTecnico(tecnico);

      if (!mounted) return;

      Navigator.of(context).pop();

      _limpiarFormularioTecnico();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tecnico creado correctamente.')),
      );

      await _cargarTecnicos();
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      setState(() {
        errorRegistroTecnico = e.toString();
      });
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      setState(() {
        errorRegistroTecnico = e.toString();
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ocurrio un error inesperado: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _enviandoTecnico = false;
        });
      }
    }
  }

  void _abrirFormularioTecnico() {
    _limpiarFormularioTecnico();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              insetPadding: const EdgeInsets.all(20),
              child: SingleChildScrollView(
                child: _formularioTecnico(setDialogState),
              ),
            );
          },
        );
      },
    );
  }

  Widget _formularioTecnico(StateSetter setDialogState) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Crear tecnico',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: _enviandoTecnico
                      ? null
                      : () {
                          _limpiarFormularioTecnico();
                          Navigator.pop(context);
                        },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            const SizedBox(height: 8),

            const Text(
              'Registra un nuevo tecnico en el sistema.',
              style: TextStyle(fontSize: 14),
            ),

            const SizedBox(height: 24),
            if (errorRegistroTecnico != null) ...[
              ErrorServidorWidget(
                titulo: 'No se pudo registrar el tecnico',
                mensaje:
                    'No se pudieron enviar los datos por un error con el servidor.',
                errorTecnico: errorRegistroTecnico!,
                onReintentar: _crearTecnico,
              ),
              const SizedBox(height: 24),
            ],

            const Text(
              'Datos personales',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            _campoTecnico(
              label: 'Nombre completo',
              controller: _nombreCompletoController,
            ),

            const SizedBox(height: 16),

            _campoTecnico(
              label: 'Institucion',
              controller: _institucionController,
            ),

            const SizedBox(height: 16),

            _campoTecnico(
              label: 'Especialidad',
              controller: _especialidadController,
            ),

            const SizedBox(height: 16),

            _campoTecnico(
              label: 'Notas',
              controller: _notasController,
              obligatorio: false,
            ),

            const SizedBox(height: 28),

            const Text(
              'Datos de acceso',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            _campoTecnico(
              label: 'Nombre de usuario',
              controller: _usernameController,
            ),

            const SizedBox(height: 16),

            _campoTecnico(
              label: 'Correo electronico',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
            ),

            const SizedBox(height: 16),

            _campoTecnico(
              label: 'Contraseña',
              controller: _passwordController,
              obscureText: _ocultarPassword,
              suffixIcon: IconButton(
                tooltip: _ocultarPassword
                    ? 'Mostrar contraseña'
                    : 'Ocultar contraseña',
                icon: Icon(
                  _ocultarPassword ? Icons.visibility_off : Icons.visibility,
                  color: verdeCultivo,
                ),
                onPressed: _enviandoTecnico
                    ? null
                    : () {
                        setDialogState(() {
                          _ocultarPassword = !_ocultarPassword;
                        });
                      },
              ),
            ),

            const SizedBox(height: 28),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _enviandoTecnico
                        ? null
                        : () {
                            _limpiarFormularioTecnico();
                            Navigator.pop(context);
                          },
                    child: const Text('Cancelar'),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _enviandoTecnico ? null : _crearTecnico,
                    icon: _enviandoTecnico
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.person_add_alt_1),
                    label: Text(
                      _enviandoTecnico ? 'Creando...' : 'Crear tecnico',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _abrirDialogoAsignacion(Map<String, dynamic> tecnico) async {
    final resultado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return DialogoAsignacionProductor(
          tecnico: tecnico,
          productores: productores,
          apiService: _apiService,
        );
      },
    );

    if (resultado == true && mounted) {
      await _cargarAsignaciones();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Productor asignado correctamente.')),
      );
    }
  }

  Widget _datoTarjeta(IconData icono, String texto) {
    return Row(
      children: [
        Icon(icono, size: 18, color: textoSecundario),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            texto.isEmpty ? 'No disponible' : texto,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.spaceMono(fontSize: 9, color: textoSecundario),
          ),
        ),
      ],
    );
  }

  String _nombreTecnico(Map<String, dynamic> tecnico) {
    final nombreCompleto = tecnico['nombre_completo']?.toString().trim();

    if (nombreCompleto != null && nombreCompleto.isNotEmpty) {
      return nombreCompleto;
    }

    final nombres = tecnico['nombres']?.toString().trim() ?? '';

    final apellidoPaterno =
        tecnico['apellido_paterno']?.toString().trim() ?? '';

    final apellidoMaterno =
        tecnico['apellido_materno']?.toString().trim() ?? '';

    final nombre = [
      nombres,
      apellidoPaterno,
      apellidoMaterno,
    ].where((texto) => texto.isNotEmpty).join(' ');

    if (nombre.isNotEmpty) {
      return nombre;
    }

    final username = tecnico['username']?.toString().trim();

    if (username != null && username.isNotEmpty) {
      return username;
    }

    return 'Tecnico sin nombre';
  }

  String _nombreProductorPorId(String productorId) {
    final productor = productores.cast<Map<String, dynamic>?>().firstWhere(
      (item) => item?['id']?.toString() == productorId,
      orElse: () => null,
    );

    if (productor == null) {
      return 'Productor no encontrado';
    }

    final nombres = productor['nombres']?.toString().trim() ?? '';
    final apellidoPaterno =
        productor['apellido_paterno']?.toString().trim() ?? '';
    final apellidoMaterno =
        productor['apellido_materno']?.toString().trim() ?? '';

    final nombreCompleto = [
      nombres,
      apellidoPaterno,
      apellidoMaterno,
    ].where((dato) => dato.isNotEmpty).join(' ');

    return nombreCompleto.isEmpty ? 'Productor sin nombre' : nombreCompleto;
  }

  String _nombreTecnicoPorId(String tecnicoId) {
    final tecnico = tecnicos.cast<Map<String, dynamic>?>().firstWhere(
      (item) => item?['id']?.toString() == tecnicoId,
      orElse: () => null,
    );

    if (tecnico == null) {
      return 'Tecnico no encontrado';
    }

    return _nombreTecnico(tecnico);
  }

  Widget _tarjetaTecnico(Map<String, dynamic> tecnico) {
    final nombre = _nombreTecnico(tecnico);

    final username = tecnico['username']?.toString() ?? '';

    final correo =
        tecnico['email']?.toString() ??
        tecnico['correo_electronico']?.toString() ??
        '';

    final telefono = tecnico['telefono']?.toString() ?? '';

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borde),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: verdeSuave,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.engineering_outlined,
                    color: verdeCultivo,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceMono(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: textoPrincipal,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            if (username.isNotEmpty)
              _datoTarjeta(Icons.account_circle_outlined, username),

            if (username.isNotEmpty && correo.isNotEmpty)
              const SizedBox(height: 10),

            if (correo.isNotEmpty) _datoTarjeta(Icons.email_outlined, correo),

            if ((username.isNotEmpty || correo.isNotEmpty) &&
                telefono.isNotEmpty)
              const SizedBox(height: 10),

            if (telefono.isNotEmpty)
              _datoTarjeta(Icons.phone_outlined, telefono),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () {
                  _abrirDialogoAsignacion(tecnico);
                },
                icon: const Icon(Icons.link, size: 19),
                label: Text(
                  'Asignar productor',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: doradoMaiz,
                  foregroundColor: textoPrincipal,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contenidoTecnicos() {
    if (cargandoTecnicos) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorTecnicos != null) {
      return ErrorServidorWidget(
        titulo: 'No se pudieron obtener los tecnicos',
        mensaje:
            'No se pudieron obtener los tecnicos por un error con el servidor.',
        errorTecnico: errorTecnicos!,
        onReintentar: _cargarTecnicos,
      );
    }

    if (tecnicos.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Column(
            children: [
              Icon(Icons.engineering_outlined, size: 48),
              SizedBox(height: 12),
              Text(
                'No hay tecnicos',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'No se encontraron tecnicos registrados.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(children: tecnicos.map(_tarjetaTecnico).toList());
  }

  Widget _campoTecnico({
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool obligatorio = true,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.spaceMono(fontSize: 10, color: textoSecundario),
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffixIcon,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: verdeCultivo, width: 1.5),
        ),
      ),
      validator: obligatorio
          ? (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Este campo es obligatorio';
              }

              return null;
            }
          : null,
    );
  }

  Widget _contenidoSegundaTabla() {
    if (cargandoAsignaciones) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorAsignaciones != null) {
      return ErrorServidorWidget(
        titulo: 'No se pudieron obtener las asignaciones',
        mensaje:
            'No se pudieron obtener las asignaciones por un error con el servidor.',
        errorTecnico: errorAsignaciones!,
        onReintentar: _cargarAsignaciones,
      );
    }

    if (asignaciones.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay asignaciones registradas.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: asignaciones.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final asignacion = asignaciones[index];

        return _tarjetaAsignacion(asignacion);
      },
    );
  }

  Widget _tarjetaAsignacion(AsignacionTecnicoProductor asignacion) {
    final nombreTecnico = _nombreTecnicoPorId(asignacion.tecnicoCampoId);
    final nombreProductor = _nombreProductorPorId(asignacion.productorId);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: borde),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: verdeSuave,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.assignment_ind_outlined,
                    color: verdeCultivo,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Asignacion de productor',
                        style: GoogleFonts.spaceMono(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: textoSecundario,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        asignacion.estado,
                        style: GoogleFonts.spaceMono(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: asignacion.estado.toLowerCase() == 'activo'
                              ? verdeCultivo
                              : textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: verdeSuave,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.engineering_outlined,
                    color: verdeCultivo,
                    size: 21,
                  ),
                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tecnico de campo',
                          style: GoogleFonts.spaceMono(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: textoSecundario,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          nombreTecnico,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: textoPrincipal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borde),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.agriculture_outlined,
                    color: doradoMaiz,
                    size: 21,
                  ),
                  const SizedBox(width: 10),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Productor asignado',
                          style: GoogleFonts.spaceMono(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: textoSecundario,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          nombreProductor,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: textoPrincipal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            _datoAsignacion(
              'Fecha de asignacion',
              _formatearFecha(asignacion.fechaAsignacion),
            ),

            if (asignacion.fechaFinalizacion != null)
              _datoAsignacion(
                'Fecha de finalizacion',
                _formatearFecha(asignacion.fechaFinalizacion),
              ),

            if (asignacion.notas.isNotEmpty)
              _datoAsignacion('Notas', asignacion.notas),

            if (asignacion.motivoFinalizacion.isNotEmpty)
              _datoAsignacion(
                'Motivo de finalizacion',
                asignacion.motivoFinalizacion,
              ),

            const Divider(height: 20),

            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                'Informacion del sistema',
                style: GoogleFonts.spaceMono(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: textoSecundario,
                ),
              ),
              leading: const Icon(
                Icons.info_outline,
                size: 19,
                color: textoSecundario,
              ),
              children: [
                _datoAsignacion('ID asignacion', asignacion.id),
                _datoAsignacion('ID tecnico', asignacion.tecnicoCampoId),
                _datoAsignacion('ID productor', asignacion.productorId),
                _datoAsignacion(
                  'Asignado por',
                  asignacion.asignadoPorUsuarioId,
                ),
                _datoAsignacion(
                  'Finalizado por',
                  asignacion.finalizadoPorUsuarioId,
                ),
                _datoAsignacion(
                  'Creado en',
                  _formatearFecha(asignacion.creadoEn),
                ),
                _datoAsignacion(
                  'Actualizado en',
                  _formatearFecha(asignacion.actualizadoEn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _datoAsignacion(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: GoogleFonts.spaceMono(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: textoSecundario,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            valor.isEmpty ? 'Sin informacion' : valor,
            style: GoogleFonts.spaceMono(fontSize: 10, color: textoPrincipal),
          ),
        ],
      ),
    );
  }

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) {
      return 'Sin informacion';
    }

    final local = fecha.toLocal();

    final dia = local.day.toString().padLeft(2, '0');
    final mes = local.month.toString().padLeft(2, '0');
    final anio = local.year.toString();

    final hora = local.hour.toString().padLeft(2, '0');
    final minuto = local.minute.toString().padLeft(2, '0');

    return '$dia/$mes/$anio $hora:$minuto';
  }

  Widget _selectorTablas() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borde),
      ),
      child: Row(
        children: [
          Expanded(
            child: _botonSeccion(
              activo: _paginaActual == 0,
              icono: Icons.engineering_outlined,
              texto: 'Tecnicos',
              onPressed: () {
                _pageController.animateToPage(
                  0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _botonSeccion(
              activo: _paginaActual == 1,
              icono: Icons.assignment_outlined,
              texto: 'Asignaciones',
              onPressed: () {
                _pageController.animateToPage(
                  1,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _botonSeccion({
    required bool activo,
    required IconData icono,
    required String texto,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 42,
      child: ElevatedButton.icon(
        onPressed: activo ? null : onPressed,
        icon: Icon(icono, size: 18),
        label: Text(
          texto,
          style: GoogleFonts.spaceMono(
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: activo ? verdeCultivo : Colors.white,
          foregroundColor: activo ? Colors.white : textoSecundario,
          disabledBackgroundColor: verdeCultivo,
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  void _limpiarFormularioTecnico() {
    _usernameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _nombreCompletoController.clear();
    _institucionController.clear();
    _especialidadController.clear();
    _notasController.clear();

    _ocultarPassword = true;
  }

  @override
  Widget build(BuildContext context) {
    final bool mostrarTecnicos = _paginaActual == 0;

    return Scaffold(
      backgroundColor: tierra,
      appBar: AppBar(
        backgroundColor: tierra,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Tecnicos',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 24,
            color: textoPrincipal,
          ),
        ),
        iconTheme: const IconThemeData(color: textoPrincipal),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: verdeCultivo,
          onRefresh: mostrarTecnicos ? _cargarTecnicos : _cargarAsignaciones,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Gestion de Tecnicos',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 30,
                  color: textoPrincipal,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                mostrarTecnicos
                    ? 'Consulta los tecnicos registrados y asignales productores.'
                    : 'Consulta las asignaciones realizadas entre tecnicos y productores.',
                style: GoogleFonts.spaceMono(
                  fontSize: 9,
                  color: textoSecundario,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _abrirFormularioTecnico,
                  icon: const Icon(Icons.person_add_alt_1, size: 20),
                  label: Text(
                    'Crear nuevo tecnico',
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeCultivo,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(16),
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
                      decoration: const BoxDecoration(
                        color: verdeSuave,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.engineering_outlined,
                        color: verdeCultivo,
                        size: 23,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mostrarTecnicos
                                ? 'Tecnicos registrados'
                                : 'Asignaciones',
                            style: GoogleFonts.spaceMono(
                              fontSize: 9,
                              color: textoSecundario,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            mostrarTecnicos
                                ? '${tecnicos.length}'
                                : '${asignaciones.length}',
                            style: GoogleFonts.dmSerifDisplay(
                              fontSize: 25,
                              color: textoPrincipal,
                            ),
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      onPressed: mostrarTecnicos
                          ? (cargandoTecnicos ? null : _cargarTecnicos)
                          : (cargandoAsignaciones ? null : _cargarAsignaciones),
                      icon: const Icon(Icons.refresh, color: verdeCultivo),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              _selectorTablas(),

              const SizedBox(height: 20),

              SizedBox(
                height: 500,
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (pagina) {
                    if (!mounted) return;

                    setState(() {
                      _paginaActual = pagina;
                    });
                  },
                  children: [
                    SingleChildScrollView(child: _contenidoTecnicos()),
                    SingleChildScrollView(child: _contenidoSegundaTabla()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DialogoAsignacionProductor extends StatefulWidget {
  final Map<String, dynamic> tecnico;
  final List<Map<String, dynamic>> productores;
  final ApiService apiService;

  const DialogoAsignacionProductor({
    super.key,
    required this.tecnico,
    required this.productores,
    required this.apiService,
  });

  @override
  State<DialogoAsignacionProductor> createState() =>
      _DialogoAsignacionProductorState();
}

class _DialogoAsignacionProductorState
    extends State<DialogoAsignacionProductor> {
  String? productorSeleccionado;
  String estadoSeleccionado = 'activo';

  final TextEditingController notasController = TextEditingController();

  bool enviando = false;

  @override
  void dispose() {
    notasController.dispose();
    super.dispose();
  }

  String _nombreTecnico() {
    final nombreCompleto = widget.tecnico['nombre_completo']?.toString().trim();

    if (nombreCompleto != null && nombreCompleto.isNotEmpty) {
      return nombreCompleto;
    }

    final nombres = widget.tecnico['nombres']?.toString().trim() ?? '';

    final apellidoPaterno =
        widget.tecnico['apellido_paterno']?.toString().trim() ?? '';

    final apellidoMaterno =
        widget.tecnico['apellido_materno']?.toString().trim() ?? '';

    final nombre = [
      nombres,
      apellidoPaterno,
      apellidoMaterno,
    ].where((e) => e.isNotEmpty).join(' ');

    return nombre.isEmpty ? 'Tecnico' : nombre;
  }

  String _nombreProductor(Map<String, dynamic> productor) {
    final nombre =
        [
              productor['nombres'],
              productor['apellido_paterno'],
              productor['apellido_materno'],
            ]
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .join(' ');

    return nombre.isEmpty ? 'Productor sin nombre' : nombre;
  }

  Future<void> _asignar() async {
    if (productorSeleccionado == null || productorSeleccionado!.isEmpty) {
      _mostrarMensaje('Seleccione un productor.');
      return;
    }

    final tecnicoId = widget.tecnico['id']?.toString();

    if (tecnicoId == null || tecnicoId.isEmpty) {
      _mostrarMensaje('No se pudo obtener el ID del técnico.');
      return;
    }

    setState(() {
      enviando = true;
    });

    try {
      final asignacion = TecnicoProductorModel(
        tecnicoCampoId: tecnicoId,
        productorId: productorSeleccionado!,
        estado: estadoSeleccionado,
        notas: notasController.text.trim(),
      );

      await widget.apiService.asignarTecnicoProductor(asignacion);

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } on ServidorNoDisponibleException catch (e) {
      _error(e.toString());
    } on ErrorServidorException catch (e) {
      _error(e.toString());
    } catch (e) {
      _error('Error inesperado: $e');
    }
  }

  void _error(String mensaje) {
    if (!mounted) return;

    setState(() {
      enviando = false;
    });

    _mostrarMensaje(mensaje);
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Asignar productor'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tecnico',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.engineering_outlined),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _nombreTecnico(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              const Text(
                'Productor',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                value: productorSeleccionado,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.agriculture_outlined),
                  hintText: 'Seleccione un productor',
                ),
                items: widget.productores
                    .map((productor) {
                      final id = productor['id']?.toString();

                      if (id == null || id.isEmpty) {
                        return null;
                      }

                      return DropdownMenuItem<String>(
                        value: id,
                        child: Text(
                          _nombreProductor(productor),
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    })
                    .whereType<DropdownMenuItem<String>>()
                    .toList(),
                onChanged: enviando
                    ? null
                    : (value) {
                        setState(() {
                          productorSeleccionado = value;
                        });
                      },
              ),

              const SizedBox(height: 20),

              const Text(
                'Estado',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              DropdownButtonFormField<String>(
                value: estadoSeleccionado,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.toggle_on),
                ),
                items: const [
                  DropdownMenuItem(value: 'activo', child: Text('Activo')),
                  DropdownMenuItem(value: 'inactivo', child: Text('Inactivo')),
                ],
                onChanged: enviando
                    ? null
                    : (value) {
                        if (value == null) {
                          return;
                        }

                        setState(() {
                          estadoSeleccionado = value;
                        });
                      },
              ),

              const SizedBox(height: 20),

              const Text(
                'Notas',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: notasController,
                enabled: !enviando,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Notas de la asignacion...',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: enviando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton.icon(
          onPressed: enviando || productorSeleccionado == null
              ? null
              : _asignar,
          icon: enviando
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.link),
          label: Text(enviando ? 'Asignando...' : 'Asignar'),
        ),
      ],
    );
  }
}