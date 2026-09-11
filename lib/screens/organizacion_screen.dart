import 'package:flutter/material.dart';
import 'package:agromaiz/models/investigador_model.dart';
import 'package:agromaiz/services/api_service.dart';
import 'package:agromaiz/models/organizacion_model.dart';
import 'dart:math';

class OrganizacionScreen extends StatefulWidget {
  const OrganizacionScreen({super.key});

  @override
  State<OrganizacionScreen> createState() => _OrganizacionScreenState();
}

class _OrganizacionScreenState extends State<OrganizacionScreen> {
  final ApiService _apiService = ApiService();

  List<Map<String, dynamic>> organizaciones = [];
  List<Map<String, dynamic>> investigadores = [];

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
    _cargarInvestigadores();
    _cargarOrganizaciones();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: fondo,
      appBar: AppBar(
        backgroundColor: Colors.white,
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
          .map((item) => Organizacion.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      if (!mounted) return;

      setState(() {
        organizaciones = lista
            .map(
              (organizacion) => {
                'id': organizacion.id,
                'nombre': organizacion.nombre,
                'descripcion': organizacion.descripcion,
                'activo': organizacion.activo,
              },
            )
            .toList();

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
    await Future.wait([_cargarOrganizaciones(), _cargarInvestigadores()]);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Datos actualizados correctamente.')),
    );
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa el nombre y la descripcion de la organizacion.',
          ),
        ),
      );
      return;
    }

    setState(() {
      registrandoOrganizacion = true;
      mostrandoErrorRegistro = false;
    });

    try {
      final organizacion = Organizacion(
        id: '',
        nombre: nombre,
        descripcion: descripcion,
        activo: true,
      );

      await _apiService.crearOrganizacion(organizacion);

      if (!mounted) return;

      await _cargarOrganizaciones();

      nombreOrganizacionController.clear();
      descripcionOrganizacionController.clear();

      setState(() {
        registrandoOrganizacion = false;
        mostrarFormularioOrganizacion = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La organizacion fue registrada correctamente.'),
        ),
      );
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
          const Text(
            'No se pudieron enviar los datos por error con el servidor.',
            style: TextStyle(fontSize: 12, color: textoSecundario, height: 1.4),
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

  void _mostrarErrorTecnico(String error) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Detalle tecnico'),
          content: SingleChildScrollView(
            child: SelectableText(
              error,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El investigador fue registrado correctamente.'),
        ),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa los campos obligatorios para continuar.'),
        ),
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

  Widget _listaOrganizaciones() {
    if (cargandoOrganizaciones) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorOrganizaciones != null) {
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
              'No se pudieron cargar las organizaciones',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: texto,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              errorOrganizaciones!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: textoSecundario),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _cargarOrganizaciones,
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
    final nombre = organizacion['nombre']?.toString() ?? '';
    final descripcion = organizacion['descripcion']?.toString() ?? '';
    final activo = organizacion['activo'] == true;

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
        ],
      ),
    );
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${investigador['nombre_completo']} fue asignado a ${organizacion['nombre']}.',
        ),
      ),
    );
  }
}
