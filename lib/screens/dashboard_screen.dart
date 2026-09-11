import 'package:agromaiz/models/usuario_model.dart';
import 'package:agromaiz/screens/Mapa_screen.dart';
import 'package:agromaiz/screens/datos_screen.dart';
import 'package:agromaiz/screens/login_screen.dart';
import 'package:agromaiz/screens/tecnicos_screen.dart';
import 'package:agromaiz/screens/usuarios_screen.dart';
import 'package:agromaiz/screens/organizacion_screen.dart';
import 'package:flutter/material.dart';
import 'package:agromaiz/screens/home_screen.dart';
import 'package:agromaiz/screens/productores_screen.dart';
import 'package:google_fonts/google_fonts.dart';

enum ModoAcceso { online, offlineSinToken }

class DashboardScreen extends StatefulWidget {
  final ModoAcceso modoAcceso;
  final Usuario usuario;
  final String rol;

  const DashboardScreen({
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

  const _MenuItem({required this.titulo, required this.icono});
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const verdeCultivo = Color(0xFF356B4F);
  static const tierra = Color(0xFFF4EFE4);
  static const doradoMaiz = Color(0xFFD4A73A);
  static const textoPrincipal = Color(0xFF26332C);
  static const textoSecundario = Color(0xFF68736C);
  static const borde = Color(0xFFD7DED8);
  static const fondoInput = Color(0xFFF8FAF8);
  static const verdeSuave = Color(0xFFE8F0EA);

  int indiceSeleccionado = 0;
  late final List<_MenuItem> menuPrincipal;

  static const _inicio = _MenuItem(
    titulo: 'Inicio',
    icono: Icons.dashboard_outlined,
  );

  static const _mapa = _MenuItem(titulo: 'Mapa', icono: Icons.map_outlined);

  static const _perfil = _MenuItem(
    titulo: 'Mi perfil',
    icono: Icons.account_circle_outlined,
  );

  static const _productores = _MenuItem(
    titulo: 'Productores',
    icono: Icons.agriculture_outlined,
  );

  static const _tecnicos = _MenuItem(
    titulo: 'Tecnicos',
    icono: Icons.theater_comedy,
  );

  static const _organizacion= _MenuItem(
    titulo: 'Organizacion',
    icono: Icons.build_circle,
  );

  static const _comunidades = _MenuItem(
    titulo: 'Comunidades',
    icono: Icons.location_city_outlined,
  );

  static const _sociocultural = _MenuItem(
    titulo: 'Sociocultural',
    icono: Icons.people_outline,
  );

  static const _fenotipico = _MenuItem(
    titulo: 'Fenotipico',
    icono: Icons.biotech_outlined,
  );

  static const _agronomico = _MenuItem(
    titulo: 'Agronómico',
    icono: Icons.agriculture_outlined,
  );

  static const _ambiental = _MenuItem(
    titulo: 'Ambiental',
    icono: Icons.energy_savings_leaf_outlined,
  );

  static const _registrarDatos = _MenuItem(
    titulo: 'Registrar Datos',
    icono: Icons.upload_file_outlined,
  );

  static const _catalogos = _MenuItem(
    titulo: 'Catálogos',
    icono: Icons.folder_outlined,
  );

  static const _usuarios = _MenuItem(
    titulo: 'Usuarios',
    icono: Icons.manage_accounts_outlined,
  );

  static const _paraComunidades = _MenuItem(
    titulo: 'Para Comunidades',
    icono: Icons.contact_page_outlined,
  );

  static const _paraComunidadesConsultor = _MenuItem(
    titulo: 'Para comunidades',
    icono: Icons.description_outlined,
  );

  static const _infoTecnica = _MenuItem(
    titulo: 'Info tecnica',
    icono: Icons.info_outline,
  );

  static const _menuVisualizador = [
    _inicio,
    _mapa,
    _perfil,
    _paraComunidades,
    _infoTecnica,
  ];

  static const _menuInvestigador = [
    _inicio,
    _productores,
    _tecnicos,
    _comunidades,
    _sociocultural,
    _fenotipico,
    _mapa,
    _agronomico,
    _ambiental,
    _perfil,
    _paraComunidades,
    _infoTecnica,
  ];

    static const _menuTecnico = [
    _inicio,
    _productores,
    _comunidades,
    _sociocultural,
    _fenotipico,
    _mapa,
    _agronomico,
    _ambiental,
    _perfil,
    _paraComunidades,
    _infoTecnica,
  ];

  static const _menuProductor = [
    _inicio,
    _mapa,
    _perfil,
    _registrarDatos,
    _paraComunidades,
    _infoTecnica,
  ];

  static const _menuConsultor = [
    _inicio,
    _mapa,
    _perfil,
    _paraComunidadesConsultor,
    _infoTecnica,
  ];

  static const _menuAdministrador = [
    _inicio,
    _productores,
    _tecnicos,
    _organizacion,
    _comunidades,
    _sociocultural,
    _fenotipico,
    _catalogos,
    _usuarios,
    _perfil,
    _paraComunidadesConsultor,
    _infoTecnica,
  ];

  @override
  void initState() {
    super.initState();
    menuPrincipal = obtenerMenuPorRol();
  }

  List<_MenuItem> obtenerMenuPorRol() {
    switch (widget.rol.trim().toLowerCase()) {
      case 'visualizador':
        return _menuVisualizador;

      case 'tecnico_campo':
        return _menuTecnico;

      case 'investigador':
        return _menuInvestigador;

      case 'productor':
        return _menuProductor;

      case 'consultor':
        return _menuConsultor;

      case 'administrador':
        return _menuAdministrador;

      default:
        return const [_inicio, _perfil];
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

  bool get estaOnline => widget.modoAcceso == ModoAcceso.online;

  void cerrarSesion() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  void seleccionarItem(int index) {
    setState(() {
      indiceSeleccionado = index;
    });

    Navigator.of(context).pop();
  }

  Widget construirItemMenu(_MenuItem item, int index) {
    final seleccionado = indiceSeleccionado == index;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: ListTile(
        onTap: () => seleccionarItem(index),
        selected: seleccionado,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selectedTileColor: verdeSuave,
        leading: Icon(
          item.icono,
          color: seleccionado ? verdeCultivo : textoSecundario,
          size: 22,
        ),
        title: Text(
          item.titulo,
          style: GoogleFonts.spaceMono(
            fontSize: 12,
            fontWeight: seleccionado ? FontWeight.bold : FontWeight.w500,
            color: seleccionado ? verdeCultivo : textoPrincipal,
          ),
        ),
        trailing: seleccionado
            ? Container(
                width: 4,
                height: 24,
                decoration: BoxDecoration(
                  color: doradoMaiz,
                  borderRadius: BorderRadius.circular(10),
                ),
              )
            : null,
      ),
    );
  }

  Widget construirSidebar() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: verdeCultivo,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.eco_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Agromaíz',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 30,
                      color: doradoMaiz,
                    ),
                  ),
                ],
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Divider(color: borde, height: 1),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: fondoInput,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borde),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: verdeSuave,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.account_circle_outlined,
                        color: verdeCultivo,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rol',
                            style: GoogleFonts.spaceMono(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: textoSecundario,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.rol,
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
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Divider(color: borde, height: 1),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: menuPrincipal.length,
                itemBuilder: (context, index) {
                  return construirItemMenu(menuPrincipal[index], index);
                },
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Divider(color: borde, height: 1),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: estaOnline ? verdeSuave : const Color(0xFFF5EBD7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: estaOnline ? verdeCultivo : doradoMaiz,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tituloModo,
                            style: GoogleFonts.spaceMono(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: textoPrincipal,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            descripcionModo,
                            style: GoogleFonts.spaceMono(
                              fontSize: 8,
                              color: textoSecundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: ListTile(
                onTap: cerrarSesion,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: const Icon(
                  Icons.logout_outlined,
                  color: textoSecundario,
                  size: 21,
                ),
                title: Text(
                  'Cerrar sesion',
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: textoPrincipal,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget construirContenido() {
    final String titulo = menuPrincipal[indiceSeleccionado].titulo;

    Widget contenido;

    switch (titulo) {
      case 'Inicio':
        contenido = HomeScreen(usuario: widget.usuario);
        break;

      case 'Productores':
        contenido = ProductoresScreen(rolUsuario: widget.rol);
        break;

      case 'Tecnicos':
        contenido = TecnicosScreen(rolUsuario: widget.rol);

      case 'Organizacion':
        contenido = OrganizacionScreen();
        break;

      case 'Registrar Datos':
        contenido = DatosScreen(usuario: widget.usuario);
        break;

      case 'Mapa':
        contenido = MapaScreen(rol: widget.rol,);
        break;

      case 'Usuarios':
        contenido = UsuariosScreen(rol: widget.rol);
        break;

      default:
        contenido = Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(child: Center(
            child: Text('Contenido de $titulo'),
          )),
        );
        
        break;
    }

    return SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: borde)),
            ),
            child: Row(
              children: [
                Builder(
                  builder: (context) {
                    return IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 40,
                        minHeight: 40,
                      ),
                      onPressed: () {
                        Scaffold.of(context).openDrawer();
                      },
                      icon: const Icon(Icons.menu, color: textoPrincipal),
                    );
                  },
                ),

                const SizedBox(width: 10),

                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: verdeSuave,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    menuPrincipal[indiceSeleccionado].icono,
                    color: verdeCultivo,
                    size: 21,
                  ),
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSerifDisplay(
                          fontSize: 23,
                          color: textoPrincipal,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Agromaiz',
                        style: GoogleFonts.spaceMono(
                          fontSize: 8,
                          fontWeight: FontWeight.w600,
                          color: textoSecundario,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: estaOnline ? verdeSuave : const Color(0xFFF5EBD7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: estaOnline ? verdeCultivo : doradoMaiz,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        estaOnline ? 'Online' : 'Offline',
                        style: GoogleFonts.spaceMono(
                          fontSize: 8,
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

          Expanded(
            child: Container(color: tierra, child: contenido),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: tierra,
      drawer: Drawer(
        backgroundColor: Colors.white,
        width: 310,
        child: construirSidebar(),
      ),
      body: construirContenido(),
    );
  }
}
