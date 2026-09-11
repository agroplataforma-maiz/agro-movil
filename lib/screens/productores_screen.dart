import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:agromaiz/models/tecnico-productor_model.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agromaiz/widgets/error_servidor_widget.dart';
import 'package:agromaiz/models/productor_model.dart';

class ProductoresScreen extends StatefulWidget {
  final String rolUsuario;

  const ProductoresScreen({super.key, required this.rolUsuario});

  @override
  State<ProductoresScreen> createState() => _ProductoresScreenState();
}

class _ProductoresScreenState extends State<ProductoresScreen> {
  bool get esTecnicoCampo => widget.rolUsuario == 'tecnico_campo';

  static const verdeCultivo = Color(0xFF356B4F);
  static const tierra = Color(0xFFF4EFE4);
  static const doradoMaiz = Color(0xFFD4A73A);
  static const textoPrincipal = Color(0xFF26332C);
  static const textoSecundario = Color(0xFF68736C);
  static const borde = Color(0xFFD7DED8);
  static const fondoInput = Color(0xFFF8FAF8);
  static const verdeSuave = Color(0xFFE8F0EA);

  final ApiService _apiService = ApiService();

  final _nombreProductorController = TextEditingController();
  final _apellidoPaternoProductorController = TextEditingController();
  final _apellidoMaternoProductorController = TextEditingController();
  final _fechaNacimientoProductorController = TextEditingController();
  final _aniosExperienciaProductorController = TextEditingController();
  final _telefonoProductorController = TextEditingController();
  final _correoProductorController = TextEditingController();
  final _tipoProductorIdController = TextEditingController();
  final _comunidadIdController = TextEditingController();
  final _municipioIdController = TextEditingController();
  final _localidadIdController = TextEditingController();
  final _ubicacionIdController = TextEditingController();

  List<Map<String, dynamic>> usuarios = [];
  List<Map<String, dynamic>> productores = [];
  List<Map<String, dynamic>> tecnicos = [];

  bool cargandoUsuarios = false;
  bool cargandoProductores = false;
  bool cargandoTecnicos = false;

  bool _registrandoProductor = false;

  String? errorUsuarios;
  String? errorProductores;
  String? errorTecnicos;

  String _generoProductor = 'masculino';
  String _estadoCivilProductor = 'soltero';

  int _paginaActual = 0;

  @override
  void initState() {
    super.initState();

    _cargarUsuarios();
    _cargarProductores();
    _cargarTecnicos();
  }

  @override
  void dispose() {
    _nombreProductorController.dispose();
    _apellidoPaternoProductorController.dispose();
    _apellidoMaternoProductorController.dispose();
    _fechaNacimientoProductorController.dispose();
    _aniosExperienciaProductorController.dispose();
    _telefonoProductorController.dispose();
    _correoProductorController.dispose();
    _tipoProductorIdController.dispose();
    _comunidadIdController.dispose();
    _municipioIdController.dispose();
    _localidadIdController.dispose();
    _ubicacionIdController.dispose();

    super.dispose();
  }

  Future<void> _cargarUsuarios() async {
    if (!mounted) return;

    setState(() {
      cargandoUsuarios = true;
      errorUsuarios = null;
    });

    try {
      final resultado = await _apiService.obtenerVisualizadores();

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
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoUsuarios = false;
        errorUsuarios = e.mensaje;
      });
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoUsuarios = false;
        errorUsuarios = e.mensaje;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoUsuarios = false;
        errorUsuarios = e.toString();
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
        errorProductores = e.mensaje;
      });
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoProductores = false;
        errorProductores = e.mensaje;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoProductores = false;
        errorProductores = e.toString();
      });
    }
  }

  Future<void> _cargarTecnicos() async {
    if (!mounted) return;

    setState(() {
      cargandoTecnicos = true;
      errorTecnicos = null;
    });

    try {
      final resultado = await _apiService.obtenerTecnicos();

      if (!mounted) return;

      setState(() {
        tecnicos = resultado;
        cargandoTecnicos = false;
      });
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoTecnicos = false;
        errorTecnicos = e.mensaje;
      });
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoTecnicos = false;
        errorTecnicos = e.mensaje;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoTecnicos = false;
        errorTecnicos = e.toString();
      });
    }
  }

  Future<void> _abrirDialogoAsignacion(Map<String, dynamic> productor) async {
    if (cargandoTecnicos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Los tecnicos aun se estan cargando.')),
      );
      return;
    }

    if (errorTecnicos != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron obtener los tecnicos.')),
      );
      return;
    }

    if (tecnicos.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay tecnicos disponibles para asignar.'),
        ),
      );
      return;
    }

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return DialogoAsignacion(
          productores: productores,
          tecnicos: tecnicos,
          productorInicialId: productor['id']?.toString(),
          apiService: _apiService,
        );
      },
    );
  }

  void _abrirFormularioRegistroProductor() {
    _limpiarFormularioProductor();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          insetPadding: const EdgeInsets.all(20),
          child: SingleChildScrollView(child: _formularioRegistroProductor()),
        );
      },
    );
  }

  Widget _formularioRegistroProductor() {
    return StatefulBuilder(
      builder: (context, setDialogState) {
        return Container(
          width: 650,
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Registrar productor',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Completa la informacion del nuevo productor.',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              const Text(
                'Datos personales',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _campoTextoProductor(
                'Nombres',
                _nombreProductorController,
                requerido: true,
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Apellido paterno',
                _apellidoPaternoProductorController,
                requerido: true,
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Apellido materno',
                _apellidoMaternoProductorController,
                requerido: true,
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Fecha de nacimiento',
                _fechaNacimientoProductorController,
                requerido: true,
                hint: 'AAAA-MM-DD',
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _generoProductor,
                      decoration: const InputDecoration(
                        labelText: 'Genero',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'masculino',
                          child: Text('Masculino'),
                        ),
                        DropdownMenuItem(
                          value: 'femenino',
                          child: Text('Femenino'),
                        ),
                        DropdownMenuItem(value: 'otro', child: Text('Otro')),
                      ],
                      onChanged: _registrandoProductor
                          ? null
                          : (value) {
                              if (value == null) return;

                              setDialogState(() {
                                _generoProductor = value;
                              });
                            },
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _estadoCivilProductor,
                      decoration: const InputDecoration(
                        labelText: 'Estado civil',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'soltero',
                          child: Text('Soltero'),
                        ),
                        DropdownMenuItem(
                          value: 'casado',
                          child: Text('Casado'),
                        ),
                        DropdownMenuItem(
                          value: 'divorciado',
                          child: Text('Divorciado'),
                        ),
                        DropdownMenuItem(value: 'viudo', child: Text('Viudo')),
                        DropdownMenuItem(
                          value: 'union_libre',
                          child: Text('Union libre'),
                        ),
                      ],
                      onChanged: _registrandoProductor
                          ? null
                          : (value) {
                              if (value == null) return;

                              setDialogState(() {
                                _estadoCivilProductor = value;
                              });
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Años de experiencia',
                _aniosExperienciaProductorController,
                requerido: true,
                teclado: TextInputType.number,
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Telefono',
                _telefonoProductorController,
                requerido: true,
                teclado: TextInputType.phone,
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Correo electronico',
                _correoProductorController,
                requerido: true,
                teclado: TextInputType.emailAddress,
              ),
              const SizedBox(height: 28),
              const Text(
                'Informacion del productor',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _campoTextoProductor(
                'Tipo de productor ID',
                _tipoProductorIdController,
                requerido: true,
                teclado: TextInputType.number,
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Municipio ID',
                _municipioIdController,
                requerido: true,
                teclado: TextInputType.number,
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Comunidad ID',
                _comunidadIdController,
                hint: 'Opcional',
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Localidad ID',
                _localidadIdController,
                hint: 'Opcional',
              ),
              const SizedBox(height: 14),
              _campoTextoProductor(
                'Ubicacion ID',
                _ubicacionIdController,
                hint: 'Opcional',
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _registrandoProductor
                          ? null
                          : () {
                              Navigator.pop(context);
                            },
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _registrandoProductor
                          ? null
                          : () async {
                              await _registrarProductor(setDialogState);
                            },
                      icon: _registrandoProductor
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.person_add_alt_1),
                      label: Text(
                        _registrandoProductor
                            ? 'Registrando...'
                            : 'Registrar',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _campoTextoProductor(
    String label,
    TextEditingController controller, {
    bool requerido = false,
    String? hint,
    TextInputType? teclado,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: teclado,
      decoration: InputDecoration(
        labelText: requerido ? '$label *' : label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
      validator: requerido
          ? (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Este campo es obligatorio';
              }

              return null;
            }
          : null,
    );
  }

  Future<void> _registrarProductor(StateSetter setDialogState) async {
    final nombres = _nombreProductorController.text.trim();
    final apellidoPaterno = _apellidoPaternoProductorController.text.trim();
    final apellidoMaterno = _apellidoMaternoProductorController.text.trim();
    final fechaNacimiento = _fechaNacimientoProductorController.text.trim();
    final experiencia = _aniosExperienciaProductorController.text.trim();
    final telefono = _telefonoProductorController.text.trim();
    final correo = _correoProductorController.text.trim();
    final tipoProductor = _tipoProductorIdController.text.trim();
    final municipio = _municipioIdController.text.trim();

    if (nombres.isEmpty ||
        apellidoPaterno.isEmpty ||
        apellidoMaterno.isEmpty ||
        fechaNacimiento.isEmpty ||
        experiencia.isEmpty ||
        telefono.isEmpty ||
        correo.isEmpty ||
        tipoProductor.isEmpty ||
        municipio.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Completa todos los campos obligatorios.'),
        ),
      );
      return;
    }

    final aniosExperiencia = int.tryParse(experiencia);
    final tipoProductorId = int.tryParse(tipoProductor);
    final municipioId = int.tryParse(municipio);

    if (aniosExperiencia == null ||
        tipoProductorId == null ||
        municipioId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Los campos numericos no tienen un valor valido.'),
        ),
      );
      return;
    }

    setDialogState(() {
      _registrandoProductor = true;
    });

    try {
      final productor = Productor(
        nombres: nombres,
        apellidoPaterno: apellidoPaterno,
        apellidoMaterno: apellidoMaterno,
        fechaNacimiento: fechaNacimiento,
        genero: _generoProductor,
        estadoCivil: _estadoCivilProductor,
        aniosExperiencia: aniosExperiencia,
        telefono: telefono,
        correoElectronico: correo,
        tipoProductorId: tipoProductorId,
        comunidadId: _comunidadIdController.text.trim().isEmpty
            ? null
            : _comunidadIdController.text.trim(),
        municipioId: municipioId,
        localidadId: _localidadIdController.text.trim().isEmpty
            ? null
            : int.tryParse(_localidadIdController.text.trim()),
        ubicacionId: _ubicacionIdController.text.trim().isEmpty
            ? null
            : _ubicacionIdController.text.trim(),
        userId: null,
        username: null,
        password: null,
      );

      await _apiService.crearProductor(productor);

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Productor registrado correctamente.')),
      );

      await _cargarProductores();
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al registrar productor: $e')),
      );
    } finally {
      if (mounted) {
        setDialogState(() {
          _registrandoProductor = false;
        });
      }
    }
  }

  void _limpiarFormularioProductor() {
    _nombreProductorController.clear();
    _apellidoPaternoProductorController.clear();
    _apellidoMaternoProductorController.clear();
    _fechaNacimientoProductorController.clear();
    _aniosExperienciaProductorController.clear();
    _telefonoProductorController.clear();
    _correoProductorController.clear();
    _tipoProductorIdController.clear();
    _comunidadIdController.clear();
    _municipioIdController.clear();
    _localidadIdController.clear();
    _ubicacionIdController.clear();

    _generoProductor = 'masculino';
    _estadoCivilProductor = 'soltero';
  }

  Widget _tarjetaUsuario(Map<String, dynamic> usuario) {
    final nombreCompleto = usuario['nombre_completo']?.toString() ?? '';
    final username = usuario['username']?.toString() ?? '';
    final correo = usuario['email']?.toString() ?? '';
    final rol = usuario['rol']?.toString() ?? '';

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
                    Icons.person_outline,
                    color: verdeCultivo,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nombreCompleto.isEmpty
                            ? 'Usuario sin nombre'
                            : nombreCompleto,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.spaceMono(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: textoPrincipal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rol.isEmpty ? 'Sin rol' : rol,
                        style: GoogleFonts.spaceMono(
                          fontSize: 9,
                          color: doradoMaiz,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _datoTarjeta(Icons.account_circle_outlined, username),
            const SizedBox(height: 10),
            _datoTarjeta(Icons.email_outlined, correo),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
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

  Widget _tarjetaProductor(Map<String, dynamic> productor) {
    final nombres = productor['nombres']?.toString() ?? '';
    final apellidoPaterno = productor['apellido_paterno']?.toString() ?? '';
    final apellidoMaterno = productor['apellido_materno']?.toString() ?? '';
    final telefono = productor['telefono']?.toString() ?? '';
    final correo = productor['correo_electronico']?.toString() ?? '';

    final nombreCompleto = [
      nombres,
      apellidoPaterno,
      apellidoMaterno,
    ].where((texto) => texto.trim().isNotEmpty).join(' ');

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
                    Icons.agriculture_outlined,
                    color: verdeCultivo,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    nombreCompleto.isEmpty
                        ? 'Productor sin nombre'
                        : nombreCompleto,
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
            if (telefono.isNotEmpty)
              _datoTarjeta(Icons.phone_outlined, telefono),
            if (telefono.isNotEmpty && correo.isNotEmpty)
              const SizedBox(height: 10),
            if (correo.isNotEmpty) _datoTarjeta(Icons.email_outlined, correo),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () {
                  _abrirDialogoAsignacion(productor);
                },
                icon: const Icon(Icons.link, size: 19),
                label: Text(
                  'Asignar tecnico',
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

  Widget _contenidoUsuarios() {
    if (cargandoUsuarios) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorUsuarios != null) {
      return ErrorServidorWidget(
        titulo: 'No se pudieron obtener los usuarios',
        mensaje:
            'No se pudieron obtener los usuarios por un error con el servidor.',
        errorTecnico: errorUsuarios!,
        onReintentar: _cargarUsuarios,
      );
    }

    if (usuarios.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.people_outline, size: 48),
            SizedBox(height: 12),
            Text(
              'No hay usuarios',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 6),
            Text(
              'No se encontraron usuarios registrados.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(children: usuarios.map(_tarjetaUsuario).toList());
  }

  Widget _contenidoProductores() {
    if (cargandoProductores) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorProductores != null) {
      return ErrorServidorWidget(
        titulo: 'No se pudieron obtener los productores',
        mensaje:
            'No se pudieron obtener los productores por un error con el servidor.',
        errorTecnico: errorProductores!,
        onReintentar: _cargarProductores,
      );
    }

    if (productores.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.agriculture_outlined, size: 48),
            SizedBox(height: 12),
            Text(
              'No hay productores',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 6),
            Text(
              'No se encontraron productores registrados.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(children: productores.map(_tarjetaProductor).toList());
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
              icono: Icons.people_outline,
              texto: 'Usuarios',
              onPressed: () {
                setState(() {
                  _paginaActual = 0;
                });
              },
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: _botonSeccion(
              activo: _paginaActual == 1,
              icono: Icons.agriculture_outlined,
              texto: 'Productores',
              onPressed: () {
                setState(() {
                  _paginaActual = 1;
                });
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

  Future<void> _actualizarPagina() async {
    if (esTecnicoCampo) {
      await _cargarProductores();
      await _cargarTecnicos();
      return;
    }

    if (_paginaActual == 0) {
      await _cargarUsuarios();
    } else {
      await _cargarProductores();
      await _cargarTecnicos();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mostrarUsuarios = _paginaActual == 0;

    return Scaffold(
      backgroundColor: tierra,
      appBar: AppBar(
        backgroundColor: tierra,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Productores',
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
          onRefresh: _actualizarPagina,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Gestion de Productores',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 30,
                  color: textoPrincipal,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                mostrarUsuarios
                    ? 'Consulta los usuarios disponibles.'
                    : 'Consulta los productores registrados y asignales un tecnico de campo.',
                style: GoogleFonts.spaceMono(
                  fontSize: 9,
                  color: textoSecundario,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borde),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          child: Icon(
                            mostrarUsuarios
                                ? Icons.people_outline
                                : Icons.agriculture_outlined,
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
                                mostrarUsuarios
                                    ? 'Usuarios disponibles'
                                    : 'Productores registrados',
                                style: GoogleFonts.spaceMono(
                                  fontSize: 9,
                                  color: textoSecundario,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                mostrarUsuarios
                                    ? '${usuarios.length}'
                                    : '${productores.length}',
                                style: GoogleFonts.dmSerifDisplay(
                                  fontSize: 25,
                                  color: textoPrincipal,
                                ),
                              ),
                            ],
                          ),
                        ),

                        IconButton(
                          onPressed: _actualizarPagina,
                          tooltip: 'Actualizar',
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),

                    if (!esTecnicoCampo) ...[
                      const SizedBox(height: 14),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _abrirFormularioRegistroProductor,
                          icon: const Icon(Icons.person_add_alt_1, size: 19),
                          label: const Text('Registrar productor'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 16,
                            ),
                            foregroundColor: verdeCultivo,
                            side: const BorderSide(color: verdeCultivo),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
                _selectorTablas(),
                const SizedBox(height: 20),
              
              if (_paginaActual == 0)
                _contenidoUsuarios()
              else
                _contenidoProductores(),
                
            ],
          ),
        ),
      ),
    );
  }
}

class DialogoAsignacion extends StatefulWidget {
  final List<Map<String, dynamic>> productores;
  final List<Map<String, dynamic>> tecnicos;
  final String? productorInicialId;
  final ApiService apiService;

  const DialogoAsignacion({
    super.key,
    required this.productores,
    required this.tecnicos,
    required this.productorInicialId,
    required this.apiService,
  });

  @override
  State<DialogoAsignacion> createState() => _DialogoAsignacionState();
}

class _DialogoAsignacionState extends State<DialogoAsignacion> {
  String? productorSeleccionado;
  String? tecnicoSeleccionado;
  String estadoSeleccionado = 'activo';

  final TextEditingController notasController = TextEditingController();

  bool enviando = false;

  @override
  void initState() {
    super.initState();
    productorSeleccionado = widget.productorInicialId;
  }

  @override
  void dispose() {
    notasController.dispose();
    super.dispose();
  }

  Future<void> _asignar() async {
    if (productorSeleccionado == null || productorSeleccionado!.isEmpty) {
      _mostrarMensaje('Seleccione un productor.');
      return;
    }

    if (tecnicoSeleccionado == null || tecnicoSeleccionado!.isEmpty) {
      _mostrarMensaje('Seleccione un tecnico.');
      return;
    }

    setState(() {
      enviando = true;
    });

    try {
      final asignacion = TecnicoProductorModel(
        tecnicoCampoId: tecnicoSeleccionado!,
        productorId: productorSeleccionado!,
        estado: estadoSeleccionado,
        notas: notasController.text.trim().isEmpty
            ? null
            : notasController.text.trim(),
      );

      await widget.apiService.asignarTecnicoProductor(asignacion);

      if (!mounted) return;

      Navigator.of(context).pop(true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tecnico asignado correctamente.')),
      );
    } on ServidorNoDisponibleException catch (e) {
      _error(e.mensaje);
    } on ErrorServidorException catch (e) {
      _error(e.mensaje);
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

  String _nombreTecnico(Map<String, dynamic> tecnico) {
    final nombre = tecnico['nombre_completo']?.toString().trim();

    if (nombre != null && nombre.isNotEmpty) {
      return nombre;
    }

    final username = tecnico['username']?.toString().trim();

    if (username != null && username.isNotEmpty) {
      return username;
    }

    return 'Tecnico';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Asignar tecnico'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  prefixIcon: Icon(Icons.person),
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
                'Tecnico de campo',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: tecnicoSeleccionado,
                isExpanded: true,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.engineering),
                  hintText: 'Seleccione un tecnico',
                ),
                items: widget.tecnicos
                    .map((tecnico) {
                      final id = tecnico['id']?.toString();

                      if (id == null || id.isEmpty) {
                        return null;
                      }

                      return DropdownMenuItem<String>(
                        value: id,
                        child: Text(
                          _nombreTecnico(tecnico),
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
                          tecnicoSeleccionado = value;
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
          onPressed: enviando
              ? null
              : () {
                  Navigator.of(context).pop(false);
                },
          child: const Text('Cancelar'),
        ),
        ElevatedButton.icon(
          onPressed:
              enviando ||
                  productorSeleccionado == null ||
                  tecnicoSeleccionado == null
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