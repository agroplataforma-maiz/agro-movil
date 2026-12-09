import 'package:Agromaiz/screens/crear_parcela_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/usuario_model.dart';
import 'mapa_screen.dart';
import 'datos_screen.dart';
import 'productores_screen.dart';
import 'tecnicos_screen.dart';
import 'organizacion_screen.dart';

class HomeScreen extends StatefulWidget {
  final Usuario usuario;

  const HomeScreen({super.key, required this.usuario});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _AccionRapida {
  final IconData icono;
  final String etiqueta;
  final String titulo;
  final String descripcion;
  final VoidCallback onTap;

  const _AccionRapida({
    required this.icono,
    required this.etiqueta,
    required this.titulo,
    required this.descripcion,
    required this.onTap,
  });
}

class _HomeScreenState extends State<HomeScreen> {
  Color get verdeCultivo => Theme.of(context).colorScheme.primary;
  Color get doradoMaiz => Theme.of(context).colorScheme.secondary;
  Color get fondo => Theme.of(context).scaffoldBackgroundColor;
  Color get superficie => Theme.of(context).colorScheme.surface;
  Color get textoPrincipal => Theme.of(context).colorScheme.onSurface;
  Color get textoSecundario => Theme.of(context).colorScheme.onSurfaceVariant;
  Color get borde => Theme.of(context).dividerColor;

  String get _rolBackend => widget.usuario.rol.trim().toLowerCase();

  bool get _esAdministrador => _rolBackend == 'administrador';

  bool get _esInvestigador => _rolBackend == 'investigador';

  bool get _esTecnico => _rolBackend == 'tecnico_campo';

  bool get _esProductor => _rolBackend == 'productor';

  bool get _esVisualizador => _rolBackend == 'visualizador';

  bool get _puedeGestionarFotos => _esProductor || _esTecnico;

  String get _rolVisible {
    switch (_rolBackend) {
      case 'administrador':
        return 'Administrador';
      case 'investigador':
        return 'Investigador';
      case 'tecnico_campo':
        return 'Técnico de campo';
      case 'productor':
        return 'Productor';
      case 'visualizador':
        return 'Visualizador';
      default:
        return 'Usuario';
    }
  }

  String get _descripcionRol {
    if (_esAdministrador) {
      return 'Gestiona técnicos y productores y, cuando sea necesario, crea y monitorea organizaciones.';
    }

    if (_esInvestigador) {
      return 'Gestiona técnicos y productores. La organización es opcional.';
    }

    if (_esTecnico) {
      return 'Gestiona productores, crea sus parcelas y registra información de campo.';
    }

    if (_esProductor) {
      return 'Crea tus parcelas y después registra fotografías y datos de campo.';
    }

    if (_esVisualizador) {
      return 'Acceso principalmente visual: puedes consultar el mapa mientras esperas una asignación de rol.';
    }

    return 'Estas son las acciones disponibles para tu rol.';
  }

  void _crearParcela() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CrearParcelaScreen(
          rol: widget.usuario.rol,
          usuarioId: widget.usuario.syncId,
        ),
      ),
    );
  }

  void _subirFotografias() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DatosScreen(usuario: widget.usuario)),
    );
  }

  void _abrirProductores() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductoresScreen(rolUsuario: widget.usuario.rol),
      ),
    );
  }

  void _abrirTecnicos() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TecnicosScreen(rolUsuario: widget.usuario.rol),
      ),
    );
  }

  void _abrirOrganizacion() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrganizacionScreen(
          rolUsuario: widget.usuario.rol,
          usuarioId: widget.usuario.syncId,
        ),
      ),
    );
  }

  void _abrirMapa() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MapaScreen(
          rol: widget.usuario.rol,
          usuarioId: widget.usuario.syncId,
        ),
      ),
    );
  }

  Future<void> _mostrarGuiaCrearParcela() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colores = Theme.of(dialogContext).colorScheme;

        return Dialog(
          backgroundColor: colores.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 28,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: colores.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.map_outlined,
                        color: colores.primary,
                        size: 25,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '¿Cómo crear una parcela?',
                        style: GoogleFonts.dmSerifDisplay(
                          fontSize: 23,
                          color: colores.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                if (_esTecnico)
                  _pasoGuia(
                    context: dialogContext,
                    numero: '0',
                    titulo: 'Primero necesitas un productor',
                    descripcion:
                        'Las parcelas de un técnico se registran a nombre de un productor. Antes de crearla, asegúrate de tener un productor asignado a tu cargo desde Productores.',
                    icono: Icons.agriculture_outlined,
                  ),
                _pasoGuia(
                  context: dialogContext,
                  numero: '1',
                  titulo: 'Abre la pantalla de registro',
                  descripcion:
                      'Entrarás a la pantalla para registrar la ubicación de tu parcela.',
                  icono: Icons.location_on_outlined,
                ),
                _pasoGuia(
                  context: dialogContext,
                  numero: '2',
                  titulo: 'Marca los puntos',
                  descripcion:
                      'Coloca los puntos sobre el mapa para formar el área de la parcela.',
                  icono: Icons.polyline_outlined,
                ),
                _pasoGuia(
                  context: dialogContext,
                  numero: '3',
                  titulo: 'Rellena el formulario',
                  descripcion:
                      'Cuando tengas los puntos, llena el formulario y oprime la opcion de crear parcela para guardar el registro.',
                  icono: Icons.add_location_alt_outlined,
                ),

                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: colores.secondaryContainer.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colores.secondary.withValues(alpha: .25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: colores.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Consejo: intenta colocar los puntos siguiendo los límites reales de la parcela para obtener una representación más precisa.',
                          style: GoogleFonts.spaceMono(
                            fontSize: 10.5,
                            height: 1.55,
                            color: colores.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      _crearParcela();
                    },
                    icon: const Icon(Icons.map_outlined, size: 19),
                    label: Text(
                      'Ir a crear parcela',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colores.primary,
                      foregroundColor: colores.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(
                      'Ahora no',
                      style: GoogleFonts.spaceMono(
                        fontSize: 10.5,
                        color: colores.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _mostrarGuiaFotografias() async {
    final esTecnico = _esTecnico;

    await _mostrarGuiaAccion(
      titulo: '¿Cómo guardar fotografías?',
      subtitulo:
          'Las fotografías se organizan por agrupaciones que representan la parcela a la que quedarán destinadas.',
      icono: Icons.photo_camera_outlined,
      pasos: [
        {
          'titulo': esTecnico
              ? 'Primero necesitas un productor con parcela'
              : 'Primero necesitas una parcela',
          'descripcion': esTecnico
              ? 'Todo lo que registra un técnico queda relacionado con un productor. Antes de guardar fotografías, asegúrate de tener un productor asignado y que ese productor tenga una parcela registrada.'
              : 'Antes de guardar fotografías, asegúrate de tener una parcela registrada. Las fotografías y sus datos quedarán asociados a ella.',
          'icono': esTecnico
              ? Icons.agriculture_outlined
              : Icons.add_location_alt_outlined,
        },
        {
          'titulo': 'Crea una agrupación de fotografías',
          'descripcion':
              'Dentro de la pantalla de datos crea el espacio o agrupación que utilizarás para reunir las fotografías de una parcela.',
          'icono': Icons.photo_library_outlined,
        },
        {
          'titulo': 'Asigna la parcela',
          'descripcion':
              'Selecciona la parcela del productor que corresponde a esa agrupación. Así queda definido a qué parcela se dirigirán las fotografías que agregues.',
          'icono': Icons.link_outlined,
        },
        {
          'titulo': 'Agrega fotografías y sus datos',
          'descripcion':
              'Puedes ir llenando la agrupación con fotografías y la información de campo correspondiente. El registro funciona aunque no tengas internet.',
          'icono': Icons.add_a_photo_outlined,
        },
        {
          'titulo': 'Sincronización cuando haya internet',
          'descripcion':
              'Las fotografías y datos quedan pendientes localmente y, cuando la aplicación detecta conexión a internet, se envían al servidor para su futura sincronización.',
          'icono': Icons.sync_outlined,
        },
      ],
      onContinuar: _subirFotografias,
    );
  }

  Future<void> _mostrarGuiaAccion({
    required String titulo,
    required String subtitulo,
    required IconData icono,
    required List<Map<String, dynamic>> pasos,
    required VoidCallback onContinuar,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colores = Theme.of(dialogContext).colorScheme;

        return Dialog(
          backgroundColor: colores.surface,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 22,
            vertical: 28,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: colores.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icono, color: colores.primary, size: 25),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        titulo,
                        style: GoogleFonts.dmSerifDisplay(
                          fontSize: 23,
                          color: colores.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  subtitulo,
                  style: GoogleFonts.spaceMono(
                    fontSize: 10.5,
                    height: 1.5,
                    color: colores.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                ...List.generate(
                  pasos.length,
                  (index) => _pasoGuia(
                    context: dialogContext,
                    numero: '${index + 1}',
                    titulo: pasos[index]['titulo'] as String,
                    descripcion: pasos[index]['descripcion'] as String,
                    icono: pasos[index]['icono'] as IconData,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: colores.secondaryContainer.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colores.secondary.withValues(alpha: .25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: colores.secondary,
                        size: 20,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'La pantalla te orienta sobre el orden recomendado. No bloquea las demás funciones disponibles para tu rol.',
                          style: GoogleFonts.spaceMono(
                            fontSize: 10,
                            height: 1.55,
                            color: colores.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      onContinuar();
                    },
                    icon: Icon(icono, size: 19),
                    label: Text(
                      'Continuar',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colores.primary,
                      foregroundColor: colores.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(
                      'Ahora no',
                      style: GoogleFonts.spaceMono(
                        fontSize: 10.5,
                        color: colores.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _pasoGuia({
    required BuildContext context,
    required String numero,
    required String titulo,
    required String descripcion,
    required IconData icono,
  }) {
    final colores = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 45,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colores.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icono, color: colores.primary, size: 20),
                ),
                Positioned(
                  right: 0,
                  top: -4,
                  child: Container(
                    width: 19,
                    height: 19,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colores.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: colores.surface, width: 2),
                    ),
                    child: Text(
                      numero,
                      style: GoogleFonts.spaceMono(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: colores.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 18,
                    color: colores.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  descripcion,
                  style: GoogleFonts.spaceMono(
                    fontSize: 10.5,
                    height: 1.5,
                    color: colores.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _encabezado() {
    final colores = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'AGROMAIZ',
          style: GoogleFonts.spaceMono(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: colores.primary,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '¡Hola!',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 34,
            height: 1.05,
            color: colores.onSurface,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Comienza con una de las acciones rápidas.',
          style: GoogleFonts.spaceMono(
            fontSize: 11,
            height: 1.55,
            color: colores.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: colores.primaryContainer.withValues(alpha: .65),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.person_outline, size: 16, color: colores.primary),
              const SizedBox(width: 7),
              Text(
                _rolVisible,
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: colores.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tarjetaAccion({
    required IconData icono,
    required String etiqueta,
    required String titulo,
    required String descripcion,
    required VoidCallback onTap,
    required String numero,
    bool bloqueada = false,
  }) {
    final colores = Theme.of(context).colorScheme;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      opacity: bloqueada ? .58 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: bloqueada ? null : onTap,
          borderRadius: BorderRadius.circular(21),
          child: Ink(
            decoration: BoxDecoration(
              color: superficie,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(
                color: bloqueada
                    ? borde
                    : colores.primary.withValues(alpha: .22),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .035),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: bloqueada
                              ? colores.surfaceContainerHighest
                              : colores.primaryContainer,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          icono,
                          color: bloqueada
                              ? colores.onSurfaceVariant
                              : colores.primary,
                          size: 24,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: bloqueada
                              ? colores.surfaceContainerHighest
                              : colores.primaryContainer.withValues(alpha: .65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          numero,
                          style: GoogleFonts.spaceMono(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: bloqueada
                                ? colores.onSurfaceVariant
                                : colores.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Text(
                    etiqueta.toUpperCase(),
                    style: GoogleFonts.spaceMono(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: .8,
                      color: bloqueada ? textoSecundario : colores.secondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    titulo,
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 23,
                      color: textoPrincipal,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    descripcion,
                    style: GoogleFonts.spaceMono(
                      fontSize: 10.5,
                      height: 1.55,
                      color: textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Text(
                        bloqueada ? 'No disponible para este rol' : 'Comenzar',
                        style: GoogleFonts.spaceMono(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: bloqueada ? textoSecundario : colores.primary,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        bloqueada
                            ? Icons.lock_outline
                            : Icons.arrow_forward_rounded,
                        size: 17,
                        color: bloqueada ? textoSecundario : colores.primary,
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

  List<_AccionRapida> get _acciones {
    if (_esProductor) {
      return [
        _AccionRapida(
          icono: Icons.add_location_alt_outlined,
          etiqueta: 'Paso 1',
          titulo: 'Crear parcela',
          descripcion:
              'Crea primero una parcela. Después podrás registrar fotografías y datos asociados a ella.',
          onTap: _mostrarGuiaCrearParcela,
        ),
        _AccionRapida(
          icono: Icons.photo_camera_outlined,
          etiqueta: 'Paso 2',
          titulo: 'Guardar fotografías',
          descripcion:
              'Cuando ya tengas una parcela, selecciona esa parcela y guarda sus fotografías localmente para la próxima sincronización.',
          onTap: _mostrarGuiaFotografias,
        ),
      ];
    }

    if (_esTecnico) {
      return [
        _AccionRapida(
          icono: Icons.agriculture_outlined,
          etiqueta: 'Paso 1',
          titulo: 'Gestionar productores',
          descripcion:
              'Primero necesitas tener un productor a tu cargo. Regístralo o gestiona su asignación desde esta pantalla.',
          onTap: _abrirProductores,
        ),
        _AccionRapida(
          icono: Icons.add_location_alt_outlined,
          etiqueta: 'Paso 2',
          titulo: 'Crear parcela',
          descripcion:
              'Con un productor asignado, crea una parcela desde el minimapa. La parcela quedará asociada a ese productor.',
          onTap: _mostrarGuiaCrearParcela,
        ),
        _AccionRapida(
          icono: Icons.photo_camera_outlined,
          etiqueta: 'Paso 3',
          titulo: 'Guardar fotografías',
          descripcion:
              'Después de tener una parcela, agrega sus fotografías y conserva los datos localmente para sincronizarlos después.',
          onTap: _mostrarGuiaFotografias,
        ),
      ];
    }

    if (_esInvestigador) {
      return [
        _AccionRapida(
          icono: Icons.engineering_outlined,
          etiqueta: 'Paso 1',
          titulo: 'Gestionar técnicos',
          descripcion:
              'Registra técnicos y consulta las asignaciones necesarias para organizar el trabajo de campo.',
          onTap: _abrirTecnicos,
        ),
        _AccionRapida(
          icono: Icons.agriculture_outlined,
          etiqueta: 'Paso 2',
          titulo: 'Gestionar productores',
          descripcion:
              'Registra productores y utiliza esta pantalla para consultar o realizar asignaciones según tus permisos.',
          onTap: _abrirProductores,
        ),
        _AccionRapida(
          icono: Icons.business_outlined,
          etiqueta: 'Opcional',
          titulo: 'Organización',
          descripcion:
              'Monitorea tu organización, visualiza los miembros registrados y agrega nuevos integrantes. Los investigadores no pueden crear organizaciones.',
          onTap: _abrirOrganizacion,
        ),
      ];
    }

    if (_esAdministrador) {
      return [
        _AccionRapida(
          icono: Icons.engineering_outlined,
          etiqueta: 'Paso 1',
          titulo: 'Gestionar técnicos',
          descripcion:
              'Registra primero los técnicos de campo. Los necesitas para poder asignarles productores posteriormente.',
          onTap: _abrirTecnicos,
        ),
        _AccionRapida(
          icono: Icons.agriculture_outlined,
          etiqueta: 'Paso 2',
          titulo: 'Gestionar productores',
          descripcion:
              'Registra productores y después asígnalos a los técnicos disponibles.',
          onTap: _abrirProductores,
        ),
        _AccionRapida(
          icono: Icons.business_outlined,
          etiqueta: 'Paso 3 · Opcional',
          titulo: 'Organización',
          descripcion:
              'Puedes crear una organización, asignar al investigador dueño al crearla y visualizar las organizaciones e investigadores registrados.',
          onTap: _abrirOrganizacion,
        ),
      ];
    }

    return [
      _AccionRapida(
        icono: Icons.map_outlined,
        etiqueta: 'Consulta',
        titulo: 'Ver mapa',
        descripcion:
            'Explora el mapa. Este acceso es principalmente visual y no propone acciones de creación.',
        onTap: _abrirMapa,
      ),
    ];
  }

  Widget _separadorOpcion() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: Divider(color: borde, height: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '${_acciones.length} ACCIONES PARA TU ROL',
              style: GoogleFonts.spaceMono(
                fontSize: 8.5,
                fontWeight: FontWeight.bold,
                letterSpacing: .5,
                color: textoSecundario,
              ),
            ),
          ),
          Expanded(child: Divider(color: borde, height: 1)),
        ],
      ),
    );
  }

  Widget _notaRol() {
    final colores = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colores.primary.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colores.primary.withValues(alpha: .13)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colores.primaryContainer,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              _esVisualizador
                  ? Icons.visibility_outlined
                  : Icons.route_outlined,
              color: colores.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Orden recomendado',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 18,
                    color: textoPrincipal,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _descripcionRol,
                  style: GoogleFonts.spaceMono(
                    fontSize: 9.5,
                    height: 1.55,
                    color: textoSecundario,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _notaFotografias() {
    if (_puedeGestionarFotos) {
      return const SizedBox.shrink();
    }

    final colores = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colores.surfaceContainerHighest.withValues(alpha: .65),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borde),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: colores.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'La captura de fotografías está pensada para productores y técnicos de campo y se realiza sobre una parcela existente.',
              style: GoogleFonts.spaceMono(
                fontSize: 9.5,
                height: 1.5,
                color: colores.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).width;
    final esPantallaAmplia = ancho >= 700;
    final acciones = _acciones;

    return Scaffold(
      backgroundColor: fondo,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            esPantallaAmplia ? 34 : 18,
            20,
            esPantallaAmplia ? 34 : 18,
            30,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _encabezado(),
                  const SizedBox(height: 24),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: verdeCultivo,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '1',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Funciones rápidas',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 25,
                            color: textoPrincipal,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(left: 44),
                    child: Text(
                      'Acciones ordenadas según tu rol y las dependencias habituales del trabajo.',
                      style: GoogleFonts.spaceMono(
                        fontSize: 10.5,
                        height: 1.5,
                        color: textoSecundario,
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),

                  if (esPantallaAmplia)
                    Wrap(
                      spacing: 13,
                      runSpacing: 13,
                      children: [
                        for (final accion in acciones)
                          SizedBox(
                            width: (850 - 13) / 2,
                            child: _tarjetaAccion(
                              icono: accion.icono,
                              etiqueta: accion.etiqueta,
                              titulo: accion.titulo,
                              descripcion: accion.descripcion,
                              numero: '${acciones.indexOf(accion) + 1}'.padLeft(
                                2,
                                '0',
                              ),
                              onTap: accion.onTap,
                            ),
                          ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        for (int i = 0; i < acciones.length; i++) ...[
                          _tarjetaAccion(
                            icono: acciones[i].icono,
                            etiqueta: acciones[i].etiqueta,
                            titulo: acciones[i].titulo,
                            descripcion: acciones[i].descripcion,
                            numero: '${i + 1}'.padLeft(2, '0'),
                            onTap: acciones[i].onTap,
                          ),
                          if (i < acciones.length - 1)
                            const SizedBox(height: 12),
                        ],
                      ],
                    ),

                  _notaFotografias(),
                  const SizedBox(height: 22),
                  _separadorOpcion(),
                  _notaRol(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
