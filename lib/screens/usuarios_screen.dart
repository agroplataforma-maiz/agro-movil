import 'package:flutter/material.dart';
import 'package:agromaiz/services/api_service.dart';

class UsuariosScreen extends StatefulWidget {
  final String rol;
  const UsuariosScreen({super.key, required this.rol});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _busquedaController = TextEditingController();

  List<Map<String, dynamic>> usuarios = [];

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
          .where((usuario) => usuario['id'] != null)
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

  List<Map<String, dynamic>> get usuariosFiltrados {
    final busqueda = _busquedaController.text.trim().toLowerCase();

    return usuarios.where((usuario) {
      final nombre = usuario['nombre_completo']?.toString().toLowerCase() ?? '';
      final username = usuario['username']?.toString().toLowerCase() ?? '';
      final email = usuario['email']?.toString().toLowerCase() ?? '';
      final rol = usuario['rol']?.toString().toLowerCase() ?? '';
      final activo = usuario['activo'] == true;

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
      return usuario['activo'] == true;
    }).length;
  }

  int get usuariosInactivos {
    return usuarios.where((usuario) {
      return usuario['activo'] != true;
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
      builder: (context) {
        int pestana = 0;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            final nombre =
                usuario['nombre_completo']?.toString() ?? 'Sin nombre';

            final username = usuario['username']?.toString() ?? 'Sin usuario';

            final email = usuario['email']?.toString() ?? 'Sin correo';

            final activo = usuario['activo'] == true;

            return Dialog(
              backgroundColor: Colors.white,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 600,
                  maxHeight: 700,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.grey.shade200,
                            child: Icon(
                              iconoRol(rolActual),
                              color: Colors.black87,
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
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '@$username · $email',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey,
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
                          ),
                        ],
                      ),
                    ),

                    const Divider(height: 1),

                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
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

                    const Divider(height: 1),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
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

                    const Divider(height: 1),

                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: seleccionado ? Colors.black : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 13,
            fontWeight: seleccionado ? FontWeight.bold : FontWeight.normal,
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
          style: TextStyle(fontSize: 12, color: Colors.grey),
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
            style: const TextStyle(fontSize: 12, color: Colors.grey),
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
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),

        const SizedBox(height: 20),

        const Text(
          'Rol actual',
          style: TextStyle(fontSize: 12, color: Colors.grey),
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
          style: TextStyle(fontSize: 12, color: Colors.grey),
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
              style: TextStyle(fontSize: 13, color: Colors.grey),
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
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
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
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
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
          style: TextStyle(fontSize: 13, color: Colors.grey),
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
                style: TextStyle(fontSize: 13, color: Colors.grey),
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
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        title: const Text('Gestion de Usuarios'),
        actions: [
          IconButton(
            onPressed: cargandoUsuarios ? null : _cargarUsuarios,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Administracion de usuarios',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 6),

              const Text(
                'Administra los usuarios del sistema, asigna roles y controla el acceso a la plataforma.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),

              const SizedBox(height: 25),

              const Text(
                'Resumen',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 2.1,
                children: [
                  _resumenItem(
                    Icons.people_outline,
                    totalUsuarios.toString(),
                    'Total usuarios',
                  ),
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
                ],
              ),

              const SizedBox(height: 28),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Usuarios del sistema',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${usuariosFiltrados.length} encontrados',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Text('Nuevo usuario'),
                ),
              ),

              const SizedBox(height: 14),

              TextField(
                controller: _busquedaController,
                onChanged: (_) {
                  setState(() {});
                },
                decoration: const InputDecoration(
                  hintText: 'Buscar por nombre, usuario o correo',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 12),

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
                      decoration: const InputDecoration(
                        labelText: 'Rol',
                        border: OutlineInputBorder(),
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
                      decoration: const InputDecoration(
                        labelText: 'Estado',
                        border: OutlineInputBorder(),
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
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (errorUsuarios != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 40,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No se pudieron cargar los usuarios',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          errorUsuarios!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: _cargarUsuarios,
                          child: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (usuariosFiltrados.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(35),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.person_search_outlined,
                            size: 42,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Sin resultados',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'No hay usuarios que coincidan con los filtros.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${usuariosFiltrados.length} usuarios',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),

                      const Divider(height: 1),

                      ...usuariosFiltrados.map((usuario) {
                        final nombre =
                            usuario['nombre_completo']?.toString() ??
                            'Sin nombre';

                        final username =
                            usuario['username']?.toString() ?? 'Sin usuario';

                        final email =
                            usuario['email']?.toString() ?? 'Sin correo';

                        final rol = usuario['rol']?.toString();

                        final activo = usuario['activo'] == true;

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          leading: CircleAvatar(
                            backgroundColor: Colors.grey.shade200,
                            child: Icon(iconoRol(rol), color: Colors.black87),
                          ),
                          title: Text(
                            nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('@$username'),
                              Text(email),
                              const SizedBox(height: 5),
                              Wrap(
                                spacing: 6,
                                children: [
                                  Chip(
                                    label: Text(
                                      nombreRol(rol),
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Chip(
                                    label: Text(
                                      activo ? 'Activo' : 'Inactivo',
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (valor) {
                              if (valor == 'desactivar') {
                              } else if (valor == 'eliminar') {
                              } else if (valor == 'perfil') {
                                _verPerfil(usuario);
                              }
                            },
                            itemBuilder: (context) {
                              return [
                                const PopupMenuItem(
                                  value: 'desactivar',
                                  child: ListTile(
                                    leading: Icon(Icons.person_off_outlined),
                                    title: Text('Desactivar'),
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'eliminar',
                                  enabled: !activo,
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
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icono, size: 25),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cantidad,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    titulo,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
