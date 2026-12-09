import 'dart:io';
import 'dart:convert';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:google_fonts/google_fonts.dart';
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

class ComunidadesScreen extends StatefulWidget {
  const ComunidadesScreen({super.key, required this.usuario});

  final Usuario usuario;

  @override
  State<ComunidadesScreen> createState() => _ComunidadesScreenState();
}

class _ComunidadesScreenState extends State<ComunidadesScreen> {
  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;

  Color get verdeCultivo => colores.primary;
  Color get tierra => theme.scaffoldBackgroundColor;
  Color get doradoMaiz => colores.secondary;
  Color get textoPrincipal => colores.onSurface;
  Color get textoSecundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;
  Color get verdeSuave => colores.primaryContainer;
  Color get fondoInput => colores.surfaceContainerHighest;
  final ApiService _apiService = ApiService();
  final ComunidadPendienteRepo _comunidadesPendientes =
      ComunidadPendienteRepo();
  final Set<String> _idsComunidadesPendientes = {};

  final TextEditingController nombreController = TextEditingController();
  final TextEditingController nombreLenguaController = TextEditingController();
  final TextEditingController poblacionController = TextEditingController();
  final TextEditingController localidadesController = TextEditingController();
  final TextEditingController fuenteController = TextEditingController(
    text: 'INEGI 2020',
  );
  final TextEditingController busquedaController = TextEditingController();

  List<ComunidadModel> comunidades = [];
  List<MunicipioModel> municipios = [];
  List<String> tiposComunidad = [];
  MunicipioModel? municipioSeleccionado;
  ComunidadModel? comunidadSeleccionada;
  String? tipoComunidadSeleccionado;

  bool presenciaMaizNativo = false;
  bool presenciaHistoricaMaiz = false;
  int diversidadEcologicaScore = 1;
  int riquezaCulturalScore = 1;
  String prioridadMuestreo = 'media';
  bool cargandoDatos = true;
  bool guardando = false;
  bool cargandoDetalle = false;
  LatLng? ubicacionSeleccionada;
  LatLng? ubicacionSeleccionadaGermoplasma;

  static const LatLng centroInicial = LatLng(21.95, -99.00);
  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  @override
  void dispose() {
    nombreController.dispose();
    nombreLenguaController.dispose();
    poblacionController.dispose();
    localidadesController.dispose();
    fuenteController.dispose();
    busquedaController.dispose();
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

  Future<void> _cargarCacheComunidades() async {
    try {
      final locales = await _modelosOffline(
        'comunidades_offline',
        ComunidadModel.fromJson,
      );
      final municipiosLocal = await _modelosOffline(
        'municipios_offline',
        MunicipioModel.fromJson,
      );
      final tiposLocal = await _modelosOffline(
        'catalogos_tipos_comunidad',
        TipoComunidadModel.fromJson,
      );
      if (!mounted) return;
      setState(() {
        comunidades = locales;
        municipios = municipiosLocal;
        tiposComunidad = tiposLocal.map((t) => t.tipo).toList();
        cargandoDatos = false;
      });
    } catch (e) {
      debugPrint('Error cargando comunidades offline: $e');
    }
  }

  Future<void> _cargarComunidadesPendientes() async {
    try {
      final filas = await _comunidadesPendientes.obtener(widget.usuario.syncId);
      final locales = <ComunidadModel>[];
      final ids = <String>{};
      for (final fila in filas) {
        try {
          final id = fila['id_local'].toString();
          final datos = Map<String, dynamic>.from(
            jsonDecode(fila['comunidad_json'] as String) as Map,
          );
          datos['id'] = id;
          datos['activo'] = true;
          locales.add(ComunidadModel.fromJson(datos));
          ids.add(id);
        } catch (e) {
          debugPrint('Comunidad pendiente inválida: $e');
        }
      }
      if (!mounted) return;
      setState(() {
        _idsComunidadesPendientes
          ..clear()
          ..addAll(ids);
        comunidades = [
          ...locales,
          ...comunidades.where(
            (c) => !_idsComunidadesPendientes.contains(c.id),
          ),
        ];
      });
    } catch (e) {
      debugPrint('No se pudieron cargar comunidades pendientes: $e');
    }
  }

  Future<void> cargarDatos() async {
    if (mounted) setState(() => cargandoDatos = true);
    await _cargarCacheComunidades();
    await _cargarComunidadesPendientes();
    try {
      final remotas = await _apiService.obtenerComunidades();
      final municipiosRemotos = await _apiService
          .obtenerMunicipiosComunidades();
      final tiposRemotos = await _apiService.obtenerTiposComunidades();
      if (!mounted) return;
      setState(() {
        comunidades = [
          ...comunidades.where((c) => _idsComunidadesPendientes.contains(c.id)),
          ...remotas,
        ];
        municipios = municipiosRemotos;
        tiposComunidad = tiposRemotos;
      });
    } catch (e) {
      debugPrint('Comunidades: se conservan los datos locales: $e');
    } finally {
      if (mounted) setState(() => cargandoDatos = false);
    }
  }

  Future<void> verComunidad(ComunidadModel comunidad) async {
    setState(() {
      cargandoDetalle = true;
      comunidadSeleccionada = comunidad;
    });

    try {
      if (_idsComunidadesPendientes.contains(comunidad.id)) {
        await mostrarDetalle(comunidad);
        return;
      }
      if (comunidad.id == null || comunidad.id!.isEmpty) {
        mostrarMensaje('La comunidad no tiene un ID valido.');
        return;
      }

      final detalle = await _apiService.obtenerComunidadPorId(comunidad.id!);
      if (!mounted) return;
      setState(() => comunidadSeleccionada = detalle);
      await mostrarDetalle(detalle);
    } catch (e) {
      if (!mounted) return;
      debugPrint('Detalle del servidor no disponible: $e');
      await mostrarDetalle(comunidad);
    } finally {
      if (mounted) setState(() => cargandoDetalle = false);
    }
  }

  Future<void> mostrarDetalle(ComunidadModel comunidad) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colores.surface,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          comunidad.nombre,
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 26,
                            color: textoPrincipal,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close, color: textoPrincipal),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _datoDetalle(
                    'Municipio',
                    nombreMunicipio(comunidad.municipioId),
                  ),
                  _datoDetalle(
                    'Nombre en lengua originaria',
                    comunidad.nombreLenguaOrig ?? 'No registrado',
                  ),
                  _datoDetalle('Tipo', comunidad.tipo),
                  _datoDetalle(
                    'Prioridad de muestreo',
                    comunidad.prioridadMuestreo,
                  ),
                  _datoDetalle(
                    'Población total',
                    comunidad.poblacionTotal.toString(),
                  ),
                  _datoDetalle(
                    'Localidades',
                    comunidad.numLocalidades.toString(),
                  ),
                  _datoDetalle(
                    'Diversidad ecológica',
                    '${comunidad.diversidadEcologicaScore}/5',
                  ),
                  _datoDetalle(
                    'Riqueza cultural',
                    '${comunidad.riquezaCulturalScore}/5',
                  ),
                  _datoDetalle(
                    'Maíz nativo',
                    comunidad.presenciaMaizNativo ? 'Sí' : 'No',
                  ),
                  _datoDetalle(
                    'Presencia histórica de maíz',
                    comunidad.presenciaHistoricaMaiz ? 'Sí' : 'No',
                  ),
                  _datoDetalle('Fuente', comunidad.fuente),
                  _datoDetalle('ID', comunidad.id ?? ''),
                  _datoDetalle('Activa', comunidad.activo ? 'Sí' : 'No'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _datoDetalle(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: fondoInput,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              etiqueta.toUpperCase(),
              style: GoogleFonts.spaceMono(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: textoSecundario,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              valor,
              style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
            ),
          ],
        ),
      ),
    );
  }

  String nombreMunicipio(int id) {
    for (final municipio in municipios) {
      if (municipio.id == id) return municipio.nombre;
    }
    return 'Municipio $id';
  }

  Future<void> crearComunidad() async {
    FocusScope.of(context).unfocus();
    final poblacion = int.tryParse(poblacionController.text.trim());
    final localidades = int.tryParse(localidadesController.text.trim());
    if (nombreController.text.trim().isEmpty ||
        tipoComunidadSeleccionado == null ||
        municipioSeleccionado == null ||
        ubicacionSeleccionada == null ||
        poblacion == null ||
        localidades == null) {
      mostrarMensaje(
        'Completa los campos obligatorios y marca la ubicación en el mapa.',
      );
      return;
    }
    setState(() => guardando = true);
    try {
      final punto = ubicacionSeleccionada!;
      final nombre = nombreController.text.trim();
      final idLocal =
          'local_${DateTime.now().microsecondsSinceEpoch}_${widget.usuario.syncId}';
      final comunidad = <String, dynamic>{
        'id': idLocal,
        'nombre': nombre,
        'nombre_lengua_orig': nombreLenguaController.text.trim(),
        'tipo': tipoComunidadSeleccionado!,
        'municipio_id': municipioSeleccionado!.id,
        'ubicacion_id': null,
        'presencia_maiz_nativo': presenciaMaizNativo,
        'presencia_historica_maiz': presenciaHistoricaMaiz,
        'diversidad_ecologica_score': diversidadEcologicaScore,
        'riqueza_cultural_score': riquezaCulturalScore,
        'prioridad_muestreo': prioridadMuestreo,
        'poblacion_total': poblacion,
        'num_localidades': localidades,
        'fuente': fuenteController.text.trim(),
        'activo': true,
      };
      final ubicacion = <String, dynamic>{
        'nombre': nombre,
        'descripcion': 'Ubicación geográfica de la comunidad $nombre',
        'latitud': punto.latitude,
        'longitud': punto.longitude,
        'municipio_id': municipioSeleccionado!.id,
      };
      await _comunidadesPendientes.guardar(
        idLocal: idLocal,
        usuarioId: widget.usuario.syncId,
        comunidad: comunidad,
        ubicacion: ubicacion,
      );
      if (!mounted) return;
      setState(() {
        _idsComunidadesPendientes.add(idLocal);
        comunidades.insert(0, ComunidadModel.fromJson(comunidad));
        limpiarFormulario();
      });
      mostrarMensaje(
        'Comunidad guardada en el dispositivo. Pendiente de sincronización.',
      );
      // Respeta las preferencias Wi-Fi / datos móviles del servicio existente.
      await ConnectivityService.instance.sincronizarAhoraSiCorresponde();
      await _cargarComunidadesPendientes();
      try {
        final remotas = await _apiService.obtenerComunidades();
        if (mounted)
          setState(
            () => comunidades = [
              ...comunidades.where(
                (x) => _idsComunidadesPendientes.contains(x.id),
              ),
              ...remotas,
            ],
          );
      } catch (_) {
        /* Sin conexión: permanece la copia local. */
      }
    } catch (e) {
      if (mounted)
        mostrarMensaje('No se pudo guardar la comunidad localmente: $e');
    } finally {
      if (mounted) setState(() => guardando = false);
    }
  }

  bool _tecladoAbierto(BuildContext context) =>
      MediaQuery.viewInsetsOf(context).bottom > 0;

  Widget _placeholderMapaTeclado() {
    return Container(
      height: 250,
      width: double.infinity,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fondoInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borde),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.keyboard_rounded, color: textoSecundario, size: 19),
          const SizedBox(width: 8),
          Text(
            'Mapa pausado mientras escribes',
            style: GoogleFonts.spaceMono(fontSize: 9.5, color: textoSecundario),
          ),
        ],
      ),
    );
  }

  void limpiarFormulario() {
    nombreController.clear();
    nombreLenguaController.clear();
    tipoComunidadSeleccionado = null;
    ubicacionSeleccionada = null;
    poblacionController.clear();
    localidadesController.clear();
    fuenteController.text = 'INEGI 2020';
    municipioSeleccionado = null;
    presenciaMaizNativo = false;
    presenciaHistoricaMaiz = false;
    diversidadEcologicaScore = 1;
    riquezaCulturalScore = 1;
    prioridadMuestreo = 'media';
  }

  List<ComunidadModel> get comunidadesFiltradas {
    final consulta = busquedaController.text.trim().toLowerCase();
    if (consulta.isEmpty) return comunidades;
    return comunidades.where((comunidad) {
      return comunidad.nombre.toLowerCase().contains(consulta) ||
          nombreMunicipio(
            comunidad.municipioId,
          ).toLowerCase().contains(consulta) ||
          comunidad.tipo.toLowerCase().contains(consulta);
    }).toList();
  }

  void mostrarMensaje(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Widget numeroSeccion(String numero) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: verdeCultivo,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        numero,
        style: GoogleFonts.spaceMono(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: colores.onPrimary,
        ),
      ),
    );
  }

  Widget encabezadoSeccion({
    required String numero,
    required String titulo,
    String? subtitulo,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        numeroSeccion(numero),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 23,
                  color: textoPrincipal,
                ),
              ),
              if (subtitulo != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: textoSecundario,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget contenedorSeccion({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
      ),
      child: child,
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
                  color: colores.onPrimary,
                ),
              )
            : Icon(icono, size: 19),
        label: Text(
          texto,
          style: GoogleFonts.spaceMono(
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: verdeCultivo,
          foregroundColor: colores.onPrimary,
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
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: fondoInput,
      labelStyle: GoogleFonts.spaceMono(fontSize: 10, color: textoSecundario),
      hintStyle: GoogleFonts.spaceMono(fontSize: 10, color: textoSecundario),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: verdeCultivo, width: 1.5),
      ),
    );
  }

  Widget campoTexto(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
      decoration: decoracionInput(label, hint: hint),
    );
  }

  Widget mapaUbicacion() {
    final punto = ubicacionSeleccionada;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 285,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borde),
          ),
          child: _tecladoAbierto(context)
              ? _placeholderMapaTeclado()
              : RepaintBoundary(
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: punto ?? centroInicial,
                      initialZoom: punto == null ? 9.5 : 14,
                      onTap: (_, latLng) {
                        if (!guardando) {
                          setState(() => ubicacionSeleccionada = latLng);
                        }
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
                      if (punto != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: punto,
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
                    ? Icons.touch_app_outlined
                    : Icons.check_circle_outline,
                color: punto == null ? textoSecundario : verdeCultivo,
                size: 20,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  punto == null
                      ? 'Toca el mapa para colocar la marca donde se encuentra la comunidad.'
                      : 'Ubicación seleccionada\nLatitud: ${punto.latitude.toStringAsFixed(6)}\nLongitud: ${punto.longitude.toStringAsFixed(6)}',
                  style: GoogleFonts.spaceMono(
                    fontSize: 9.5,
                    color: textoPrincipal,
                    height: 1.55,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget campoTipoComunidad() {
    return DropdownButtonFormField<String>(
      initialValue: tipoComunidadSeleccionado,
      items: tiposComunidad
          .map(
            (tipo) => DropdownMenuItem<String>(
              value: tipo,
              child: Text(
                tipo[0].toUpperCase() + tipo.substring(1),
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: textoPrincipal,
                ),
              ),
            ),
          )
          .toList(),
      onChanged: tiposComunidad.isEmpty
          ? null
          : (valor) => setState(() => tipoComunidadSeleccionado = valor),
      style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
      decoration: decoracionInput(
        'Tipo de comunidad',
        hint: tiposComunidad.isEmpty
            ? 'Cargando tipos...'
            : 'Selecciona un tipo',
      ),
      dropdownColor: colores.surface,
      icon: Icon(Icons.keyboard_arrow_down_rounded, color: textoSecundario),
    );
  }

  Widget campoMunicipio() {
    return DropdownButtonFormField<MunicipioModel>(
      initialValue: municipioSeleccionado,
      isExpanded: true,
      decoration: decoracionInput('Municipio'),
      dropdownColor: colores.surface,
      style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
      items: municipios
          .map(
            (municipio) => DropdownMenuItem<MunicipioModel>(
              value: municipio,
              child: Text(municipio.nombre, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: guardando
          ? null
          : (valor) => setState(() => municipioSeleccionado = valor),
    );
  }

  Widget campoEntero(TextEditingController controller, String label) {
    return campoTexto(controller, label, keyboardType: TextInputType.number);
  }

  Widget campoScore({
    required String label,
    required int value,
    required ValueChanged<int?> onChanged,
  }) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      decoration: decoracionInput(label),
      dropdownColor: colores.surface,
      style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
      items: List.generate(
        5,
        (index) =>
            DropdownMenuItem(value: index + 1, child: Text('${index + 1} / 5')),
      ),
      onChanged: guardando ? null : onChanged,
    );
  }

  Widget campoPrioridad() {
    return DropdownButtonFormField<String>(
      initialValue: prioridadMuestreo,
      decoration: decoracionInput('Prioridad de muestreo'),
      dropdownColor: colores.surface,
      style: GoogleFonts.spaceMono(fontSize: 11, color: textoPrincipal),
      items: const [
        DropdownMenuItem(value: 'baja', child: Text('Baja')),
        DropdownMenuItem(value: 'media', child: Text('Media')),
        DropdownMenuItem(value: 'alta', child: Text('Alta')),
      ],
      onChanged: guardando
          ? null
          : (valor) {
              if (valor != null) setState(() => prioridadMuestreo = valor);
            },
    );
  }

  Widget interruptor({
    required String titulo,
    required String subtitulo,
    required bool valor,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fondoInput,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borde),
      ),
      child: Row(
        children: [
          Icon(
            Icons.eco_outlined,
            color: valor ? verdeCultivo : textoSecundario,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: textoPrincipal,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitulo,
                  style: GoogleFonts.spaceMono(
                    fontSize: 9,
                    color: textoSecundario,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: valor,
            activeColor: verdeCultivo,
            onChanged: guardando ? null : onChanged,
          ),
        ],
      ),
    );
  }

  Widget tarjetaComunidad(ComunidadModel comunidad) {
    final municipio = nombreMunicipio(comunidad.municipioId);
    return InkWell(
      onTap: cargandoDetalle ? null : () => verComunidad(comunidad),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colores.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borde),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: verdeSuave,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.groups_outlined, color: verdeCultivo, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    comunidad.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 20,
                      color: textoPrincipal,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$municipio · ${comunidad.tipo}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: textoSecundario,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    children: [
                      if (_idsComunidadesPendientes.contains(comunidad.id))
                        _chip('PENDIENTE DE SINCRONIZACIÓN', doradoMaiz),
                      _chip(
                        comunidad.prioridadMuestreo.toUpperCase(),
                        comunidad.prioridadMuestreo == 'alta'
                            ? doradoMaiz
                            : verdeSuave,
                      ),
                      _chip('POB. ${comunidad.poblacionTotal}', fondoInput),
                      _chip(
                        comunidad.presenciaMaizNativo
                            ? 'MAÍZ NATIVO'
                            : 'SIN MAÍZ NATIVO',
                        fondoInput,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded, color: textoSecundario),
          ],
        ),
      ),
    );
  }

  Widget _chip(String texto, Color fondo) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        texto,
        style: GoogleFonts.spaceMono(
          fontSize: 8.5,
          fontWeight: FontWeight.bold,
          color: textoPrincipal,
        ),
      ),
    );
  }

  Widget vistaComunidades() {
    return Column(
      key: const ValueKey('comunidades'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        contenedorSeccion(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              encabezadoSeccion(
                numero: '01',
                titulo: 'Registrar comunidad',
                subtitulo: 'Registra una comunidad y su ubicación geográfica.',
              ),
              const SizedBox(height: 16),
              campoTexto(nombreController, 'Nombre de la comunidad'),
              const SizedBox(height: 12),
              campoTexto(
                nombreLenguaController,
                'Nombre en lengua originaria',
                hint: 'Opcional',
              ),
              const SizedBox(height: 12),
              campoTipoComunidad(),
              const SizedBox(height: 12),
              campoMunicipio(),
              const SizedBox(height: 12),
              campoEntero(poblacionController, 'Población total'),
              const SizedBox(height: 12),
              campoEntero(localidadesController, 'Número de localidades'),
              const SizedBox(height: 12),
              campoScore(
                label: 'Diversidad ecológica',
                value: diversidadEcologicaScore,
                onChanged: (valor) {
                  if (valor != null) {
                    setState(() => diversidadEcologicaScore = valor);
                  }
                },
              ),
              const SizedBox(height: 12),
              campoScore(
                label: 'Riqueza cultural',
                value: riquezaCulturalScore,
                onChanged: (valor) {
                  if (valor != null) {
                    setState(() => riquezaCulturalScore = valor);
                  }
                },
              ),
              const SizedBox(height: 12),
              campoPrioridad(),
              const SizedBox(height: 12),
              campoTexto(fuenteController, 'Fuente'),
              const SizedBox(height: 16),
              interruptor(
                titulo: 'Presencia de maíz nativo',
                subtitulo: 'Indica si existe presencia actual de maíz nativo.',
                valor: presenciaMaizNativo,
                onChanged: (valor) {
                  setState(() => presenciaMaizNativo = valor);
                },
              ),
              interruptor(
                titulo: 'Presencia histórica de maíz',
                subtitulo: 'Indica si existe antecedente histórico de maíz.',
                valor: presenciaHistoricaMaiz,
                onChanged: (valor) {
                  setState(() => presenciaHistoricaMaiz = valor);
                },
              ),
              const SizedBox(height: 8),
              encabezadoSeccion(
                numero: '02',
                titulo: 'Ubicación',
                subtitulo: 'Marca en el mapa la ubicación de la comunidad.',
              ),
              const SizedBox(height: 16),
              mapaUbicacion(),
              const SizedBox(height: 16),
              botonPrincipal(
                texto: 'Registrar comunidad',
                icono: Icons.groups_rounded,
                onPressed: guardando ? null : crearComunidad,
                cargando: guardando,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        contenedorSeccion(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              encabezadoSeccion(
                numero: '03',
                titulo: 'Comunidades registradas',
                subtitulo: 'Consulta las comunidades existentes en el sistema.',
              ),
              const SizedBox(height: 16),
              campoTexto(
                busquedaController,
                'Buscar comunidad',
                hint: 'Nombre, municipio o tipo',
              ),
              const SizedBox(height: 16),
              if (comunidadesFiltradas.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: verdeSuave,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    'No hay comunidades que coincidan con la búsqueda.',
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: textoPrincipal,
                      height: 1.5,
                    ),
                  ),
                )
              else
                Column(
                  children: comunidadesFiltradas.map(tarjetaComunidad).toList(),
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
      body: SafeArea(
        child: RefreshIndicator(
          color: verdeCultivo,
          onRefresh: cargarDatos,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.manual,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [vistaComunidades()],
          ),
        ),
      ),
    );
  }
}