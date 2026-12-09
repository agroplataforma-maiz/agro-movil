import 'package:flutter/material.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:google_fonts/google_fonts.dart';

class UsuariosScreen extends StatefulWidget {
  final String rol;
  const UsuariosScreen({super.key, required this.rol});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  static const verdeCultivo = Color(0xFF356B4F);
  static const tierra = Color(0xFFF4EFE4);
  static const doradoMaiz = Color(0xFFD4A73A);
  static const textoPrincipal = Color(0xFF26332C);
  static const textoSecundario = Color(0xFF68736C);
  static const borde = Color(0xFFD7DED8);
  static const fondoInput = Color(0xFFF8FAF8);
  static const verdeSuave = Color(0xFFE8F0EA);

  final ApiService _apiService = ApiService();
  final TextEditingController _busquedaController = TextEditingController();

  List<Map<String, dynamic>> usuarios = [];

  bool _eliminandoUsuario = false;
  bool _desactivandoUsuario = false;
  bool cargandoUsuarios = false;
  String? errorUsuarios;

  String rolSeleccionado = 'Todos los roles';
  String estadoSeleccionado = 'Todos los estados';

  @override
  void initState() {
    super.initState();
    _cargarUsuarios();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  bool _estaActivo(Map<String, dynamic> usuario) {
    final valor =
        usuario['activo'] ??
        usuario['is_active'] ??
        usuario['isActive'] ??
        usuario['estado'] ??
        usuario['status'];
    if (valor is bool) return valor;
    if (valor is num) return valor != 0;
    return const [
      'true',
      '1',
      'activo',
      'active',
      'habilitado',
      'enabled',
    ].contains(valor?.toString().trim().toLowerCase());
  }

  String _idUsuario(Map<String, dynamic> usuario) =>
      (usuario['id'] ??
              usuario['_id'] ??
              usuario['usuario_id'] ??
              usuario['user_id'] ??
              '')
          .toString()
          .trim();

  Future<void> _cargarUsuarios() async {
    setState(() {
      cargandoUsuarios = true;
      errorUsuarios = null;
    });

    try {
      final resultado = await _apiService.obtenerUsuariosServidor();

      if (resultado is! List) {
        throw Exception('El servidor no devolvio una lista de usuarios.');
      }

      final usuariosRecibidos = resultado
          .whereType<Map>()
          .map((usuario) => Map<String, dynamic>.from(usuario))
          .where((usuario) => _idUsuario(usuario).isNotEmpty)
          .toList();

      if (!mounted) return;

      setState(() {
        usuarios = usuariosRecibidos;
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

  Future<void> _desactivarUsuario(Map<String, dynamic> usuario) async {
    if (widget.rol.toLowerCase() != 'administrador' ||
        _desactivandoUsuario ||
        _eliminandoUsuario ||
        !_estaActivo(usuario)) {
      return;
    }
    final id = _idUsuario(usuario);
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El usuario no tiene un ID válido.')),
      );
      return;
    }
    final nombre =
        usuario['nombre_completo']?.toString() ??
        usuario['username']?.toString() ??
        'este usuario';
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Desactivar usuario'),
        content: Text(
          '¿Deseas desactivar a "$nombre"?\n\n'
          'El usuario dejará de tener acceso a su cuenta.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.person_off_outlined),
            label: const Text('Desactivar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _desactivandoUsuario = true);
    try {
      await _apiService.desactivarUsuarioServidor(id);
      if (!mounted) return;
      await _cargarUsuarios();
      if (!mounted) return;
      if (errorUsuarios != null) {
        throw StateError(
          'No se pudo verificar el estado actualizado: $errorUsuarios',
        );
      }
      final encontrados = usuarios.where((u) => _idUsuario(u) == id);
      if (encontrados.isEmpty) {
        throw StateError(
          'La respuesta del servidor no incluye al usuario seleccionado ($id). No se puede verificar la desactivación.',
        );
      }
      if (_estaActivo(encontrados.first)) {
        throw StateError(
          'El servidor aceptó la solicitud, pero GET /auth/usuarios '
          'todavía muestra la cuenta activa. Datos recibidos: ${encontrados.first}.',
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Usuario "$nombre" desactivado correctamente.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo desactivar el usuario: $e'),
          duration: const Duration(seconds: 7),
        ),
      );
    } finally {
      if (mounted) setState(() => _desactivandoUsuario = false);
    }
  }

  Future<void> _eliminarUsuario(Map<String, dynamic> usuario) async {
    if (widget.rol.toLowerCase() != 'administrador' ||
        _eliminandoUsuario ||
        _desactivandoUsuario) {
      return;
    }
    if (_estaActivo(usuario)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Primero debes desactivar al usuario.')),
      );
      return;
    }
    final id = _idUsuario(usuario);
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El usuario no tiene un ID válido.')),
      );
      return;
    }
    final nombre =
        usuario['nombre_completo']?.toString() ??
        usuario['username']?.toString() ??
        'este usuario';
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar usuario permanentemente'),
        content: Text(
          '¿Deseas eliminar a "$nombre"?\n\n'
          'Esta acción es permanente y no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Eliminar definitivamente'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _eliminandoUsuario = true);
    try {
      await _apiService.eliminarUsuarioServidor(id);
      if (!mounted) return;
      setState(() {
        usuarios.removeWhere((u) => _idUsuario(u) == id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Usuario "$nombre" eliminado correctamente.')),
      );
      await _cargarUsuarios();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo eliminar el usuario: $e'),
          duration: const Duration(seconds: 7),
        ),
      );
    } finally {
      if (mounted) setState(() => _eliminandoUsuario = false);
    }
  }

  List<Map<String, dynamic>> get usuariosFiltrados {
    final busqueda = _busquedaController.text.trim().toLowerCase();

    return usuarios.where((usuario) {
      final nombre = usuario['nombre_completo']?.toString().toLowerCase() ?? '';
      final username = usuario['username']?.toString().toLowerCase() ?? '';
      final email = usuario['email']?.toString().toLowerCase() ?? '';
      final rol = usuario['rol']?.toString().toLowerCase() ?? '';
      final activo = _estaActivo(usuario);

      final coincideBusqueda =
          busqueda.isEmpty ||
          nombre.contains(busqueda) ||
          username.contains(busqueda) ||
          email.contains(busqueda);

      final coincideRol =
          rolSeleccionado == 'Todos los roles' || rol == rolSeleccionado;

      final coincideEstado =
          estadoSeleccionado == 'Todos los estados' ||
          (estadoSeleccionado == 'Activo' && activo) ||
          (estadoSeleccionado == 'Inactivo' && !activo);

      return coincideBusqueda && coincideRol && coincideEstado;
    }).toList();
  }

  int cantidadRol(String rol) {
    return usuarios.where((usuario) {
      return usuario['rol']?.toString().toLowerCase() == rol;
    }).length;
  }

  int get totalUsuarios => usuarios.length;

  int get usuariosActivos {
    return usuarios.where((usuario) {
      return _estaActivo(usuario);
    }).length;
  }

  int get usuariosInactivos {
    return usuarios.where((usuario) {
      return !_estaActivo(usuario);
    }).length;
  }

  String nombreRol(String? rol) {
    switch (rol?.toLowerCase()) {
      case 'administrador':
        return 'Administrador';
      case 'investigador':
        return 'Investigador';
      case 'tecnico_campo':
        return 'Tecnico';
      case 'productor':
        return 'Productor';
      case 'visualizador':
        return 'Visualizador';
      case 'consultor':
        return 'Consultor';
      default:
        return rol ?? 'Sin rol';
    }
  }

  IconData iconoRol(String? rol) {
    switch (rol?.toLowerCase()) {
      case 'administrador':
        return Icons.admin_panel_settings_outlined;
      case 'investigador':
        return Icons.science_outlined;
      case 'tecnico_campo':
        return Icons.engineering_outlined;
      case 'productor':
        return Icons.agriculture_outlined;
      case 'visualizador':
        return Icons.visibility_outlined;
      case 'consultor':
        return Icons.person_search_outlined;
      default:
        return Icons.person_outline;
    }
  }

  void _verPerfil(Map<String, dynamic> usuario) {
    String rolActual = usuario['rol']?.toString() ?? 'visualizador';

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        int pestana = 0;

        final altoPantalla = MediaQuery.of(context).size.height;
        final anchoPantalla = MediaQuery.of(context).size.width;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            final nombre =
                usuario['nombre_completo']?.toString() ?? 'Sin nombre';

            final username = usuario['username']?.toString() ?? 'Sin usuario';

            final email = usuario['email']?.toString() ?? 'Sin correo';

            final activo = _estaActivo(usuario);

            return Dialog(
              backgroundColor: Colors.white,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 20,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              child: SizedBox(
                width: anchoPantalla > 500 ? 500 : double.infinity,
                height: altoPantalla * 0.82,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: verdeSuave,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              iconoRol(rolActual),
                              color: verdeCultivo,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombre,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.dmSerifDisplay(
                                    fontSize: 20,
                                    color: textoPrincipal,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '@$username',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 13,
                                    color: textoSecundario,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.close),
                            color: textoSecundario,
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: borde),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          _botonPestana('Informacion', pestana == 0, () {
                            setDialogState(() {
                              pestana = 0;
                            });
                          }),
                          _botonPestana('Rol y permisos', pestana == 1, () {
                            setDialogState(() {
                              pestana = 1;
                            });
                          }),
                          _botonPestana('Contrasena', pestana == 2, () {
                            setDialogState(() {
                              pestana = 2;
                            });
                          }),
                          _botonPestana('Actividad', pestana == 3, () {
                            setDialogState(() {
                              pestana = 3;
                            });
                          }),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: borde),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.all(18),
                        child: pestana == 0
                            ? _informacionUsuario(
                                nombre,
                                username,
                                email,
                                rolActual,
                                activo,
                              )
                            : pestana == 1
                            ? _rolPermisos(rolActual, setDialogState, context)
                            : pestana == 2
                            ? _contrasena(context, widget.rol)
                            : _actividad(),
                      ),
                    ),
                    const Divider(height: 1, color: borde),
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: verdeCultivo,
                            side: const BorderSide(color: verdeCultivo),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Cerrar'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _botonPestana(String texto, bool seleccionado, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: seleccionado ? verdeSuave : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: seleccionado ? verdeCultivo : Colors.transparent,
          ),
        ),
        child: Text(
          texto,
          style: GoogleFonts.spaceMono(
            fontSize: 13,
            fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
            color: seleccionado ? verdeCultivo : textoSecundario,
          ),
        ),
      ),
    );
  }

  Widget _informacionUsuario(
    String nombre,
    String username,
    String email,
    String rol,
    bool activo,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Informacion del usuario',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 20),

        _datoUsuario('Nombre completo', nombre),
        _datoUsuario('Username', '@$username'),
        _datoUsuario('Correo electronico', email),
        _datoUsuario('Rol', nombreRol(rol)),

        const SizedBox(height: 10),

        const Text(
          'Estado',
          style: TextStyle(fontSize: 15, color: Colors.grey),
        ),
        const SizedBox(height: 5),

        Text(
          activo ? 'Activo' : 'Inactivo',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: activo ? Colors.green : Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _datoUsuario(String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(fontSize: 15, color: Colors.grey),
          ),
          const SizedBox(height: 5),
          Text(
            valor,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _rolPermisos(
    String rolActual,
    StateSetter setDialogState,
    BuildContext dialogContext,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Rol y permisos',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),

        const Text(
          'El rol determina los permisos que tendra este usuario dentro del sistema.',
          style: TextStyle(fontSize: 15, color: Colors.grey),
        ),

        const SizedBox(height: 20),

        const Text(
          'Rol actual',
          style: TextStyle(fontSize: 15, color: Colors.grey),
        ),

        const SizedBox(height: 8),

        DropdownButtonFormField<String>(
          value: rolActual,
          isExpanded: true,
          onChanged: (valor) {
            if (valor == null) return;

            setDialogState(() {
              rolActual = valor;
            });

            ScaffoldMessenger.of(dialogContext).showSnackBar(
              SnackBar(
                content: Text(
                  'Rol cambiado a ${nombreRol(valor)}. El cambio afectara los permisos del usuario en todo el sistema.',
                ),
              ),
            );
          },
          items: const [
            DropdownMenuItem(
              value: 'administrador',
              child: Text('Administrador'),
            ),
            DropdownMenuItem(
              value: 'investigador',
              child: Text('Investigador'),
            ),
            DropdownMenuItem(value: 'tecnico_campo', child: Text('Tecnico')),
            DropdownMenuItem(value: 'productor', child: Text('Productor')),
            DropdownMenuItem(value: 'consultor', child: Text('Consultor')),
            DropdownMenuItem(
              value: 'visualizador',
              child: Text('Visualizador'),
            ),
          ],
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),

        const SizedBox(height: 20),

        const Text(
          'Cambiar el rol modifica los permisos asociados al usuario en todo el sistema.',
          style: TextStyle(fontSize: 15, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _contrasena(BuildContext context, String rolActual) {
    final passwordActualController = TextEditingController();
    final passwordNuevoController = TextEditingController();

    bool mostrarPasswordActual = false;
    bool mostrarPasswordNuevo = false;
    bool cambiandoPassword = false;

    final esAdministrador = rolActual.toLowerCase() == 'administrador';

    return StatefulBuilder(
      builder: (context, setState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cambiar contrasena',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            const Text(
              'La contrasena de este usuario puede ser administrada desde este apartado.',
              style: TextStyle(fontSize: 15, color: Colors.grey),
            ),

            const SizedBox(height: 20),

            if (!esAdministrador)
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.lock_outline),
                title: Text('Acceso restringido'),
                subtitle: Text(
                  'Solo los administradores pueden cambiar la contrasena de un usuario.',
                ),
              )
            else ...[
              const Text(
                'Contraseña actual',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: passwordActualController,
                obscureText: !mostrarPasswordActual,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: 'Ingresa tu contraseña actual',
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        mostrarPasswordActual = !mostrarPasswordActual;
                      });
                    },
                    icon: Icon(
                      mostrarPasswordActual
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                'Nueva contraseña',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 8),

              TextField(
                controller: passwordNuevoController,
                obscureText: !mostrarPasswordNuevo,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: 'Ingresa la nueva contraseña',
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        mostrarPasswordNuevo = !mostrarPasswordNuevo;
                      });
                    },
                    icon: Icon(
                      mostrarPasswordNuevo
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: cambiandoPassword
                      ? null
                      : () async {
                          final passwordActual = passwordActualController.text
                              .trim();

                          final passwordNuevo = passwordNuevoController.text
                              .trim();

                          if (passwordActual.isEmpty || passwordNuevo.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Completa ambos campos.'),
                              ),
                            );
                            return;
                          }

                          if (passwordNuevo.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'La nueva contraseña debe tener al menos 6 caracteres.',
                                ),
                              ),
                            );
                            return;
                          }

                          if (passwordActual == passwordNuevo) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'La nueva contraseña debe ser diferente a la actual.',
                                ),
                              ),
                            );
                            return;
                          }

                          setState(() {
                            cambiandoPassword = true;
                          });

                          try {
                            final mensaje = await _apiService.cambiarPassword(
                              passwordActual: passwordActual,
                              passwordNuevo: passwordNuevo,
                            );

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  mensaje.isEmpty
                                      ? 'Contraseña cambiada correctamente.'
                                      : mensaje,
                                ),
                              ),
                            );

                            passwordActualController.clear();
                            passwordNuevoController.clear();
                          } catch (e) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString())),
                            );
                          } finally {
                            if (context.mounted) {
                              setState(() {
                                cambiandoPassword = false;
                              });
                            }
                          }
                        },
                  icon: cambiandoPassword
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_reset),
                  label: Text(
                    cambiandoPassword ? 'Cambiando...' : 'Cambiar contrasena',
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _actividad() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Actividad',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        const Text(
          'Registro de actividad del perfil.',
          style: TextStyle(fontSize: 15, color: Colors.grey),
        ),

        const SizedBox(height: 25),

        const Center(
          child: Column(
            children: [
              Icon(Icons.history_outlined, size: 45, color: Colors.grey),
              SizedBox(height: 12),
              Text(
                'Actividad proximamente',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 7),
              Text(
                'Aqui se mostraran los accesos y acciones realizadas por este usuario.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tierra,
      appBar: AppBar(
        backgroundColor: tierra,
        foregroundColor: textoPrincipal,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Usuarios',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 24,
            color: textoPrincipal,
          ),
        ),
        actions: [
          IconButton(
            onPressed: cargandoUsuarios ? null : _cargarUsuarios,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: verdeCultivo,
          onRefresh: _cargarUsuarios,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Gestion de Usuarios',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 30,
                  color: textoPrincipal,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Administra los usuarios del sistema, asigna roles y controla el acceso a la plataforma.',
                style: GoogleFonts.spaceMono(
                  fontSize: 13,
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
                          child: const Icon(
                            Icons.people_outline,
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
                                'Usuarios registrados',
                                style: GoogleFonts.spaceMono(
                                  fontSize: 13,
                                  color: textoSecundario,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$totalUsuarios',
                                style: GoogleFonts.dmSerifDisplay(
                                  fontSize: 25,
                                  color: textoPrincipal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: _cargarUsuarios,
                          tooltip: 'Actualizar',
                          icon: const Icon(Icons.refresh),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            mainAxisExtent: 120,
                          ),
                      itemCount: 6,
                      itemBuilder: (context, index) {
                        final items = [
                          _resumenItem(
                            Icons.check_circle_outline,
                            usuariosActivos.toString(),
                            'Activos',
                          ),
                          _resumenItem(
                            Icons.block_outlined,
                            usuariosInactivos.toString(),
                            'Inactivos',
                          ),
                          _resumenItem(
                            Icons.admin_panel_settings_outlined,
                            cantidadRol('administrador').toString(),
                            'Administradores',
                          ),
                          _resumenItem(
                            Icons.science_outlined,
                            cantidadRol('investigador').toString(),
                            'Investigadores',
                          ),
                          _resumenItem(
                            Icons.engineering_outlined,
                            cantidadRol('tecnico_campo').toString(),
                            'Tecnicos',
                          ),
                          _resumenItem(
                            Icons.agriculture_outlined,
                            cantidadRol('productor').toString(),
                            'Productores',
                          ),
                        ];

                        return items[index];
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.person_add_alt_1, size: 19),
                  label: const Text('Nuevo usuario'),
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

              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Usuarios del sistema',
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 23,
                        color: textoPrincipal,
                      ),
                    ),
                  ),
                  Text(
                    '${usuariosFiltrados.length} encontrados',
                    style: GoogleFonts.spaceMono(
                      fontSize: 13,
                      color: textoSecundario,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _busquedaController,
                onChanged: (_) {
                  setState(() {});
                },
                style: GoogleFonts.spaceMono(
                  fontSize: 14,
                  color: textoPrincipal,
                ),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre, usuario o correo',
                  hintStyle: GoogleFonts.spaceMono(
                    fontSize: 13,
                    color: textoSecundario,
                  ),
                  prefixIcon: const Icon(Icons.search, color: textoSecundario),
                  filled: true,
                  fillColor: fondoInput,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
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
                    borderSide: const BorderSide(
                      color: verdeCultivo,
                      width: 1.5,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: rolSeleccionado,
                      isExpanded: true,
                      onChanged: (valor) {
                        setState(() {
                          rolSeleccionado = valor!;
                        });
                      },
                      style: GoogleFonts.spaceMono(
                        fontSize: 13,
                        color: textoPrincipal,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Rol',
                        labelStyle: GoogleFonts.spaceMono(
                          fontSize: 13,
                          color: textoSecundario,
                        ),
                        filled: true,
                        fillColor: fondoInput,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: borde),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: borde),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Todos los roles',
                          child: Text('Todos los roles'),
                        ),
                        DropdownMenuItem(
                          value: 'administrador',
                          child: Text('Administrador'),
                        ),
                        DropdownMenuItem(
                          value: 'investigador',
                          child: Text('Investigador'),
                        ),
                        DropdownMenuItem(
                          value: 'tecnico_campo',
                          child: Text('Tecnico'),
                        ),
                        DropdownMenuItem(
                          value: 'productor',
                          child: Text('Productor'),
                        ),
                        DropdownMenuItem(
                          value: 'visualizador',
                          child: Text('Visualizador'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: estadoSeleccionado,
                      isExpanded: true,
                      onChanged: (valor) {
                        setState(() {
                          estadoSeleccionado = valor!;
                        });
                      },
                      style: GoogleFonts.spaceMono(
                        fontSize: 13,
                        color: textoPrincipal,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Estado',
                        labelStyle: GoogleFonts.spaceMono(
                          fontSize: 13,
                          color: textoSecundario,
                        ),
                        filled: true,
                        fillColor: fondoInput,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: borde),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: borde),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'Todos los estados',
                          child: Text('Todos los estados'),
                        ),
                        DropdownMenuItem(
                          value: 'Activo',
                          child: Text('Activo'),
                        ),
                        DropdownMenuItem(
                          value: 'Inactivo',
                          child: Text('Inactivo'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              if (cargandoUsuarios)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (errorUsuarios != null)
                Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: borde),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 40,
                          color: doradoMaiz,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No se pudieron cargar los usuarios',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.spaceMono(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: textoPrincipal,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          errorUsuarios!,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.spaceMono(
                            fontSize: 13,
                            color: textoSecundario,
                          ),
                        ),
                        const SizedBox(height: 15),
                        OutlinedButton(
                          onPressed: _cargarUsuarios,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: verdeCultivo,
                            side: const BorderSide(color: verdeCultivo),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (usuariosFiltrados.isEmpty)
                Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: borde),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(35),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.person_search_outlined,
                            size: 42,
                            color: textoSecundario,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Sin resultados',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: textoPrincipal,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'No hay usuarios que coincidan con los filtros.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: textoSecundario),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borde),
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${usuariosFiltrados.length} usuarios',
                            style: GoogleFonts.spaceMono(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: textoSecundario,
                            ),
                          ),
                        ),
                      ),
                      const Divider(height: 1, color: borde),
                      ...usuariosFiltrados.map((usuario) {
                        final nombre =
                            usuario['nombre_completo']?.toString() ??
                            'Sin nombre';
                        final username =
                            usuario['username']?.toString() ?? 'Sin usuario';
                        final email =
                            usuario['email']?.toString() ?? 'Sin correo';
                        final rol = usuario['rol']?.toString();
                        final activo = _estaActivo(usuario);

                        return Container(
                          margin: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borde),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            minVerticalPadding: 12,
                            dense: false,
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(
                                color: verdeSuave,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                iconoRol(rol),
                                color: verdeCultivo,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              nombre,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.spaceMono(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textoPrincipal,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 3),
                                Text(
                                  '@$username',
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 13,
                                    color: textoSecundario,
                                  ),
                                ),
                                Text(
                                  email,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 13,
                                    color: textoSecundario,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tierra,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        nombreRol(rol),
                                        style: GoogleFonts.spaceMono(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: doradoMaiz,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: activo
                                            ? verdeSuave
                                            : Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        activo ? 'Activo' : 'Inactivo',
                                        style: GoogleFonts.spaceMono(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                          color: activo
                                              ? verdeCultivo
                                              : textoSecundario,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.more_vert,
                                color: textoSecundario,
                              ),
                              onSelected: (valor) {
                                if (valor == 'desactivar') {
                                  _desactivarUsuario(usuario);
                                } else if (valor == 'eliminar') {
                                  _eliminarUsuario(usuario);
                                } else if (valor == 'perfil') {
                                  _verPerfil(usuario);
                                }
                              },
                              itemBuilder: (context) {
                                return [
                                  PopupMenuItem(
                                    value: 'desactivar',
                                    enabled:
                                        widget.rol.toLowerCase() ==
                                            'administrador' &&
                                        activo &&
                                        !_desactivandoUsuario &&
                                        !_eliminandoUsuario,
                                    child: ListTile(
                                      leading: Icon(Icons.person_off_outlined),
                                      title: Text('Desactivar'),
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'eliminar',
                                    enabled:
                                        widget.rol.toLowerCase() ==
                                            'administrador' &&
                                        !activo &&
                                        !_eliminandoUsuario &&
                                        !_desactivandoUsuario,
                                    child: const ListTile(
                                      leading: Icon(Icons.delete_outline),
                                      title: Text('Eliminar'),
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'perfil',
                                    child: ListTile(
                                      leading: Icon(Icons.visibility_outlined),
                                      title: Text('Ver perfil'),
                                    ),
                                  ),
                                ];
                              },
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resumenItem(IconData icono, String cantidad, String titulo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: fondoInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borde),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, size: 21, color: verdeCultivo),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  cantidad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 23,
                    color: textoPrincipal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            titulo,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.spaceMono(fontSize: 13, color: textoSecundario),
          ),
        ],
      ),
    );
  }
}