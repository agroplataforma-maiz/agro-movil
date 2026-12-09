import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/screens/Mapa_screen.dart';
import 'package:Agromaiz/screens/caracterizacion_fenotipica_screen.dart';
import 'package:Agromaiz/screens/comunidades_screen.dart';
import 'package:Agromaiz/screens/consentimiento_screen.dart';
import 'package:Agromaiz/screens/crear_parcela_screen.dart';
import 'package:Agromaiz/screens/datos_screen.dart';
import 'package:Agromaiz/screens/fenotipico_screen.dart';
import 'package:Agromaiz/screens/login_screen.dart';
import 'package:Agromaiz/screens/miperfil_screen.dart';
import 'package:Agromaiz/screens/germoplasma_screen.dart';
import 'package:Agromaiz/screens/sociocultural_screen.dart';
import 'package:Agromaiz/screens/tecnicos_screen.dart';
import 'package:Agromaiz/screens/usuarios_screen.dart';
import 'package:Agromaiz/screens/organizacion_screen.dart';
import 'package:flutter/material.dart';
import 'package:Agromaiz/screens/home_screen.dart';
import 'package:Agromaiz/screens/productores_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/controllers/theme_controller.dart';
import 'package:Agromaiz/services/connectivity_service.dart';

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
  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;

  Color get verdeCultivo => colores.primary;
  Color get tierra => theme.scaffoldBackgroundColor;
  Color get doradoMaiz => colores.secondary;
  Color get textoPrincipal => colores.onSurface;
  Color get textoSecundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;

  Color get fondoInput => colores.surfaceContainerHighest;
  Color get verdeSuave => colores.primaryContainer;

  Color get offlineSuave => theme.brightness == Brightness.dark
      ? const Color(0xFF3A3020)
      : const Color(0xFFF5EBD7);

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
    icono: Icons.account_box_outlined,
  );

  static const _tecnicos = _MenuItem(
    titulo: 'Tecnicos',
    icono: Icons.theater_comedy,
  );

  static const _organizacion = _MenuItem(
    titulo: 'Organizacion',
    icono: Icons.build_circle,
  );

  static const _comunidades = _MenuItem(
    titulo: 'Comunidades',
    icono: Icons.location_city_outlined,
  );

  static const _sociocultural = _MenuItem(
    titulo: 'Sociocultural',
    icono: Icons.theater_comedy,
  );

  static const _fenotipico= _MenuItem(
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

  static const _crearParcela = _MenuItem(
    titulo: 'Crear parcela',
    icono: Icons.agriculture_outlined,
  );

  static const _registrarDatos = _MenuItem(
    titulo: 'Registrar datos',
    icono: Icons.camera_alt,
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
    titulo: 'Para comunidades',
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

  static const _Monitor = _MenuItem(
    titulo: 'Monitor de Caña',
    icono: Icons.monitor,
  );

  static const _consentimiento = _MenuItem(
    titulo: 'Consentimiento',
    icono: Icons.check,
  );

  //   static const _germoplasma = _MenuItem(
  //   titulo: 'Germoplasma',
  //   icono: Icons.create_rounded,
  // );

  // static const _caracterizacion= _MenuItem(
  //   titulo: 'Caracterizacion',
  //   icono: Icons.format_align_center,
  // );

  static const _menuVisualizador = [
    _inicio,
    _mapa,
    _paraComunidades,
    _perfil,
    _infoTecnica,
  ];

  static const _menuInvitado = [
    _inicio,
    _mapa,
    //_paraComunidades,
    //_infoTecnica
  ];

  static const _menuInvestigador = [
    _inicio,
    _productores,
    _tecnicos,
    _organizacion,
    //_comunidades,
    _sociocultural,
    //_fenotipico,
    _mapa,
    //_consentimiento,
    //_agronomico,
    //_ambiental,
    _perfil,
    //_paraComunidades,
    //_infoTecnica,
  ];

  static const _menuTecnico = [
    _inicio,
    _mapa,
    _crearParcela,
    _registrarDatos,
    _productores,
    _comunidades,
    //_germoplasma,
    //_sociocultural,
    _fenotipico,
    //_caracterizacion,
    //_agronomico,
    //_ambiental,
    _perfil,
    //_paraComunidades,
    //_infoTecnica,
  ];

  static const _menuProductor = [
    _inicio,
    _mapa,
    _crearParcela,
    _registrarDatos,
    _perfil,
    //_paraComunidades,
    //_infoTecnica,
  ];

  static const _menuConsultor = [
    _inicio,
    _mapa,
    _perfil,
    //_paraComunidadesConsultor,
    //_infoTecnica,
  ];

  static const _menuAdministrador = [
    _inicio,
    _productores,
    _tecnicos,
    _organizacion,
    _mapa,
    //_consentimiento,
    //_Monitor,
    //_comunidades,
    _sociocultural,
    //_fenotipico,
    //_catalogos,
    _usuarios,
    _perfil,
    //_paraComunidadesConsultor,
    //_infoTecnica,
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

      case 'invitado':
        return _menuInvitado;

      default:
        return const [_inicio, _perfil];
    }
  }

  String get rolFormateado {
    switch (widget.rol.trim().toLowerCase()) {
      case 'visualizador':
        return 'Visualizador';

      case 'administrador':
        return 'Administrador';

      case 'tecnico_campo':
      case 'tecnico':
        return 'Técnico de campo';

      case 'productor':
        return 'Productor';

      default:
        return widget.rol
            .trim()
            .replaceAll('_', ' ')
            .split(' ')
            .map(
              (palabra) => palabra.isEmpty
                  ? ''
                  : '${palabra[0].toUpperCase()}${palabra.substring(1)}',
            )
            .join(' ');
    }
  }

  bool get estaOnline => widget.modoAcceso == ModoAcceso.online;

  Future<void> cerrarSesion() async {
    await ConnectivityService.instance.detener();

    if (!mounted) return;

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
      color: colores.surface,
      child: SafeArea(
        child: Scrollbar(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 12, 18),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: Image.asset(
                          'lib/assets/Icono_maiz.png',
                          fit: BoxFit.contain,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          'Agromaíz',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 30,
                            color: doradoMaiz,
                          ),
                        ),
                      ),

                      IconButton(
                        tooltip: 'Cerrar menú',
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        icon: Icon(
                          Icons.close,
                          color: textoSecundario,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(color: borde, height: 1),
                ),

                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    width: double.infinity,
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
                          decoration: BoxDecoration(
                            color: verdeSuave,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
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
                                rolFormateado,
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
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(color: borde, height: 1),
                ),

                const SizedBox(height: 8),

                Column(
                  children: [
                    for (int index = 0; index < menuPrincipal.length; index++)
                      construirItemMenu(menuPrincipal[index], index),
                  ],
                ),

                const SizedBox(height: 8),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Divider(color: borde, height: 1),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: ListTile(
                    onTap: cerrarSesion,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(
                      Icons.logout_outlined,
                      color: textoSecundario,
                      size: 21,
                    ),
                    title: Text(
                      'Cerrar sesión',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: textoPrincipal,
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: Icon(
                      ThemeController.of(context).modoOscuro
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      color: textoSecundario,
                    ),
                    title: Text(
                      ThemeController.of(context).modoOscuro
                          ? 'Modo claro'
                          : 'Modo oscuro',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: textoPrincipal,
                      ),
                    ),
                    onTap: () {
                      ThemeController.of(context).alternarTema();
                    },
                  ),
                ),
              ],
            ),
          ),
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
        break;

      case 'Organizacion':
        contenido = OrganizacionScreen(
          rolUsuario: widget.rol,
          usuarioId: widget.usuario.syncId,
        );
        break;

      case 'Crear parcela':
        contenido = CrearParcelaScreen(rol: widget.rol, usuarioId: widget.usuario.syncId);
      break;

      case 'Registrar datos':
        contenido = DatosScreen(usuario: widget.usuario);
        break;

      case 'Mapa':
        contenido = MapaScreen(
          rol: widget.rol,
          usuarioId: widget.usuario.syncId,
        );
        break;

      case 'Usuarios':
        contenido = UsuariosScreen(rol: widget.rol);
        break;

      case 'Mi perfil':
        contenido = MiPerfilScreen();
        break;

      case 'Comunidades':
        contenido = ComunidadesScreen(usuario: widget.usuario);
        break;

      case 'Consentimiento':
        contenido = ConsentimientoScreen();
        break;

      case 'Fenotipico':
        contenido = FenotipicoMenuScreen(usuario: widget.usuario);
        break;

       case 'Sociocultural':
         contenido = SocioculturalScreen();
       break;

      default:
        contenido = Scaffold(
          backgroundColor: colores.surface,
          body: SafeArea(child: Center(child: Text('Contenido de $titulo'))),
        );
        break;
    }

    final esMapa = titulo == 'Mapa';
    final esHorizontal =
        MediaQuery.of(context).orientation == Orientation.landscape;

    if (esMapa && esHorizontal) {
      return contenido;
    }

    return SafeArea(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            decoration: BoxDecoration(
              color: colores.surface,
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
                      icon: Icon(Icons.menu, color: textoPrincipal),
                    );
                  },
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
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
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
        backgroundColor: colores.surface,
        width: 310,
        child: construirSidebar(),
      ),
      body: construirContenido(),
    );
  }
}