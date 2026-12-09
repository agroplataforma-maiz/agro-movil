import 'dart:io';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/widgets/selector_general_widget.dart';
import 'package:Agromaiz/models/comunidad_model.dart';
import 'package:Agromaiz/models/ubicacion_model.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/models/raza_maiz_model.dart';
import 'package:Agromaiz/models/color_grano_model.dart';
import 'package:Agromaiz/models/estado_conservacion_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/screens/camara_screen.dart';
import 'package:Agromaiz/screens/ficha_tecnica_screen.dart';
import 'package:Agromaiz/models/imagen_germoplasma_model.dart';
import 'package:Agromaiz/models/imagen_germoplasma_servidor_model.dart';
import 'package:Agromaiz/repo/imagen_germoplasma_repo.dart';
import 'package:Agromaiz/services/sync_service.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:Agromaiz/repo/comunidad_pendiente_repo.dart';
import 'package:Agromaiz/models/tipo_comunidad_model.dart';
import 'package:Agromaiz/services/connectivity_service.dart';
//import 'package:Agromaiz/widgets/menu_paginas_agromaiz_widget.dart';
import 'package:Agromaiz/widgets/barra_navegacion_widget.dart';

class GermoplasmaScreen extends StatefulWidget {
  const GermoplasmaScreen({super.key, required this.usuario});

  final Usuario usuario;

  @override
  State<GermoplasmaScreen> createState() => _GermoplasmaScreenState();
}

class _GermoplasmaScreenState extends State<GermoplasmaScreen> {
  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;

  Color get verdeCultivo => colores.primary;
  Color get tierra => theme.scaffoldBackgroundColor;
  Color get doradoMaiz => colores.tertiary;
  Color get textoPrincipal => colores.onSurface;
  Color get textoSecundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;
  Color get verdeSuave => colores.primaryContainer;
  Color get fondoInput => colores.surfaceContainerHighest;
  Color get sobreVerde => colores.onPrimary;
  Color get sobreVerdeSuave => colores.onPrimaryContainer;
  Color get doradoSuave => colores.tertiaryContainer;
  Color get sobreDoradoSuave => colores.onTertiaryContainer;
  final ApiService _apiService = ApiService();
  int paginaActual = 0; // 0: formulario, 1: registros

  List<ComunidadModel> comunidades = [];
  bool cargandoGermoplasma = false;
  bool guardandoGermoplasma = false;
  GermoplasmaModel? _germoplasmaEnEdicion;
  bool _ubicacionCambiadaEnEdicion = false;
  final Set<String> _eliminandoGermoplasmas = {};
  final Set<String> _procesandoImagenes = {};

  List<GermoplasmaModel> germoplasmas = [];
  List<UbicacionModel> ubicacionesParcela = [];
  List<UbicacionModel> ubicacionesGermoplasma = [];
  List<Map<String, dynamic>> tecnicos = [];
  List<RazaMaizModel> razasMaiz = [];
  RazaMaizModel? razaMaizSeleccionada;
  bool cargandoRazasMaiz = false;
  List<ColorGranoModel> coloresGrano = [];
  ColorGranoModel? colorGranoSeleccionado;
  bool cargandoColoresGrano = false;
  List<EstadoConservacionModel> estadosConservacion = [];
  EstadoConservacionModel? estadoConservacionSeleccionado;
  bool cargandoEstadosConservacion = false;
  File? fotoGermoplasma;
  final ImagenGermoplasmaRepository _imagenesGermoplasmaRepo =
      ImagenGermoplasmaRepository();
  final TextEditingController descripcionImagenGermoplasmaController =
      TextEditingController();
  final Set<String> germoplasmasExpandidos = {};
  final Map<String, bool> cargandoImagenesServidor = {};
  final Map<String, List<ImagenGermoplasmaServidorModel>>
  imagenesServidorPorGermoplasma = {};
  final Map<String, String> erroresImagenesServidor = {};

  final TextEditingController identificadorGermoplasmaController =
      TextEditingController();
  final TextEditingController codigoAccesionController =
      TextEditingController();
  final TextEditingController nombreAsignadoProductorController =
      TextEditingController();
  final TextEditingController nombreLocalController = TextEditingController();
  final TextEditingController nombreLenguaGermoplasmaController =
      TextEditingController();
  final TextEditingController razaIdController = TextEditingController();
  final TextEditingController colorGranoIdController = TextEditingController();
  final TextEditingController cicloVegetativoController =
      TextEditingController();
  final TextEditingController duracionDiasController = TextEditingController();
  final TextEditingController estadoConservacionIdController =
      TextEditingController();
  final TextEditingController origenMuestraIdController =
      TextEditingController();
  final TextEditingController notasGermoplasmaController =
      TextEditingController();
  LatLng? ubicacionSeleccionadaGermoplasma;
  bool _obteniendoUbicacion = false;
  static const LatLng centroInicial = LatLng(21.95, -99.00);
  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  @override
  void dispose() {
    identificadorGermoplasmaController.dispose();
    codigoAccesionController.dispose();
    nombreAsignadoProductorController.dispose();
    nombreLocalController.dispose();
    nombreLenguaGermoplasmaController.dispose();
    razaIdController.dispose();
    colorGranoIdController.dispose();
    cicloVegetativoController.dispose();
    duracionDiasController.dispose();
    estadoConservacionIdController.dispose();
    origenMuestraIdController.dispose();
    notasGermoplasmaController.dispose();
    descripcionImagenGermoplasmaController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _leerOffline(String tabla) async {
    final db = await AgroDatabase.instance.database;
    final existe = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
      [tabla],
    );
    if (existe.isEmpty) return [];
    return db.query(tabla);
  }

  Map<String, dynamic> _filaOffline(Map<String, dynamic> fila) {
    final m = Map<String, dynamic>.from(fila);
    for (final campo in [
      'activo',
      'presencia_maiz_nativo',
      'presencia_historica_maiz',
      'es_nativo',
    ]) {
      if (m[campo] is int) m[campo] = m[campo] == 1;
    }
    if (m.containsKey('tags_json')) {
      final tags = m.remove('tags_json');
      try {
        m['tags'] = tags == null ? <dynamic>[] : jsonDecode(tags.toString());
      } catch (_) {
        m['tags'] = <dynamic>[];
      }
    }
    return m;
  }

  Future<List<T>> _modelosOffline<T>(
    String tabla,
    T Function(Map<String, dynamic>) convertir,
  ) async {
    final resultado = <T>[];
    for (final fila in await _leerOffline(tabla)) {
      try {
        resultado.add(convertir(_filaOffline(fila)));
      } catch (e) {
        debugPrint('Registro inválido en $tabla: $e');
      }
    }
    return resultado;
  }

  Future<void> cargarDatos() async {
    if (mounted) setState(() => cargandoGermoplasma = true);
    try {
      final localesComunidad = await _modelosOffline(
        'comunidades_offline',
        ComunidadModel.fromJson,
      );
      final localesGermoplasma = await _modelosOffline(
        'germoplasmas_offline',
        GermoplasmaModel.fromJson,
      );
      final ubicacionesLocal = await _modelosOffline(
        'ubicaciones_offline',
        UbicacionModel.fromJson,
      );
      final razasLocal = await _modelosOffline(
        'catalogos_raza_maiz',
        RazaMaizModel.fromJson,
      );
      final coloresLocal = await _modelosOffline(
        'catalogos_color_grano',
        ColorGranoModel.fromJson,
      );
      final estadosLocal = await _modelosOffline(
        'catalogos_estado_conservacion',
        EstadoConservacionModel.fromJson,
      );
      final pendientes = await ComunidadPendienteRepo().obtener(
        widget.usuario.syncId,
      );
      final comunidadesPendientes = <ComunidadModel>[];
      for (final fila in pendientes) {
        try {
          final datos = Map<String, dynamic>.from(
            jsonDecode(fila['comunidad_json'] as String) as Map,
          );
          datos['id'] = fila['id_local'].toString();
          datos['activo'] = true;
          comunidadesPendientes.add(ComunidadModel.fromJson(datos));
        } catch (e) {
          debugPrint('Comunidad pendiente inválida: $e');
        }
      }
      if (mounted)
        setState(() {
          comunidades = [...comunidadesPendientes, ...localesComunidad];
          germoplasmas = localesGermoplasma;
          ubicacionesGermoplasma = ubicacionesLocal;
          razasMaiz = razasLocal;
          coloresGrano = coloresLocal;
          estadosConservacion = estadosLocal;
          cargandoGermoplasma = false;
        });
    } catch (e) {
      debugPrint('Error cargando germoplasma offline: $e');
    }
    await Future.wait([
      cargarColoresGrano(),
      cargarEstadosConservacion(),
      cargarRazasMaiz(),
    ]);
    try {
      final remotas = await _apiService.obtenerComunidades();
      if (mounted)
        setState(() {
          final pendientes = comunidades
              .where((c) => c.id?.startsWith('local_') == true)
              .toList();
          comunidades = [...pendientes, ...remotas];
        });
    } catch (e) {
      debugPrint('Comunidades servidor no disponibles: $e');
    }
    try {
      final ubicaciones = await _apiService.obtenerUbicaciones();
      if (mounted) setState(() => ubicacionesGermoplasma = ubicaciones);
    } catch (e) {
      debugPrint('Ubicaciones servidor no disponibles: $e');
    }
    try {
      final listaTecnicos = await _apiService.obtenerTecnicos();
      if (mounted) setState(() => tecnicos = listaTecnicos);
    } catch (e) {
      debugPrint('Técnicos servidor no disponibles: $e');
    }
    try {
      final remotos = await _apiService.obtenerGermoplasmas();
      if (mounted) setState(() => germoplasmas = remotos);
    } catch (e) {
      debugPrint('Germoplasmas servidor no disponibles: $e');
    }
    if (mounted) setState(() => cargandoGermoplasma = false);
  }

  Future<void> cargarRazasMaiz() async {
    if (mounted) setState(() => cargandoRazasMaiz = true);
    try {
      final datos = await _apiService.obtenerRazasMaiz();
      if (!mounted) return;
      setState(() {
        razasMaiz = datos;
        cargandoRazasMaiz = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => cargandoRazasMaiz = false);
      debugPrint(
        'Catálogo de razas no disponible en red; usando copia local: $e',
      );
    }
  }

  Future<void> cargarColoresGrano() async {
    if (mounted) setState(() => cargandoColoresGrano = true);
    try {
      final datos = await _apiService.obtenerColoresGrano();
      if (!mounted) return;
      setState(() {
        coloresGrano = datos;
        cargandoColoresGrano = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => cargandoColoresGrano = false);
      debugPrint('Catálogo no disponible en red: $e');
    }
  }

  Future<void> cargarEstadosConservacion() async {
    if (mounted) setState(() => cargandoEstadosConservacion = true);
    try {
      final datos = await _apiService.obtenerEstadosConservacion();
      if (!mounted) return;
      setState(() {
        estadosConservacion = datos;
        cargandoEstadosConservacion = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => cargandoEstadosConservacion = false);
      debugPrint('Catálogo no disponible en red: $e');
    }
  }

  Widget campoColorGranoDropdown() {
    return SelectorGeneral(
      titulo: 'Color del grano',
      icono: Icons.palette_outlined,
      valor: colorGranoSeleccionado?.id.toString(),
      opciones: coloresGrano
          .map((c) => OpcionSelector(c.id.toString(), c.nombre))
          .toList(),
      permitirLimpiar: true,
      onChanged: (valor) {
        if (guardandoGermoplasma || cargandoColoresGrano) return;
        setState(() {
          colorGranoSeleccionado = valor == null
              ? null
              : coloresGrano.firstWhere((c) => c.id.toString() == valor);
          colorGranoIdController.text = valor ?? '';
        });
      },
    );
  }

  Widget campoEstadoConservacionDropdown() {
    return SelectorGeneral(
      titulo: 'Estado de conservación',
      icono: Icons.health_and_safety_outlined,
      valor: estadoConservacionSeleccionado?.id.toString(),
      opciones: estadosConservacion
          .map((e) => OpcionSelector(e.id.toString(), e.nombre))
          .toList(),
      permitirLimpiar: true,
      onChanged: (valor) {
        if (guardandoGermoplasma || cargandoEstadosConservacion) return;
        setState(() {
          estadoConservacionSeleccionado = valor == null
              ? null
              : estadosConservacion.firstWhere((e) => e.id.toString() == valor);
          estadoConservacionIdController.text = valor ?? '';
        });
      },
    );
  }

  Widget campoRazaMaizDropdown() {
    return SelectorGeneral(
      titulo: 'Raza de maíz',
      icono: Icons.grass_rounded,
      valor: razaMaizSeleccionada?.id.toString(),
      opciones: razasMaiz
          .map((r) => OpcionSelector(r.id.toString(), r.nombre))
          .toList(),
      permitirLimpiar: true,
      onChanged: (valor) {
        if (guardandoGermoplasma || cargandoRazasMaiz) return;
        setState(() {
          razaMaizSeleccionada = valor == null
              ? null
              : razasMaiz.firstWhere((r) => r.id.toString() == valor);
          razaIdController.text = valor ?? '';
        });
      },
    );
  }

  String? get userIdActual {
    try {
      return widget.usuario.syncId;
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic>? get tecnicoActual {
    final userId = userIdActual;
    if (userId == null || userId.isEmpty) return null;

    for (final tecnico in tecnicos) {
      if (tecnico['user_id']?.toString() == userId &&
          tecnico['rol']?.toString() == 'tecnico_campo' &&
          tecnico['activo'] == true &&
          tecnico['id'] != null) {
        return tecnico;
      }
    }

    return null;
  }

  String nombreUbicacion(UbicacionModel ubicacion) {
    final nombre = ubicacion.nombre.trim();
    if (nombre.isNotEmpty) return nombre;
    return '${ubicacion.latitud.toStringAsFixed(5)}, ${ubicacion.longitud.toStringAsFixed(5)}';
  }

  Future<void> capturarFotoGermoplasma() async {
    final File? foto = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (_) => const CamaraScreen()),
    );
    if (foto == null || !mounted) return;
    setState(() => fotoGermoplasma = foto);
  }

  Future<void> seleccionarFotoGaleriaGermoplasma() async {
    if (guardandoGermoplasma) return;
    try {
      final imagen = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (imagen == null) return;

      final directorio = await getApplicationSupportDirectory();
      final carpeta = Directory('${directorio.path}/germoplasma_fotos');
      if (!await carpeta.exists()) await carpeta.create(recursive: true);
      final extension = imagen.path.split('.').last.toLowerCase();
      final nombre =
          'germoplasma_${DateTime.now().microsecondsSinceEpoch}.$extension';
      final foto = await File(imagen.path).copy('${carpeta.path}/$nombre');
      if (!mounted) return;
      setState(() => fotoGermoplasma = foto);
    } catch (e) {
      if (mounted) mostrarMensaje('No se pudo seleccionar la fotografía: $e');
    }
  }

  Future<void> guardarFotosGermoplasmaPendientes(String germoplasmaId) async {
    final foto = fotoGermoplasma;
    if (foto != null) {
      final nombre = foto.path.split(Platform.pathSeparator).last;
      final pesoKb = (await foto.length() / 1024).ceil();
      await _imagenesGermoplasmaRepo.guardar(
        ImagenGermoplasmaModel(
          germoplasmaId: germoplasmaId,
          usuarioId: widget.usuario.syncId,
          rutaArchivo: foto.path,
          nombreArchivo: nombre,
          subtipo: 'germoplasma',
          descripcion:
              descripcionImagenGermoplasmaController.text.trim().isEmpty
              ? null
              : descripcionImagenGermoplasmaController.text.trim(),
          fechaCreacion: DateTime.now().toIso8601String(),
          pesoKb: pesoKb,
        ),
      );
    }
    fotoGermoplasma = null;
    descripcionImagenGermoplasmaController.clear();
    await SyncService.instance.sincronizarImagenesGermoplasma(
      widget.usuario.syncId,
    );
  }

  Future<void> crearGermoplasma() async {
    FocusScope.of(context).unfocus();

    final tecnico = tecnicoActual;
    final comunidad = comunidadSeleccionadaGermoplasma;
    final punto = ubicacionSeleccionadaGermoplasma;
    final identificador = identificadorGermoplasmaController.text
        .trim()
        .toUpperCase();
    final codigo = codigoAccesionController.text.trim().toUpperCase();

    if (identificador.isEmpty) {
      mostrarMensaje('Captura el identificador único del germoplasma.');
      return;
    }

    if (comunidad == null || comunidad.id == null || comunidad.id!.isEmpty) {
      mostrarMensaje('Selecciona una comunidad.');
      return;
    }

    if (punto == null) {
      mostrarMensaje('Marca en el mapa la ubicación del germoplasma.');
      return;
    }

    if (tecnico == null || tecnico['id'] == null) {
      mostrarMensaje(
        'No se encontró el técnico de campo asociado al usuario actual.',
      );
      return;
    }

    if (nombreLocalController.text.trim().isEmpty) {
      mostrarMensaje('Completa el nombre local del germoplasma.');
      return;
    }

    setState(() => guardandoGermoplasma = true);

    String? ubicacionCreadaId;

    try {
      final ubicacion = await _apiService.crearUbicacion(
        nombre: nombreLocalController.text.trim(),
        descripcion:
            'Ubicación geográfica del germoplasma ${codigo.isEmpty ? '' : codigo}',
        latitud: punto.latitude,
        longitud: punto.longitude,
        municipioId: comunidad.municipioId,
        tipoUbicacion: 'germoplasma',
      );

      ubicacionCreadaId = ubicacion.id;

      final germoplasma = GermoplasmaModel(
        identificador: identificador,
        codigoAccesion: codigo,
        nombreLocal: nombreLocalController.text.trim(),
        nombreAsignadoProductor: nombreAsignadoProductorController.text.trim(),
        nombreLenguaOrig: null,
        razaId: razaMaizSeleccionada?.id,
        colorGranoId: colorGranoSeleccionado?.id,
        cicloVegetativo: cicloVegetativoController.text.trim().isEmpty
            ? 'precoz'
            : cicloVegetativoController.text.trim(),
        duracionDias: null,
        estadoConservacionId: estadoConservacionSeleccionado?.id,
        origenMuestraId: null,
        comunidadId: comunidad.id!,
        ubicacionId: ubicacion.id,
        tecnicoId: tecnico['user_id'].toString(),
        productorId: null,
        fuenteId: null,
        notas: notasGermoplasmaController.text.trim(),
        estado: 'activo',
        fechaRegistro: DateTime.now().toIso8601String().substring(0, 10),
      );

      final creado = await _apiService.crearGermoplasma(germoplasma);

      if (creado.id != null && fotoGermoplasma != null) {
        await guardarFotosGermoplasmaPendientes(creado.id!);
      }

      if (!mounted) return;

      setState(() {
        germoplasmas.insert(0, creado);
        limpiarFormularioGermoplasma();
        paginaActual = 1;
      });

      mostrarMensaje('Germoplasma y ubicación registrados correctamente.');
    } catch (e) {
      if (ubicacionCreadaId != null) {
        try {
          await _apiService.eliminarUbicacion(ubicacionCreadaId!);
        } catch (_) {}
      }
      if (!mounted) return;
      mostrarMensaje('No se pudo registrar el germoplasma: $e');
    } finally {
      if (mounted) setState(() => guardandoGermoplasma = false);
    }
  }

  ComunidadModel? comunidadSeleccionadaGermoplasma;

  void limpiarFormularioGermoplasma() {
    _germoplasmaEnEdicion = null;
    _ubicacionCambiadaEnEdicion = false;
    fotoGermoplasma = null;
    descripcionImagenGermoplasmaController.clear();
    identificadorGermoplasmaController.clear();
    codigoAccesionController.clear();
    nombreAsignadoProductorController.clear();
    nombreLocalController.clear();
    nombreLenguaGermoplasmaController.clear();
    razaIdController.clear();
    razaMaizSeleccionada = null;
    colorGranoSeleccionado = null;
    colorGranoIdController.clear();
    cicloVegetativoController.clear();
    duracionDiasController.clear();
    estadoConservacionIdController.clear();
    estadoConservacionSeleccionado = null;
    origenMuestraIdController.clear();
    notasGermoplasmaController.clear();
    comunidadSeleccionadaGermoplasma = null;
    cicloVegetativoController.text = 'precoz';
    ubicacionSeleccionadaGermoplasma = null;
  }

  Widget campoGermoplasmaTexto(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    bool obligatorio = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          obligatorio ? '$label *' : label,
          style: GoogleFonts.spaceMono(
            fontSize: 10,
            color: textoSecundario,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: TextCapitalization.sentences,
          style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
          decoration: decoracionInput(label, hint: hint),
        ),
      ],
    );
  }

  Widget campoGermoplasmaDropdownCiclo() {
    const opciones = ['precoz', 'intermedio', 'tardio'];
    return SelectorGeneral(
      titulo: 'Ciclo vegetativo',
      icono: Icons.autorenew_rounded,
      valor: opciones.contains(cicloVegetativoController.text)
          ? cicloVegetativoController.text
          : 'precoz',
      opciones: const [
        OpcionSelector('precoz', 'Precoz'),
        OpcionSelector('intermedio', 'Intermedio'),
        OpcionSelector('tardio', 'Tardío'),
      ],
      onChanged: (valor) {
        if (valor == null || guardandoGermoplasma) return;
        setState(() => cicloVegetativoController.text = valor);
      },
    );
  }

  Widget campoGermoplasmaDropdownComunidad() {
    final disponibles = comunidades
        .where((c) => c.id != null && c.activo)
        .toList();
    return SelectorGeneral(
      titulo: 'Comunidad',
      icono: Icons.groups_2_outlined,
      obligatorio: true,
      valor: comunidadSeleccionadaGermoplasma?.id,
      opciones: disponibles
          .map((c) => OpcionSelector(c.id!, c.nombre))
          .toList(),
      onChanged: (valor) {
        if (guardandoGermoplasma) return;
        setState(() {
          comunidadSeleccionadaGermoplasma = valor == null
              ? null
              : disponibles.firstWhere((c) => c.id == valor);
        });
      },
    );
  }

  Future<void> _seleccionarUbicacionEnMapa() async {
    FocusScope.of(context).unfocus();
    if (guardandoGermoplasma) return;

    LatLng? seleccionTemporal = ubicacionSeleccionadaGermoplasma;
    final seleccion = await showDialog<LatLng>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, actualizarDialogo) => Dialog(
          insetPadding: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Seleccionar ubicación',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 23,
                    color: textoPrincipal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Toca el mapa para colocar el marcador.',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    color: textoSecundario,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 340,
                  width: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: FlutterMap(
                      options: MapOptions(
                        initialCenter: seleccionTemporal ?? centroInicial,
                        initialZoom: seleccionTemporal == null ? 9.5 : 15,
                        onTap: (_, punto) {
                          actualizarDialogo(() => seleccionTemporal = punto);
                        },
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.agromaiz.app',
                        ),
                        RichAttributionWidget(
                          attributions: [
                            TextSourceAttribution('OpenStreetMap contributors'),
                          ],
                        ),
                        if (seleccionTemporal != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: seleccionTemporal!,
                                width: 50,
                                height: 58,
                                child: Icon(
                                  Icons.location_pin,
                                  size: 50,
                                  color: verdeCultivo,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (seleccionTemporal != null)
                  Text(
                    '${seleccionTemporal!.latitude.toStringAsFixed(6)}, '
                    '${seleccionTemporal!.longitude.toStringAsFixed(6)}',
                    style: GoogleFonts.spaceMono(fontSize: 11),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Cancelar'),
                      ),
                    ),
                    Expanded(
                      child: FilledButton(
                        onPressed: seleccionTemporal == null
                            ? null
                            : () => Navigator.pop(
                                dialogContext,
                                seleccionTemporal,
                              ),
                        child: const Text('Confirmar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (!mounted || seleccion == null) return;
    if (_germoplasmaEnEdicion != null) _ubicacionCambiadaEnEdicion = true;
    setState(() => ubicacionSeleccionadaGermoplasma = seleccion);
  }

  Future<void> _usarUbicacionActual() async {
    FocusScope.of(context).unfocus();
    if (_obteniendoUbicacion || guardandoGermoplasma) return;
    setState(() => _obteniendoUbicacion = true);

    try {
      final habilitado = await Geolocator.isLocationServiceEnabled();
      if (!habilitado) {
        mostrarMensaje('Activa la ubicación (GPS) del teléfono.');
        return;
      }

      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied) {
        mostrarMensaje('Se necesita permiso para obtener tu ubicación.');
        return;
      }
      if (permiso == LocationPermission.deniedForever) {
        mostrarMensaje(
          'Permiso de ubicación bloqueado. Habilítalo en Ajustes de la aplicación.',
        );
        return;
      }

      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      setState(() {
        ubicacionSeleccionadaGermoplasma = LatLng(
          posicion.latitude,
          posicion.longitude,
        );
        if (_germoplasmaEnEdicion != null) _ubicacionCambiadaEnEdicion = true;
      });
      mostrarMensaje('Ubicación actual seleccionada correctamente.');
    } catch (e) {
      if (mounted) {
        mostrarMensaje('No se pudo obtener la ubicación actual: $e');
      }
    } finally {
      if (mounted) setState(() => _obteniendoUbicacion = false);
    }
  }

  Widget mapaUbicacionGermoplasma() {
    final punto = ubicacionSeleccionadaGermoplasma;
    final deshabilitado = guardandoGermoplasma || _obteniendoUbicacion;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ubicación del germoplasma',
          style: GoogleFonts.spaceMono(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: textoPrincipal,
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: deshabilitado ? null : _seleccionarUbicacionEnMapa,
          icon: const Icon(Icons.map_outlined),
          label: const Text('Seleccionar en el mapa'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: deshabilitado ? null : _usarUbicacionActual,
          icon: _obteniendoUbicacion
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
          label: Text(
            _obteniendoUbicacion
                ? 'Obteniendo ubicación...'
                : 'Usar mi ubicación actual',
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: punto == null ? fondoInput : verdeSuave,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                punto == null
                    ? Icons.location_off_outlined
                    : Icons.check_circle_outline,
                color: punto == null ? textoSecundario : verdeCultivo,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  punto == null
                      ? 'Selecciona un punto en el mapa o utiliza tu ubicación actual.'
                      : 'Ubicación seleccionada\n'
                            'Latitud: ${punto.latitude.toStringAsFixed(6)}\n'
                            'Longitud: ${punto.longitude.toStringAsFixed(6)}',
                  style: GoogleFonts.spaceMono(
                    fontSize: 9.5,
                    color: textoPrincipal,
                    height: 1.55,
                  ),
                ),
              ),
              if (punto != null)
                IconButton(
                  tooltip: 'Quitar ubicación',
                  onPressed: deshabilitado
                      ? null
                      : () => setState(
                          () => ubicacionSeleccionadaGermoplasma = null,
                        ),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> cargarImagenesServidorGermoplasma(
    GermoplasmaModel germoplasma,
  ) async {
    final id = germoplasma.id;
    if (id == null || id.isEmpty) return;
    setState(() {
      cargandoImagenesServidor[id] = true;
      erroresImagenesServidor.remove(id);
    });
    try {
      final imagenes = await _apiService.obtenerImagenesGermoplasma(id);
      if (!mounted) return;
      setState(() {
        imagenesServidorPorGermoplasma[id] = imagenes;
        cargandoImagenesServidor[id] = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        cargandoImagenesServidor[id] = false;
        erroresImagenesServidor[id] = e.toString();
      });
    }
  }

  String _nombreComunidadGermoplasma(GermoplasmaModel germoplasma) {
    for (final item in comunidades) {
      if (item.id == germoplasma.comunidadId) return item.nombre;
    }
    return 'Comunidad';
  }

  String _nombreCatalogoPorId<T>(
    List<T> lista,
    int? id,
    String Function(T) obtenerNombre,
    int? Function(T) obtenerId,
  ) {
    if (id == null) return 'Sin registrar';
    for (final elemento in lista) {
      if (obtenerId(elemento) == id) return obtenerNombre(elemento);
    }
    return 'ID $id';
  }

  Future<void> abrirFichaTecnicaGermoplasma(
    GermoplasmaModel germoplasma,
  ) async {
    ComunidadModel? comunidad;
    for (final item in comunidades) {
      if (item.id == germoplasma.comunidadId) {
        comunidad = item;
        break;
      }
    }
    UbicacionModel? ubicacion;
    for (final item in ubicacionesGermoplasma) {
      if (item.id == germoplasma.ubicacionId) {
        ubicacion = item;
        break;
      }
    }
    String? nombreTecnico;
    for (final tecnico in tecnicos) {
      final idUsuario = tecnico['user_id']?.toString();
      if (idUsuario != null && idUsuario == germoplasma.tecnicoId) {
        nombreTecnico =
            (tecnico['nombre_completo'] ??
                    tecnico['nombre'] ??
                    tecnico['nombre_usuario'])
                ?.toString();
        break;
      }
    }
    if (!mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => FichaTecnicaGermoplasmaScreen(
          germoplasma: germoplasma,
          nombreComunidad:
              comunidad?.nombre ?? _nombreComunidadGermoplasma(germoplasma),
          nombreRaza: _nombreCatalogoPorId<RazaMaizModel>(
            razasMaiz,
            germoplasma.razaId,
            (x) => x.nombre,
            (x) => x.id,
          ),
          nombreColorGrano: _nombreCatalogoPorId<ColorGranoModel>(
            coloresGrano,
            germoplasma.colorGranoId,
            (x) => x.nombre,
            (x) => x.id,
          ),
          nombreEstadoConservacion:
              _nombreCatalogoPorId<EstadoConservacionModel>(
                estadosConservacion,
                germoplasma.estadoConservacionId,
                (x) => x.nombre,
                (x) => x.id,
              ),
          nombreTecnico: nombreTecnico,
          nombreUbicacion: ubicacion?.nombre,
          latitud: ubicacion?.latitud,
          longitud: ubicacion?.longitud,
        ),
      ),
    );
  }

  void _verFotografiaGermoplasma(ImagenGermoplasmaServidorModel foto) {
    final url = foto.urlTemporal;
    if (url == null || url.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(14),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 6, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Fotografía',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.dmSerifDisplay(fontSize: 20),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(dialogContext).height * .65,
              ),
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'No se pudo mostrar la imagen. Actualiza las fotografías para renovar el enlace.',
                    ),
                  ),
                ),
              ),
            ),
            if (foto.descripcion?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(foto.descripcion!),
              ),
          ],
        ),
      ),
    );
  }

  void editarGermoplasma(GermoplasmaModel registro) {
    final id = registro.id;
    if (id == null || id.isEmpty || id.startsWith('local_')) {
      mostrarMensaje(
        'No se puede editar un registro local sin UUID de servidor.',
      );
      return;
    }
    setState(() {
      limpiarFormularioGermoplasma();
      _germoplasmaEnEdicion = registro;
      identificadorGermoplasmaController.text = registro.identificador;
      codigoAccesionController.text = registro.codigoAccesion;
      nombreLocalController.text = registro.nombreLocal;
      nombreAsignadoProductorController.text =
          registro.nombreAsignadoProductor ?? '';
      nombreLenguaGermoplasmaController.text = registro.nombreLenguaOrig ?? '';
      cicloVegetativoController.text = registro.cicloVegetativo ?? 'precoz';
      duracionDiasController.text = registro.duracionDias?.toString() ?? '';
      notasGermoplasmaController.text = registro.notas ?? '';
      razaMaizSeleccionada = _buscarCatalogo(
        razasMaiz,
        registro.razaId,
        (e) => e.id,
      );
      colorGranoSeleccionado = _buscarCatalogo(
        coloresGrano,
        registro.colorGranoId,
        (e) => e.id,
      );
      estadoConservacionSeleccionado = _buscarCatalogo(
        estadosConservacion,
        registro.estadoConservacionId,
        (e) => e.id,
      );
      comunidadSeleccionadaGermoplasma = _buscarComunidad(registro.comunidadId);
      final ubicaciones = ubicacionesGermoplasma.where(
        (e) => e.id == registro.ubicacionId,
      );
      ubicacionSeleccionadaGermoplasma = ubicaciones.isEmpty
          ? null
          : LatLng(ubicaciones.first.latitud, ubicaciones.first.longitud);
      paginaActual = 0;
    });
  }

  T? _buscarCatalogo<T>(List<T> catalogo, int? id, int? Function(T) getId) {
    if (id == null) return null;
    for (final item in catalogo) {
      if (getId(item) == id) return item;
    }
    return null;
  }

  ComunidadModel? _buscarComunidad(String id) {
    for (final comunidad in comunidades) {
      if (comunidad.id == id) return comunidad;
    }
    return null;
  }

  Future<void> actualizarGermoplasmaFormulario() async {
    final original = _germoplasmaEnEdicion;
    if (original == null || guardandoGermoplasma) return;
    final id = original.id;
    if (id == null || id.isEmpty) return;
    FocusScope.of(context).unfocus();
    final identificador = identificadorGermoplasmaController.text
        .trim()
        .toUpperCase();
    final nombre = nombreLocalController.text.trim();
    final comunidad = comunidadSeleccionadaGermoplasma;
    if (identificador.isEmpty || nombre.isEmpty || comunidad?.id == null) {
      mostrarMensaje(
        'Completa el identificador, el nombre local y la comunidad.',
      );
      return;
    }
    final duracionTexto = duracionDiasController.text.trim();
    final duracion = duracionTexto.isEmpty ? null : int.tryParse(duracionTexto);
    if (duracionTexto.isNotEmpty && (duracion == null || duracion <= 0)) {
      mostrarMensaje('La duracion debe ser un numero entero positivo.');
      return;
    }
    setState(() => guardandoGermoplasma = true);
    String? nuevaUbicacionId;
    try {
      final datos = Map<String, dynamic>.from(original.toJson());
      datos.remove('id');
      datos.addAll({
        'identificador': identificador,
        'codigo_accesion': codigoAccesionController.text.trim().toUpperCase(),
        'nombre_local': nombre,
        'nombre_asignado_productor': nombreAsignadoProductorController.text
            .trim(),
        'nombre_lengua_orig':
            nombreLenguaGermoplasmaController.text.trim().isEmpty
            ? null
            : nombreLenguaGermoplasmaController.text.trim(),
        'raza_id': razaMaizSeleccionada?.id,
        'color_grano_id': colorGranoSeleccionado?.id,
        'ciclo_vegetativo': cicloVegetativoController.text.trim(),
        'duracion_dias': duracion,
        'estado_conservacion_id': estadoConservacionSeleccionado?.id,
        'comunidad_id': comunidad!.id,
        'notas': notasGermoplasmaController.text.trim(),
      });
      if (_ubicacionCambiadaEnEdicion &&
          ubicacionSeleccionadaGermoplasma != null) {
        final punto = ubicacionSeleccionadaGermoplasma!;
        final ubicacion = await _apiService.crearUbicacion(
          nombre: nombre,
          descripcion: 'Ubicacion actualizada del germoplasma $identificador',
          latitud: punto.latitude,
          longitud: punto.longitude,
          municipioId: comunidad.municipioId,
          tipoUbicacion: 'germoplasma',
        );
        nuevaUbicacionId = ubicacion.id;
        datos['ubicacion_id'] = nuevaUbicacionId;
      }
      await _apiService.actualizarGermoplasma(id, datos);
      if (fotoGermoplasma != null) {
        try {
          await guardarFotosGermoplasmaPendientes(id);
        } catch (e) {
          debugPrint('La fotografia quedo pendiente de sincronizacion: $e');
        }
      }
      if (!mounted) return;
      try {
        final actualizado = GermoplasmaModel.fromJson({
          ...original.toJson(),
          'id': id,
          ...datos,
        });
        final indice = germoplasmas.indexWhere((g) => g.id == id);
        if (indice >= 0) setState(() => germoplasmas[indice] = actualizado);
      } catch (e) {
        debugPrint('No se pudo reconstruir el modelo local: $e');
      }
      await _actualizarCacheGermoplasma(id, datos);
      setState(() {
        limpiarFormularioGermoplasma();
        paginaActual = 1;
      });
      mostrarMensaje('Germoplasma actualizado correctamente.');
      try {
        final remotos = await _apiService.obtenerGermoplasmas();
        if (mounted) setState(() => germoplasmas = remotos);
      } catch (e) {
        debugPrint('No se pudo refrescar la lista tras PATCH: $e');
      }
    } catch (e) {
      if (nuevaUbicacionId != null) {
        try {
          await _apiService.eliminarUbicacion(nuevaUbicacionId);
        } catch (_) {}
      }
      if (mounted) mostrarMensaje('No se pudo actualizar el germoplasma: $e');
    } finally {
      if (mounted) setState(() => guardandoGermoplasma = false);
    }
  }

  Future<void> _actualizarCacheGermoplasma(
    String id,
    Map<String, dynamic> datos,
  ) async {
    try {
      final db = await AgroDatabase.instance.database;
      final tablas = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='germoplasmas_offline'",
      );
      if (tablas.isEmpty) return;
      final columnas = (await db.rawQuery(
        'PRAGMA table_info(germoplasmas_offline)',
      )).map((e) => e['name'].toString()).toSet();
      final cambios = <String, Object?>{};
      for (final entrada in datos.entries) {
        if (columnas.contains(entrada.key))
          cambios[entrada.key] = entrada.value;
      }
      if (cambios.isNotEmpty && columnas.contains('id')) {
        await db.update(
          'germoplasmas_offline',
          cambios,
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    } catch (e) {
      debugPrint('No se pudo actualizar la cache SQLite: $e');
    }
  }

  Future<bool> _confirmarAccion({
    required String titulo,
    required String descripcion,
    required String accion,
  }) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo, style: GoogleFonts.dmSerifDisplay()),
        content: Text(descripcion, style: GoogleFonts.spaceMono(fontSize: 11)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(accion),
          ),
        ],
      ),
    );
    return confirmar == true;
  }

  Future<void> eliminarGermoplasmaRegistro(GermoplasmaModel registro) async {
    final id = registro.id;
    if (id == null || id.isEmpty || id.startsWith('local_')) {
      mostrarMensaje(
        'No se puede eliminar desde el servidor un registro local pendiente.',
      );
      return;
    }
    if (!await _confirmarAccion(
      titulo: 'Eliminar germoplasma',
      descripcion:
          'Se eliminara ${registro.identificador} del servidor. Esta accion no se puede deshacer.',
      accion: 'Eliminar',
    ))
      return;
    if (!mounted) return;
    setState(() => _eliminandoGermoplasmas.add(id));
    try {
      await _apiService.eliminarGermoplasma(id);
      try {
        await _imagenesGermoplasmaRepo.eliminarPorGermoplasma(id);
      } catch (e) {
        debugPrint('No se pudo limpiar la cola de imagenes: $e');
      }
      try {
        final db = await AgroDatabase.instance.database;
        await db.delete(
          'germoplasmas_offline',
          where: 'id = ?',
          whereArgs: [id],
        );
      } catch (e) {
        debugPrint('No se pudo limpiar la cache local: $e');
      }
      if (!mounted) return;
      setState(() {
        germoplasmas.removeWhere((g) => g.id == id);
        germoplasmasExpandidos.remove(id);
        imagenesServidorPorGermoplasma.remove(id);
        cargandoImagenesServidor.remove(id);
        erroresImagenesServidor.remove(id);
        if (_germoplasmaEnEdicion?.id == id) limpiarFormularioGermoplasma();
      });
      mostrarMensaje('Germoplasma eliminado correctamente.');
    } catch (e) {
      if (mounted) mostrarMensaje('No se pudo eliminar el germoplasma: $e');
    } finally {
      if (mounted) setState(() => _eliminandoGermoplasmas.remove(id));
    }
  }

  String? _idImagenServidor(ImagenGermoplasmaServidorModel foto) {
    final dynamic item = foto;
    dynamic valor;
    try {
      valor = item.mongoId;
    } catch (_) {}
    if (valor == null) {
      try {
        valor = item.id;
      } catch (_) {}
    }
    if (valor == null) {
      try {
        valor = item.mongo_id;
      } catch (_) {}
    }
    if (valor == null) {
      try {
        valor = item.imagenId;
      } catch (_) {}
    }
    final id = valor?.toString().trim();
    return id == null || id.isEmpty ? null : id;
  }

  String? _subtipoImagenServidor(ImagenGermoplasmaServidorModel foto) {
    final dynamic item = foto;
    try {
      final valor = item.subtipo;
      return valor?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<void> editarImagenGermoplasma(
    GermoplasmaModel germoplasma,
    ImagenGermoplasmaServidorModel foto,
  ) async {
    final mongoId = _idImagenServidor(foto);
    if (mongoId == null) {
      mostrarMensaje('No se encontro el mongo_id de esta fotografia.');
      return;
    }
    final descripcion = TextEditingController(text: foto.descripcion ?? '');
    final subtipo = TextEditingController(
      text: _subtipoImagenServidor(foto) ?? 'germoplasma',
    );
    File? reemplazo;
    final guardar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refrescar) => AlertDialog(
          title: Text('Editar fotografia', style: GoogleFonts.dmSerifDisplay()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: subtipo,
                  decoration: const InputDecoration(labelText: 'Subtipo'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descripcion,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Descripcion'),
                ),
                const SizedBox(height: 12),
                if (reemplazo != null) ...[
                  Image.file(reemplazo!, height: 130, fit: BoxFit.cover),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: () async {
                    final elegida = await ImagePicker().pickImage(
                      source: ImageSource.gallery,
                    );
                    if (elegida == null || !ctx.mounted) return;
                    refrescar(() => reemplazo = File(elegida.path));
                  },
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Reemplazar archivo (opcional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Guardar cambios'),
            ),
          ],
        ),
      ),
    );
    final descripcionFinal = descripcion.text.trim();
    final subtipoFinal = subtipo.text.trim();
    descripcion.dispose();
    subtipo.dispose();
    if (guardar != true || !mounted) return;
    setState(() => _procesandoImagenes.add(mongoId));
    try {
      await _apiService.actualizarImagenGermoplasma(
        mongoId: mongoId,
        archivo: reemplazo,
        subtipo: subtipoFinal,
        descripcion: descripcionFinal,
      );
      if (!mounted) return;
      mostrarMensaje('Fotografia actualizada correctamente.');
      await cargarImagenesServidorGermoplasma(germoplasma);
    } catch (e) {
      if (mounted) mostrarMensaje('No se pudo actualizar la fotografia: $e');
    } finally {
      if (mounted) setState(() => _procesandoImagenes.remove(mongoId));
    }
  }

  Future<void> eliminarImagenGermoplasmaRegistro(
    GermoplasmaModel germoplasma,
    ImagenGermoplasmaServidorModel foto,
  ) async {
    final mongoId = _idImagenServidor(foto);
    if (mongoId == null) {
      mostrarMensaje('No se encontro el mongo_id de esta fotografia.');
      return;
    }
    if (!await _confirmarAccion(
      titulo: 'Eliminar fotografia',
      descripcion:
          'Se eliminara esta fotografia del germoplasma. Esta accion no se puede deshacer.',
      accion: 'Eliminar',
    ))
      return;
    if (!mounted) return;
    setState(() => _procesandoImagenes.add(mongoId));
    try {
      await _apiService.eliminarImagenGermoplasma(mongoId);
      if (!mounted) return;
      final id = germoplasma.id;
      if (id != null) {
        setState(
          () => imagenesServidorPorGermoplasma[id]?.removeWhere(
            (item) => _idImagenServidor(item) == mongoId,
          ),
        );
      }
      mostrarMensaje('Fotografia eliminada correctamente.');
      await cargarImagenesServidorGermoplasma(germoplasma);
    } catch (e) {
      if (mounted) mostrarMensaje('No se pudo eliminar la fotografia: $e');
    } finally {
      if (mounted) setState(() => _procesandoImagenes.remove(mongoId));
    }
  }

  Widget tarjetaGermoplasma(GermoplasmaModel germoplasma) {
    final id = germoplasma.id;
    final expandido = id != null && germoplasmasExpandidos.contains(id);
    final imagenes = id == null
        ? <ImagenGermoplasmaServidorModel>[]
        : (imagenesServidorPorGermoplasma[id] ??
              <ImagenGermoplasmaServidorModel>[]);
    final pendiente = id?.startsWith('local_') == true;

    Widget detalle(String etiqueta, String? valor) {
      if (valor == null || valor.trim().isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 290) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    etiqueta,
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    valor,
                    style: TextStyle(
                      fontSize: 13,
                      color: textoPrincipal,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 128,
                  child: Text(
                    etiqueta,
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: textoSecundario,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    valor,
                    style: TextStyle(
                      fontSize: 13,
                      color: textoPrincipal,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
    }

    Widget subtitulo(String titulo, IconData icono) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 9),
      child: Row(
        children: [
          Icon(icono, color: verdeCultivo, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              titulo,
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 19,
                color: textoPrincipal,
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: expandido ? verdeCultivo.withValues(alpha: .40) : borde,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .035),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: id == null
                ? null
                : () {
                    setState(() {
                      if (expandido) {
                        germoplasmasExpandidos.remove(id);
                      } else {
                        germoplasmasExpandidos.add(id);
                      }
                    });
                    if (!expandido)
                      cargarImagenesServidorGermoplasma(germoplasma);
                  },
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: verdeSuave,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      Icons.grass_rounded,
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
                          germoplasma.identificador.isNotEmpty
                              ? germoplasma.identificador
                              : germoplasma.codigoAccesion,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 20,
                            color: textoPrincipal,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          germoplasma.nombreLocal,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: textoPrincipal,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _nombreComunidadGermoplasma(germoplasma),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceMono(
                            color: textoSecundario,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    expandido
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: textoSecundario,
                  ),
                ],
              ),
            ),
          ),
          if (pendiente)
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 0, 15, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  avatar: const Icon(Icons.schedule_outlined, size: 16),
                  label: const Text('Pendiente de sincronización'),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          if (expandido) ...[
            Divider(height: 1, color: borde),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  subtitulo('Identificación', Icons.badge_outlined),
                  detalle('Identificador', germoplasma.identificador),
                  detalle('Código de accesión', germoplasma.codigoAccesion),
                  detalle('Nombre local', germoplasma.nombreLocal),
                  detalle(
                    'Nombre del productor',
                    germoplasma.nombreAsignadoProductor,
                  ),
                  detalle('Lengua originaria', germoplasma.nombreLenguaOrig),
                  Divider(height: 20, color: borde),
                  subtitulo('Origen y características', Icons.eco_outlined),
                  detalle(
                    'Comunidad',
                    _nombreComunidadGermoplasma(germoplasma),
                  ),
                  detalle('Ciclo vegetativo', germoplasma.cicloVegetativo),
                  detalle(
                    'Duración',
                    germoplasma.duracionDias == null
                        ? null
                        : '${germoplasma.duracionDias} días',
                  ),
                  detalle(
                    'Raza de maíz',
                    germoplasma.razaId == null
                        ? null
                        : _nombreCatalogoPorId<RazaMaizModel>(
                            razasMaiz,
                            germoplasma.razaId,
                            (x) => x.nombre,
                            (x) => x.id,
                          ),
                  ),
                  detalle(
                    'Color de grano',
                    germoplasma.colorGranoId == null
                        ? null
                        : _nombreCatalogoPorId<ColorGranoModel>(
                            coloresGrano,
                            germoplasma.colorGranoId,
                            (x) => x.nombre,
                            (x) => x.id,
                          ),
                  ),
                  detalle(
                    'Conservación',
                    germoplasma.estadoConservacionId == null
                        ? null
                        : _nombreCatalogoPorId<EstadoConservacionModel>(
                            estadosConservacion,
                            germoplasma.estadoConservacionId,
                            (x) => x.nombre,
                            (x) => x.id,
                          ),
                  ),
                  Divider(height: 20, color: borde),
                  subtitulo('Registro', Icons.event_note_outlined),
                  detalle('Estado', germoplasma.estado),
                  detalle('Fecha', germoplasma.fechaRegistro),
                  detalle('Notas', germoplasma.notas),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () =>
                          abrirFichaTecnicaGermoplasma(germoplasma),
                      icon: const Icon(Icons.assignment_outlined),
                      label: const Text('Ver ficha técnica'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              pendiente || _eliminandoGermoplasmas.contains(id)
                              ? null
                              : () => editarGermoplasma(germoplasma),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Editar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              pendiente || _eliminandoGermoplasmas.contains(id)
                              ? null
                              : () => eliminarGermoplasmaRegistro(germoplasma),
                          icon: _eliminandoGermoplasmas.contains(id)
                              ? const Icon(Icons.hourglass_top_rounded)
                              : const Icon(Icons.delete_outline_rounded),
                          label: const Text('Eliminar'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colores.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Divider(height: 32, color: borde),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.photo_library_outlined,
                              color: verdeCultivo,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Fotografías',
                                style: GoogleFonts.dmSerifDisplay(
                                  fontSize: 19,
                                  color: textoPrincipal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (imagenes.isNotEmpty)
                        Text(
                          '${imagenes.length}',
                          style: TextStyle(color: textoSecundario),
                        ),
                      IconButton(
                        tooltip: 'Actualizar fotografías',
                        onPressed:
                            id == null || cargandoImagenesServidor[id] == true
                            ? null
                            : () => cargarImagenesServidorGermoplasma(
                                germoplasma,
                              ),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  if (id != null && cargandoImagenesServidor[id] == true)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (id != null &&
                      erroresImagenesServidor.containsKey(id))
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No se pudieron cargar las fotografías.',
                          style: TextStyle(color: colores.error),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          erroresImagenesServidor[id]!,
                          style: TextStyle(
                            fontSize: 11,
                            color: textoSecundario,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () =>
                              cargarImagenesServidorGermoplasma(germoplasma),
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    )
                  else if (imagenes.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: fondoInput,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.photo_library_outlined,
                            size: 30,
                            color: textoSecundario,
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Sin fotografías en el servidor',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: textoSecundario,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final ancho = constraints.maxWidth;
                        final columnas = ancho >= 520 ? 3 : 2;
                        final espacio = 9.0;
                        final anchoFoto =
                            (ancho - (columnas - 1) * espacio) / columnas;
                        return Wrap(
                          spacing: espacio,
                          runSpacing: espacio,
                          children: imagenes
                              .map(
                                (foto) => SizedBox(
                                  width: anchoFoto,
                                  child: InkWell(
                                    onTap:
                                        foto.urlTemporal == null ||
                                            foto.urlTemporal!.isEmpty
                                        ? null
                                        : () => _verFotografiaGermoplasma(foto),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          child: AspectRatio(
                                            aspectRatio: 1.15,
                                            child:
                                                foto.urlTemporal == null ||
                                                    foto.urlTemporal!.isEmpty
                                                ? Container(
                                                    color: fondoInput,
                                                    child: const Icon(
                                                      Icons
                                                          .broken_image_outlined,
                                                    ),
                                                  )
                                                : Image.network(
                                                    foto.urlTemporal!,
                                                    fit: BoxFit.cover,
                                                    errorBuilder:
                                                        (
                                                          _,
                                                          __,
                                                          ___,
                                                        ) => Container(
                                                          color: fondoInput,
                                                          child: const Icon(
                                                            Icons
                                                                .broken_image_outlined,
                                                          ),
                                                        ),
                                                  ),
                                          ),
                                        ),
                                        if (foto.descripcion?.isNotEmpty ==
                                            true) ...[
                                          const SizedBox(height: 5),
                                          Text(
                                            foto.descripcion!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: textoSecundario,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 5),
                                        if (!pendiente)
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.end,
                                            children: [
                                              IconButton(
                                                tooltip: 'Editar fotografia',
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 19,
                                                ),
                                                onPressed:
                                                    _idImagenServidor(foto) ==
                                                            null ||
                                                        _procesandoImagenes
                                                            .contains(
                                                              _idImagenServidor(
                                                                foto,
                                                              ),
                                                            )
                                                    ? null
                                                    : () =>
                                                          editarImagenGermoplasma(
                                                            germoplasma,
                                                            foto,
                                                          ),
                                              ),
                                              IconButton(
                                                tooltip: 'Eliminar fotografia',
                                                icon: Icon(
                                                  Icons.delete_outline_rounded,
                                                  size: 19,
                                                  color: colores.error,
                                                ),
                                                onPressed:
                                                    _idImagenServidor(foto) ==
                                                            null ||
                                                        _procesandoImagenes
                                                            .contains(
                                                              _idImagenServidor(
                                                                foto,
                                                              ),
                                                            )
                                                    ? null
                                                    : () =>
                                                          eliminarImagenGermoplasmaRegistro(
                                                            germoplasma,
                                                            foto,
                                                          ),
                                              ),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        );
                      },
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget vistaGermoplasma() {
    return Column(
      key: const ValueKey('germoplasma'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        seccionEstiloMuestra(
          numero: '01',
          titulo: 'Identificación del germoplasma',
          subtitulo: _germoplasmaEnEdicion == null
              ? 'Asocia la muestra con una comunidad y marca su ubicación.'
              : 'Edita los campos; la ubicacion solo cambiara si marcas una nueva.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              campoGermoplasmaTexto(
                identificadorGermoplasmaController,
                'Identificador único',
                hint: 'AMX-AQS-000123',
              ),
              const SizedBox(height: 12),
              campoGermoplasmaTexto(
                codigoAccesionController,
                'Código de accesión',
                hint: 'Código de accesión (opcional)',
                obligatorio: false,
              ),
              const SizedBox(height: 12),
              campoGermoplasmaDropdownComunidad(),
              const SizedBox(height: 12),
              mapaUbicacionGermoplasma(),
              const SizedBox(height: 12),
              campoGermoplasmaTexto(nombreLocalController, 'Nombre local'),
              const SizedBox(height: 12),
              campoGermoplasmaTexto(
                nombreAsignadoProductorController,
                'Nombre asignado por el productor',
                hint: 'Opcional',
                obligatorio: false,
              ),
              const SizedBox(height: 12),
              campoGermoplasmaDropdownCiclo(),
              const SizedBox(height: 12),
              campoGermoplasmaTexto(
                nombreLenguaGermoplasmaController,
                'Nombre en lengua originaria',
                hint: 'Opcional',
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        seccionEstiloMuestra(
          numero: '02',
          titulo: 'Características',
          subtitulo: 'Estos datos se incorporarán posteriormente.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              campoRazaMaizDropdown(),
              const SizedBox(height: 12),
              campoColorGranoDropdown(),
              const SizedBox(height: 12),
              campoEstadoConservacionDropdown(),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: fondoInput,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: borde),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: textoSecundario,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Los campos que todavía no cuentan con selector se enviarán como valores nulos.',
                        style: GoogleFonts.spaceMono(
                          fontSize: 9.5,
                          color: textoSecundario,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        seccionEstiloMuestra(
          numero: '03',
          titulo: 'Registro',
          subtitulo:
              'El colector se determina automáticamente con el usuario de sesión.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: verdeSuave,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  tecnicoActual == null
                      ? 'No se encontró un técnico de campo asociado al usuario actual.'
                      : 'Colector: ${tecnicoActual!['nombre_completo'] ?? tecnicoActual!['username'] ?? 'Técnico'}',
                  style: GoogleFonts.spaceMono(
                    fontSize: 9.5,
                    color: textoPrincipal,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              campoGermoplasmaTexto(
                notasGermoplasmaController,
                'Notas',
                hint: 'Opcional',
              ),
              const SizedBox(height: 16),
              Text(
                'Fotografía del germoplasma',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: textoPrincipal,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: guardandoGermoplasma
                          ? null
                          : capturarFotoGermoplasma,
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Cámara'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: guardandoGermoplasma
                          ? null
                          : seleccionarFotoGaleriaGermoplasma,
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galería'),
                    ),
                  ),
                ],
              ),
              if (fotoGermoplasma != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    children: [
                      Image.file(
                        fotoGermoplasma!,
                        width: double.infinity,
                        height: 210,
                        fit: BoxFit.cover,
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filled(
                          tooltip: 'Quitar fotografía',
                          onPressed: guardandoGermoplasma
                              ? null
                              : () => setState(() => fotoGermoplasma = null),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Descripción de la fotografía (opcional)',
                      style: GoogleFonts.spaceMono(
                        fontSize: 10,
                        color: textoSecundario,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: descripcionImagenGermoplasmaController,
                      decoration: decoracionInput(
                        'Descripción de la fotografía',
                        hint: 'Observaciones sobre la imagen',
                      ),
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        color: textoPrincipal,
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 24),
        _resumenAccionGermoplasma(),
      ],
    );
  }

  Widget vistaRegistrosGermoplasma() {
    return Column(
      key: const ValueKey('registros_germoplasma'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        seccionEstiloMuestra(
          numero: '01',
          titulo: 'Germoplasmas registrados',
          subtitulo:
              'Consulta los registros y despliega cada tarjeta para ver sus datos y fotografías.',
          tarjeta: false,
          child: cargandoGermoplasma
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: CircularProgressIndicator(color: verdeCultivo),
                  ),
                )
              : germoplasmas.isEmpty
              ? Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colores.surface,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: borde),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.grass_outlined,
                        size: 30,
                        color: textoSecundario,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Todavía no hay germoplasma registrado.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.spaceMono(
                          fontSize: 12,
                          color: textoSecundario,
                        ),
                      ),
                    ],
                  ),
                )
              : Column(children: germoplasmas.map(tarjetaGermoplasma).toList()),
        ),
      ],
    );
  }

  void mostrarMensaje(String mensaje) {
    if (!mounted) return;
    final texto = mensaje.toLowerCase();
    final esError =
        texto.contains('no se pudo') ||
        texto.contains('error') ||
        texto.contains('falló') ||
        texto.contains('no se encontró');
    final esExito =
        texto.contains('correctamente') ||
        texto.contains('registrados') ||
        texto.contains('guardada');
    final acento = esError
        ? const Color(0xFFE58A2B)
        : esExito
        ? const Color(0xFF285D40)
        : doradoMaiz;
    final icono = esError
        ? Icons.info_outline_rounded
        : esExito
        ? Icons.check_circle_outline_rounded
        : Icons.cloud_upload_outlined;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colores.surface,
        elevation: 5,
        duration: Duration(
          seconds: esError
              ? 5
              : esExito
              ? 3
              : 4,
        ),
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: acento.withValues(alpha: .45)),
        ),
        content: Row(
          children: [
            Icon(icono, color: acento, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mensaje,
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: textoPrincipal,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget seccionEstiloMuestra({
    required String numero,
    required String titulo,
    required String subtitulo,
    required Widget child,
    bool tarjeta = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              numero,
              style: GoogleFonts.spaceMono(
                color: doradoMaiz,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                titulo,
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 24,
                  color: textoPrincipal,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Text(
          subtitulo,
          style: GoogleFonts.spaceMono(
            fontSize: 10,
            color: textoSecundario,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 17),
        tarjeta
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colores.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: borde),
                ),
                child: child,
              )
            : child,
      ],
    );
  }

  Widget _cabeceraFormularioGermoplasma() {
    final hoy = DateTime.now();
    final fecha =
        '${hoy.day.toString().padLeft(2, '0')}/'
        '${hoy.month.toString().padLeft(2, '0')}/${hoy.year}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(19, 20, 19, 20),
      decoration: BoxDecoration(
        color: verdeCultivo,
        border: Border(bottom: BorderSide(color: doradoMaiz, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _germoplasmaEnEdicion == null
                ? 'Nuevo germoplasma'
                : 'Editar germoplasma',
            style: GoogleFonts.dmSerifDisplay(color: sobreVerde, fontSize: 30),
          ),
          const SizedBox(height: 3),
          Text(
            _germoplasmaEnEdicion == null
                ? 'Registro de germoplasma de maíz'
                : 'Actualiza los datos del registro seleccionado',
            style: GoogleFonts.spaceMono(
              color: sobreVerde.withValues(alpha: .84),
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: doradoSuave,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  _germoplasmaEnEdicion == null ? 'NUEVO' : 'EDICION',
                  style: GoogleFonts.spaceMono(
                    color: sobreDoradoSuave,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Text(
                fecha,
                style: GoogleFonts.spaceMono(
                  color: sobreVerde.withValues(alpha: .84),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resumenAccionGermoplasma() {
    return Container(
      padding: const EdgeInsets.only(top: 15),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borde)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Resumen del registro',
                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    color: textoSecundario,
                  ),
                ),
              ),
              Text(
                _germoplasmaEnEdicion == null
                    ? '1 germoplasma'
                    : 'Editando registro',
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  color: verdeCultivo,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          if (_germoplasmaEnEdicion != null) ...[
            OutlinedButton.icon(
              onPressed: guardandoGermoplasma
                  ? null
                  : () => setState(limpiarFormularioGermoplasma),
              icon: const Icon(Icons.close_rounded),
              label: const Text('Cancelar edicion'),
            ),
            const SizedBox(height: 10),
          ],
          botonPrincipal(
            texto: _germoplasmaEnEdicion == null
                ? 'Registrar germoplasma'
                : 'Guardar cambios',
            icono: _germoplasmaEnEdicion == null
                ? Icons.arrow_forward_rounded
                : Icons.save_outlined,
            onPressed: guardandoGermoplasma
                ? null
                : (_germoplasmaEnEdicion == null
                      ? crearGermoplasma
                      : actualizarGermoplasmaFormulario),
            cargando: guardandoGermoplasma,
          ),
        ],
      ),
    );
  }

  Widget botonPrincipal({
    required String texto,
    required IconData icono,
    required VoidCallback? onPressed,
    bool cargando = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: cargando
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: sobreVerde,
                ),
              )
            : Icon(icono, size: 19),
        label: Text(
          texto,
          style: GoogleFonts.spaceMono(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: verdeCultivo,
          foregroundColor: sobreVerde,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }

  InputDecoration decoracionInput(String label, {String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.spaceMono(fontSize: 10, color: textoSecundario),
      filled: true,
      fillColor: fondoInput,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(color: verdeCultivo, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: tierra,
      appBar: AppBar(
        backgroundColor: verdeCultivo,
        foregroundColor: sobreVerde,
        elevation: 0,
        title: Text(
          'AgroMaíz',
          style: GoogleFonts.dmSerifDisplay(fontSize: 26, color: sobreVerde),
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 17),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: verdeSuave,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'CAMPO',
                style: GoogleFonts.spaceMono(
                  color: sobreVerdeSuave,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BarraNavegacionAgromaiz(
        paginaActual: paginaActual,
        paginas: const [
          OpcionBarraAgromaiz(
            etiqueta: 'Registrar',
            icono: Icons.edit_note_outlined,
            iconoSeleccionado: Icons.edit_note_rounded,
          ),
          OpcionBarraAgromaiz(
            etiqueta: 'Registros',
            icono: Icons.list_alt_outlined,
            iconoSeleccionado: Icons.list_alt_rounded,
          ),
        ],
        onSeleccionar: (indice) {
          if (indice == paginaActual) return;
          FocusScope.of(context).unfocus();
          setState(() => paginaActual = indice);
        },
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: verdeCultivo,
          onRefresh: cargarDatos,
          child: ListView(
            key: PageStorageKey<String>(
              paginaActual == 0
                  ? 'formulario_germoplasma'
                  : 'lista_germoplasma',
            ),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            children: [
              if (paginaActual == 0) _cabeceraFormularioGermoplasma(),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
                    child: paginaActual == 0
                        ? vistaGermoplasma()
                        : vistaRegistrosGermoplasma(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}