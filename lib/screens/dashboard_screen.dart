import 'package:agromaiz/models/usuario_model.dart';
import 'package:agromaiz/screens/datos_screen.dart';
import 'package:agromaiz/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:agromaiz/screens/home_screen.dart';
import 'package:agromaiz/screens/productores_screen.dart';

enum ModoAcceso { online, offlineSinToken }

class DashboardScreen extends StatefulWidget {
  final ModoAcceso modoAcceso;
  final Usuario usuario;
  final String rol;

  DashboardScreen({
    super.key,
    required this.modoAcceso,
    required this.rol,
    required this.usuario,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _MenuItem {
  final String titulo;
  final IconData icono;

  const _MenuItem({
    required this.titulo,
    required this.icono,
  });
}

class _DashboardScreenState extends State<DashboardScreen> {
  int indiceSeleccionado = 0;
  late List<_MenuItem> menuPrincipal;

  @override
  void initState() {
    super.initState();

    menuPrincipal = obtenerMenuPorRol();
  }

  List<_MenuItem> obtenerMenuPorRol() {
    switch (widget.rol.toLowerCase()) {
      case 'visualizador':
        return const [
          _MenuItem(
            titulo: 'Inicio',
            icono: Icons.dashboard,
          ),
          _MenuItem(
            titulo: 'Productores',
            icono: Icons.agriculture,
          ),
          _MenuItem(
            titulo: 'Comunidades',
            icono: Icons.location_city,
          ),
          _MenuItem(
            titulo: 'Sociocultural',
            icono: Icons.people,
          ),
          _MenuItem(
            titulo: 'Fenotipico',
            icono: Icons.biotech,
          ),
          _MenuItem(
            titulo: 'Mi perfil',
            icono: Icons.account_circle,
          ),
          _MenuItem(
            titulo: 'Info tecnica',
            icono: Icons.info,
          ),
        ];

      case 'investigador':
        return const [
          _MenuItem(
            titulo: 'Inicio',
            icono: Icons.dashboard,
          ),
          _MenuItem(
            titulo: 'Productores',
            icono: Icons.agriculture,
          ),
          _MenuItem(
            titulo: 'Comunidades',
            icono: Icons.location_city,
          ),
          _MenuItem(
            titulo: 'Sociocultural',
            icono: Icons.people,
          ),
          _MenuItem(
            titulo: 'Fenotipico',
            icono: Icons.biotech,
          ),
          _MenuItem(
            titulo: 'Catalogos',
            icono: Icons.list,
          ),
          _MenuItem(
            titulo: 'Mi perfil',
            icono: Icons.account_circle,
          ),
          _MenuItem(
            titulo: 'Registrar Datos',
            icono: Icons.upload,
          ),
          _MenuItem(
            titulo: 'Info tecnica',
            icono: Icons.info,
          ),
        ];

      case 'productor':
        return const [
          _MenuItem(
            titulo: 'Inicio',
            icono: Icons.dashboard,
          ),
          _MenuItem(
            titulo: 'Mi perfil',
            icono: Icons.account_circle,
          ),
          _MenuItem(
            titulo: 'Registrar Datos',
            icono: Icons.upload,
          ),
        ];

      case 'tecnico_campo':
        return const [
          _MenuItem(
            titulo: 'Inicio',
            icono: Icons.dashboard,
          ),
          _MenuItem(
            titulo: 'Productores',
            icono: Icons.agriculture,
          ),
          _MenuItem(
            titulo: 'Comunidades',
            icono: Icons.location_city,
          ),
          _MenuItem(
            titulo: 'Sociocultural',
            icono: Icons.people,
          ),
          _MenuItem(
            titulo: 'Fenotipico',
            icono: Icons.biotech,
          ),
          _MenuItem(
            titulo: 'Catalogos',
            icono: Icons.list,
          ),
          _MenuItem(
            titulo: 'Mi perfil',
            icono: Icons.account_circle,
          ),
          _MenuItem(
            titulo: 'Registrar Datos',
            icono: Icons.upload,
          ),
          _MenuItem(
            titulo: 'Info tecnica',
            icono: Icons.info,
          ),
        ];

      case 'consultor':
        return const [
          _MenuItem(
            titulo: 'Inicio',
            icono: Icons.dashboard,
          ),
          _MenuItem(
            titulo: 'Productores',
            icono: Icons.agriculture,
          ),
          _MenuItem(
            titulo: 'Comunidades',
            icono: Icons.location_city,
          ),
          _MenuItem(
            titulo: 'Sociocultural',
            icono: Icons.people,
          ),
          _MenuItem(
            titulo: 'Fenotipico',
            icono: Icons.biotech,
          ),
          _MenuItem(
            titulo: 'Mi perfil',
            icono: Icons.account_circle,
          ),
          _MenuItem(
            titulo: 'Para comunidades',
            icono: Icons.description,
          ),
          _MenuItem(
            titulo: 'Info tecnica',
            icono: Icons.info,
          ),
        ];

      default:
        return const [
          _MenuItem(
            titulo: 'Inicio',
            icono: Icons.dashboard,
          ),
          _MenuItem(
            titulo: 'Mi perfil',
            icono: Icons.account_circle,
          ),
        ];
    }
  }

  String get tituloModo {
    switch (widget.modoAcceso) {
      case ModoAcceso.online:
        return 'Modo online';

      case ModoAcceso.offlineSinToken:
        return 'Modo offline';
    }
  }

  String get descripcionModo {
    switch (widget.modoAcceso) {
      case ModoAcceso.online:
        return 'Conectado al servidor';

      case ModoAcceso.offlineSinToken:
        return 'Sin conexion al servidor';
    }
  }

  void cerrarSesion() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
    );
  }

  void seleccionarItem(int index) {
    setState(() {
      indiceSeleccionado = index;
    });

    if (MediaQuery.of(context).size.width < 900) {
      Navigator.of(context).pop();
    }
  }

  Widget construirItemMenu(
    _MenuItem item,
    int index,
  ) {
    return ListTile(
      leading: Icon(item.icono),
      title: Text(item.titulo),
      selected: indiceSeleccionado == index,
      onTap: () => seleccionarItem(index),
    );
  }

  Widget construirSidebar() {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Agromaíz',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const Divider(),

          ListTile(
            leading: const Icon(
              Icons.account_circle,
            ),
            title: const Text('Rol'),
            subtitle: Text(widget.rol),
          ),

          const Divider(),

          Expanded(
            child: ListView.builder(
              itemCount: menuPrincipal.length,
              itemBuilder: (context, index) {
                return construirItemMenu(
                  menuPrincipal[index],
                  index,
                );
              },
            ),
          ),

          const Divider(),

          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesion'),
            onTap: cerrarSesion,
          ),
        ],
      ),
    );
  }

  Widget construirContenido() {
    final String titulo =
        menuPrincipal[indiceSeleccionado].titulo;

    Widget contenido;

    switch (titulo) {
      case 'Inicio':
        contenido = HomeScreen(
          usuario: widget.usuario,
        );
        break;

      case 'Productores':
        contenido = const ProductoresScreen();
        break;

      case 'Registrar Datos':
        contenido = DatosScreen(usuario: widget.usuario);
        break;

      default:
        contenido = Center(
          child: Text(
            'Contenido de $titulo',
          ),
        );
        break;
    }

    return SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                if (MediaQuery.of(context).size.width < 900)
                  Builder(
                    builder: (context) {
                      return IconButton(
                        onPressed: () {
                          Scaffold.of(context).openDrawer();
                        },
                        icon: const Icon(Icons.menu),
                      );
                    },
                  ),

                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const Spacer(),

                Text(
                  tituloModo,
                  style: const TextStyle(
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          Expanded(
            child: contenido,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: Drawer(
        child: construirSidebar(),
      ),
      body: construirContenido(),
    );
  }
}