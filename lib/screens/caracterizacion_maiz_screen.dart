import 'dart:io';
import 'package:flutter/material.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/screens/camara_screen.dart';
import 'package:Agromaiz/repo/evidencia_fenotipica_repo.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/caracterizacion_maiz_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/services/consulta_offline_service.dart';
import 'package:Agromaiz/models/parcela_model.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/repo/caracterizacion_offline_repo.dart';
import 'dart:convert';
import 'package:Agromaiz/widgets/selector_general_widget.dart';
import 'package:Agromaiz/widgets/barra_navegacion_widget.dart';

class CaracterizacionMaizScreen extends StatefulWidget {
  const CaracterizacionMaizScreen({super.key, this.usuario});

  final Usuario? usuario;

  @override
  State<CaracterizacionMaizScreen> createState() =>
      _CaracterizacionMaizScreenState();
}

class _CaracterizacionMaizScreenState extends State<CaracterizacionMaizScreen> {
  static const campos = <String, Map<String, String>>{
    'planta': {
      'altura': 'Altura',
      'numero_hojas': 'Número de hojas',
      'diametro_tallo': 'Diámetro del tallo',
      'arquitectura': 'Arquitectura',
      'coloracion': 'Coloración',
      'vigor': 'Vigor',
    },
    'mazorca': {
      'longitud': 'Longitud',
      'diametro': 'Diámetro',
      'numero_hileras': 'Número de hileras',
      'forma': 'Forma',
      'color': 'Color',
      'disposicion_granos': 'Disposición de granos',
    },
    'grano': {
      'color': 'Color',
      'forma': 'Forma',
      'tamano': 'Tamaño',
      'textura': 'Textura',
      'caracteristicas_observadas': 'Características observadas',
    },
  };
  static const estados = <String, String>{
    'no_registrado': 'No registrado',
    'conocido': 'Conocido',
    'no_aplica': 'No aplica',
    'pendiente_medicion': 'Pendiente de medición',
  };
  static const unidades = <String, String>{
    'planta.altura': 'cm',
    'planta.diametro_tallo': 'mm',
    'mazorca.longitud': 'cm',
    'mazorca.diametro': 'cm',
  };

  static const Map<String, List<String>> opcionesRapidas = {
    'planta.arquitectura': ['Erecta', 'Semierecta', 'Abierta', 'Postrada'],
    'planta.coloracion': [
      'Verde claro',
      'Verde',
      'Verde oscuro',
      'Morada',
      'Rojiza',
    ],
    'planta.vigor': ['Bajo', 'Medio', 'Alto'],
    'mazorca.forma': ['Cilíndrica', 'Cónica', 'Cilindrocónica', 'Globosa'],
    'mazorca.color': [
      'Blanco',
      'Amarillo',
      'Rojo',
      'Morado',
      'Azul',
      'Negro',
      'Mixto',
    ],
    'mazorca.disposicion_granos': ['Recta', 'Irregular', 'Espiral'],
    'grano.color': [
      'Blanco',
      'Amarillo',
      'Rojo',
      'Morado',
      'Azul',
      'Negro',
      'Mixto',
    ],
    'grano.forma': ['Redondo', 'Dentado', 'Plano', 'Puntiagudo'],
    'grano.tamano': ['Pequeño', 'Mediano', 'Grande'],
    'grano.textura': [
      'Harinoso',
      'Dentado',
      'Cristalino',
      'Semicristalino',
      'Dulce',
    ],
  };

  static const Map<String, String> ayudasCampo = {
    'planta.altura': 'Mide la altura de la planta en centímetros.',
    'planta.numero_hojas': 'Cuenta las hojas de la planta.',
    'planta.diametro_tallo': 'Mide el grosor del tallo en milímetros.',
    'planta.arquitectura': 'Selecciona la forma general de crecimiento.',
    'planta.coloracion': 'Selecciona el color predominante de la planta.',
    'planta.vigor': 'Valora el desarrollo general de la planta.',
    'mazorca.longitud': 'Mide el largo de la mazorca en centímetros.',
    'mazorca.diametro': 'Mide el ancho de la mazorca en centímetros.',
    'mazorca.numero_hileras': 'Cuenta las hileras de granos de la mazorca.',
    'mazorca.forma': 'Elige la forma que más se parece a la mazorca.',
    'mazorca.color': 'Selecciona el color predominante de la mazorca.',
    'mazorca.disposicion_granos': 'Observa cómo se acomodan los granos.',
    'grano.color': 'Selecciona el color predominante del grano.',
    'grano.forma': 'Elige la forma que más se parece al grano.',
    'grano.tamano': 'Selecciona el tamaño observado.',
    'grano.textura': 'Selecciona la textura predominante.',
    'grano.caracteristicas_observadas':
        'Describe las características especiales que observes.',
  };

  // Icono específico para cada dato, tanto en captura como en consulta.
  IconData _iconoCampo(String clave) {
    switch (clave) {
      case 'planta.altura':
        return Icons.straighten_rounded;
      case 'planta.numero_hojas':
        return Icons.eco_rounded;
      case 'planta.diametro_tallo':
        return Icons.circle_outlined;
      case 'planta.arquitectura':
        return Icons.account_tree_rounded;
      case 'planta.coloracion':
        return Icons.palette_rounded;
      case 'planta.vigor':
        return Icons.bolt_rounded;
      case 'mazorca.longitud':
        return Icons.height_rounded;
      case 'mazorca.diametro':
        return Icons.radio_button_unchecked_rounded;
      case 'mazorca.numero_hileras':
        return Icons.view_column_rounded;
      case 'mazorca.forma':
        return Icons.category_rounded;
      case 'mazorca.color':
        return Icons.color_lens_rounded;
      case 'mazorca.disposicion_granos':
        return Icons.grid_on_rounded;
      case 'grano.color':
        return Icons.palette_outlined;
      case 'grano.forma':
        return Icons.grain_rounded;
      case 'grano.tamano':
        return Icons.aspect_ratio_rounded;
      case 'grano.textura':
        return Icons.texture_rounded;
      case 'grano.caracteristicas_observadas':
        return Icons.visibility_rounded;
      default:
        return Icons.notes_rounded;
    }
  }

  Color? _colorMuestra(String opcion) {
    switch (opcion.toLowerCase()) {
      case 'blanco':
        return const Color(0xFFF4F0DF);
      case 'amarillo':
        return const Color(0xFFF6CE48);
      case 'rojo':
        return const Color(0xFFC74A42);
      case 'morado':
      case 'morada':
        return const Color(0xFF8754A2);
      case 'azul':
        return const Color(0xFF527FB8);
      case 'negro':
        return const Color(0xFF36383D);
      case 'verde':
        return const Color(0xFF48915A);
      case 'verde claro':
        return const Color(0xFF94C77A);
      case 'verde oscuro':
        return const Color(0xFF28613A);
      case 'rojiza':
        return const Color(0xFFB75B4A);
      case 'mixto':
        return const Color(0xFFBD9077);
      default:
        return null;
    }
  }

  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;
  Color get verde => colores.primary;
  Color get texto => colores.onSurface;
  Color get secundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;
  Color get fondoInput => colores.surfaceContainerHighest;
  Color get verdeSuave => colores.primaryContainer;

  TextStyle get tituloEstilo =>
      GoogleFonts.dmSerifDisplay(fontSize: 24, color: texto);
  TextStyle get detalleEstilo =>
      GoogleFonts.spaceMono(fontSize: 11, color: secundario, height: 1.5);

  InputDecoration _decoracion(
    String titulo, {
    IconData? icono,
    String? ayuda,
  }) => InputDecoration(
    labelText: titulo,
    hintText: ayuda,
    prefixIcon: icono == null ? null : Icon(icono, color: verde, size: 20),
    filled: true,
    fillColor: fondoInput,
    labelStyle: GoogleFonts.spaceMono(fontSize: 11, color: secundario),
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
      borderSide: BorderSide(color: verde, width: 1.5),
    ),
  );

  Widget _tarjeta({required Widget child}) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: colores.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: borde),
    ),
    child: child,
  );

  Widget _encabezado(String numero, String titulo, String descripcion) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: verde,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          numero,
          style: GoogleFonts.spaceMono(
            color: colores.onPrimary,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: tituloEstilo),
            const SizedBox(height: 4),
            Text(descripcion, style: detalleEstilo),
          ],
        ),
      ),
    ],
  );

  Widget _cabecera({
    required String titulo,
    required String descripcion,
    String etiqueta = 'CAMPO',
  }) {
    final hoy = DateTime.now();
    final fecha =
        '${hoy.day.toString().padLeft(2, '0')}/'
        '${hoy.month.toString().padLeft(2, '0')}/${hoy.year}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(19, 20, 19, 20),
      decoration: BoxDecoration(
        color: verde,
        border: Border(bottom: BorderSide(color: colores.tertiary, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 30,
              color: colores.onPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            descripcion,
            style: GoogleFonts.spaceMono(
              fontSize: 10,
              height: 1.5,
              color: colores.onPrimary.withValues(alpha: .85),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: colores.tertiaryContainer,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  etiqueta,
                  style: GoogleFonts.spaceMono(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: colores.onTertiaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                fecha,
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  color: colores.onPrimary.withValues(alpha: .85),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _seccionVisual({
    required String numero,
    required String titulo,
    required String descripcion,
    required Widget child,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            numero,
            style: GoogleFonts.spaceMono(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colores.tertiary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titulo,
              style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: texto),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(descripcion, style: detalleEstilo),
      const SizedBox(height: 15),
      _tarjeta(child: child),
    ],
  );

  Widget _botonPrincipal({
    required String titulo,
    required IconData icono,
    required VoidCallback? onPressed,
    bool cargando = false,
  }) => SizedBox(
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
        titulo,
        textAlign: TextAlign.center,
        style: GoogleFonts.spaceMono(fontSize: 11, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: verde,
        foregroundColor: colores.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    ),
  );

  String _nombreEtapa(String etapa) {
    switch (etapa) {
      case 'mazorca':
        return 'Mazorca';
      case 'grano':
        return 'Grano';
      default:
        return 'Planta';
    }
  }

  IconData _iconoEtapa(String etapa) {
    switch (etapa) {
      case 'mazorca':
        return Icons.agriculture_outlined;
      case 'grano':
        return Icons.grain_outlined;
      default:
        return Icons.eco_outlined;
    }
  }

  Map<String, DatoCaracterizacion> _datosEtapa(
    CaracterizacionMaizModel registro,
    String etapa,
  ) {
    switch (etapa) {
      case 'mazorca':
        return registro.mazorca;
      case 'grano':
        return registro.grano;
      default:
        return registro.planta;
    }
  }

  bool _tieneDatosEtapa(CaracterizacionMaizModel registro, String etapa) {
    return _datosEtapa(registro, etapa).values.any(
      (dato) => dato.estado != 'no_registrado' && dato.estado.isNotEmpty,
    );
  }

  bool _localTieneEtapa(Map<String, dynamic> fila, String etapa) {
    try {
      final contenido = fila['contenido'];
      final datos = contenido is String ? jsonDecode(contenido) : contenido;
      if (datos is! Map) return false;
      final modelo = CaracterizacionMaizModel.fromJson(
        Map<String, dynamic>.from(datos),
      );
      return _tieneDatosEtapa(modelo, etapa);
    } catch (e) {
      debugPrint('No se pudo filtrar caracterizacion local: $e');
      return false;
    }
  }

  Widget _selectorEtapas({required bool paraRegistro}) {
    final actual = paraRegistro ? _etapaSeleccionada : _filtroEtapa;
    if (!paraRegistro) {
      return Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          for (final etapa in campos.keys)
            ChoiceChip(
              avatar: Icon(
                _iconoEtapa(etapa),
                size: 17,
                color: actual == etapa ? verde : secundario,
              ),
              label: Text(_nombreEtapa(etapa)),
              selected: actual == etapa,
              selectedColor: verdeSuave,
              backgroundColor: colores.surface,
              side: BorderSide(color: actual == etapa ? verde : borde),
              labelStyle: GoogleFonts.spaceMono(
                fontSize: 10,
                fontWeight: actual == etapa
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: actual == etapa ? colores.onPrimaryContainer : texto,
              ),
              onSelected: _guardando
                  ? null
                  : (_) => setState(() => _filtroEtapa = etapa),
            ),
        ],
      );
    }

    const descripciones = <String, String>{
      'planta': 'Altura, hojas, tallo y vigor',
      'mazorca': 'Medidas, forma y disposición',
      'grano': 'Color, forma, tamaño y textura',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final etapa in campos.keys) ...[
          InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: _guardando
                ? null
                : () => setState(() {
                    _etapaSeleccionada = etapa;
                    _seccionFotografia = etapa;
                    _caracteristicaFotografia = null;
                  }),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
              decoration: BoxDecoration(
                color: actual == etapa ? verdeSuave : colores.surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: actual == etapa ? verde : borde,
                  width: actual == etapa ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: actual == etapa ? verde : verdeSuave,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _iconoEtapa(etapa),
                      size: 26,
                      color: actual == etapa ? colores.onPrimary : verde,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nombreEtapa(etapa),
                          style: GoogleFonts.spaceMono(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: texto,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(descripciones[etapa]!, style: detalleEstilo),
                      ],
                    ),
                  ),
                  Icon(
                    actual == etapa
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: actual == etapa ? verde : secundario,
                    size: 25,
                  ),
                ],
              ),
            ),
          ),
          if (etapa != 'grano') const SizedBox(height: 10),
        ],
      ],
    );
  }

  String _nombreParcela(String id) {
    for (final p in _parcelas) {
      if (p.id == id) {
        final nombre = p.nombre?.trim() ?? '';
        return nombre.isNotEmpty ? nombre : 'Parcela sin nombre';
      }
    }
    return 'Parcela no disponible';
  }

  String _nombreGermoplasma(String id) {
    for (final g in _germoplasmas) {
      if (g.id == id) {
        final codigo = g.codigoAccesion?.toString().trim() ?? '';
        final nombre = g.nombreLocal?.toString().trim() ?? '';
        final etiqueta = [
          codigo,
          nombre,
        ].where((v) => v.isNotEmpty).join(' · ');
        return etiqueta.isNotEmpty ? etiqueta : 'Germoplasma sin nombre';
      }
    }
    return 'Germoplasma no disponible';
  }

  final _apiService = ApiService();
  final _repo = CaracterizacionOfflineRepo();
  final _evidenciasRepo = EvidenciaFenotipicaRepo();
  final List<EvidenciaFenotipicaCapturada> _fotosCapturadas = [];
  String _seccionFotografia = 'planta';
  String? _etapaSeleccionada;
  String _filtroEtapa = 'planta';
  String? _caracteristicaFotografia;
  bool _abriendoCamara = false;
  List<Map<String, dynamic>> _evidenciasLocales = [];
  final Map<String, Future<List<Map<String, dynamic>>>>
  _futurosEvidenciasServidor = {};
  bool _cargandoEvidencias = false;

  Future<void> _cargarEvidenciasLocales() async {
    if (!mounted) return;
    setState(() => _cargandoEvidencias = true);
    try {
      final datos = await _evidenciasRepo.obtenerEvidenciasLocales(
        _usuarioEvidencias,
      );
      if (mounted) setState(() => _evidenciasLocales = datos);
    } catch (e) {
      debugPrint('Error consultando evidencias locales: $e');
      if (mounted) _mensaje('No se pudieron consultar las evidencias: $e');
    } finally {
      if (mounted) setState(() => _cargandoEvidencias = false);
    }
  }

  Widget _galeriaEvidenciasLocales(List<Map<String, dynamic>> evidencias) {
    if (evidencias.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          'No hay fotografias locales vinculadas a esta ficha.',
          style: detalleEstilo,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EVIDENCIAS EN EL DISPOSITIVO · ${evidencias.length}',
          style: GoogleFonts.spaceMono(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: texto,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final evidencia in evidencias)
              SizedBox(
                width: 132,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(evidencia['ruta_archivo'].toString()),
                        width: 132,
                        height: 112,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 132,
                          height: 112,
                          color: fondoInput,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${evidencia['seccion'] ?? 'Sin seccion'}'
                      '${evidencia['caracteristica'] == null || evidencia['caracteristica'].toString().isEmpty ? '' : ' · ${evidencia['caracteristica']}'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: detalleEstilo,
                    ),
                    Text(
                      evidencia['sincronizado'] == 1
                          ? 'Sincronizada'
                          : (evidencia['caracterizacion_id'] == null ||
                                evidencia['caracterizacion_id']
                                    .toString()
                                    .isEmpty)
                          ? 'Local · sin ID remoto'
                          : 'Pendiente de envio',
                      style: GoogleFonts.spaceMono(
                        fontSize: 9,
                        color: evidencia['sincronizado'] == 1
                            ? verde
                            : colores.secondary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _evidenciasRegistroServidor(CaracterizacionMaizModel registro) {
    final id = registro.id;
    if (id == null || id.isEmpty) return const SizedBox.shrink();
    final locales = _evidenciasLocales
        .where(
          (e) =>
              e['caracterizacion_id']?.toString() == id &&
              e['seccion']?.toString() == _filtroEtapa,
        )
        .toList();
    final futuroRemotas = _futurosEvidenciasServidor[id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _galeriaEvidenciasLocales(locales),
        const SizedBox(height: 10),
        if (futuroRemotas != null)
          FutureBuilder<List<Map<String, dynamic>>>(
            future: futuroRemotas,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(8),
                  child: LinearProgressIndicator(),
                );
              }
              if (snapshot.hasError) {
                return Text(
                  'No se pudo consultar las evidencias del servidor: ${snapshot.error}',
                  style: detalleEstilo,
                );
              }
              final remotas = (snapshot.data ?? [])
                  .where((foto) => foto['seccion']?.toString() == _filtroEtapa)
                  .toList();
              if (remotas.isEmpty) {
                return Text(
                  'Sin evidencias reportadas por el servidor.',
                  style: detalleEstilo,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EVIDENCIAS EN SERVIDOR · ${remotas.length}',
                    style: GoogleFonts.spaceMono(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: texto,
                    ),
                  ),
                  for (final foto in remotas)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.cloud_done_outlined, color: verde),
                      title: Text(
                        '${foto['seccion'] ?? 'Sin seccion'}'
                        '${foto['caracteristica'] == null ? '' : ' · ${foto['caracteristica']}'}',
                        style: detalleEstilo,
                      ),
                      subtitle: Text(
                        (foto['descripcion'] ??
                                foto['fecha_captura'] ??
                                foto['id'] ??
                                foto['mongo_id'] ??
                                'Evidencia registrada')
                            .toString(),
                        style: detalleEstilo,
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }

  String get _usuarioEvidencias {
    final usuario = widget.usuario;
    if (usuario == null) return 'sesion_local';
    final syncId = usuario.syncId?.toString().trim() ?? '';
    return syncId.isNotEmpty ? syncId : usuario.username;
  }

  Future<void> _tomarFotoEvidencia() async {
    if (_abriendoCamara || _guardando) return;
    setState(() => _abriendoCamara = true);
    try {
      final archivo = await Navigator.of(
        context,
      ).push<File>(MaterialPageRoute(builder: (_) => const CamaraScreen()));
      if (!mounted || archivo == null) return;
      final seccion = _seccionFotografia;
      final caracteristica = _caracteristicaFotografia;
      final etiqueta = caracteristica == null
          ? seccion
          : (campos[seccion]?[caracteristica] ?? caracteristica);
      setState(() {
        _fotosCapturadas.add(
          EvidenciaFenotipicaCapturada(
            archivo: archivo,
            seccion: seccion,
            caracteristica: caracteristica,
            fechaCaptura: DateTime.now(),
            descripcion: 'Evidencia de $etiqueta',
            notas: _observaciones.text.trim().isEmpty
                ? null
                : _observaciones.text.trim(),
            registroCampo: _parcelaId,
            campoOrigen: 'caracterizacion_maiz',
          ),
        );
      });
    } catch (e) {
      if (mounted) _mensaje('No se pudo capturar la fotografia: $e');
    } finally {
      if (mounted) setState(() => _abriendoCamara = false);
    }
  }

  Widget _seccionEvidencias() => _seccionVisual(
    numero: '03',
    titulo: 'Evidencia fotográfica',
    descripcion: 'Agrega fotografías de la etapa seleccionada.',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: verdeSuave,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borde),
          ),
          child: Row(
            children: [
              Icon(_iconoEtapa(_seccionFotografia), color: verde),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Fotografías de ${_nombreEtapa(_seccionFotografia)}',
                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: texto,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SelectorGeneral(
          key: ValueKey('caracteristica_$_seccionFotografia'),
          titulo: 'Caracteristica (opcional)',
          icono: Icons.fact_check_outlined,
          valor: _caracteristicaFotografia,
          permitirLimpiar: true,
          opciones: [
            for (final entrada in campos[_seccionFotografia]!.entries)
              OpcionSelector(entrada.key, entrada.value),
          ],
          onChanged: (valor) =>
              setState(() => _caracteristicaFotografia = valor),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _abriendoCamara || _guardando ? null : _tomarFotoEvidencia,
          icon: const Icon(Icons.add_a_photo_outlined),
          label: Text(
            _abriendoCamara ? 'Abriendo camara...' : 'Tomar fotografia',
          ),
        ),
        if (_fotosCapturadas.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            '${_fotosCapturadas.length} fotografia(s) agregadas',
            style: detalleEstilo,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              for (var i = 0; i < _fotosCapturadas.length; i++)
                SizedBox(
                  width: 104,
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.file(
                          _fotosCapturadas[i].archivo,
                          width: 104,
                          height: 86,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(
                            height: 86,
                            child: Icon(Icons.broken_image_outlined),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _fotosCapturadas[i].seccion,
                              overflow: TextOverflow.ellipsis,
                              style: detalleEstilo,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Quitar fotografia',
                            onPressed: _guardando
                                ? null
                                : () => setState(
                                    () => _fotosCapturadas.removeAt(i),
                                  ),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 9),
        Text(
          'La parcela y el germoplasma ya estan vinculados a la ficha. '
          'Las fotografias se guardan con la caracterizacion y reciben el ID '
          'del servidor al sincronizarse.',
          style: detalleEstilo,
        ),
      ],
    ),
  );

  Future<void> _guardarEvidenciasCapturadas({
    String? servidorId,
    String? registroLocalClave,
  }) async {
    if (_fotosCapturadas.isEmpty) return;
    final ficha = _fichaActiva;
    if (ficha == null || ficha.isEmpty) {
      throw StateError('No existe una ficha activa para las fotografias.');
    }
    final fotos = List<EvidenciaFenotipicaCapturada>.from(_fotosCapturadas);
    final guardadas = await _evidenciasRepo.guardarFotografias(
      usuarioId: _usuarioEvidencias,
      ficha: ficha,
      registroLocalClave: servidorId == null ? registroLocalClave : null,
      caracterizacionId: servidorId,
      fotos: fotos,
    );
    if (guardadas != fotos.length) {
      throw StateError('No se guardaron todas las fotografias.');
    }
    if (mounted) setState(() => _fotosCapturadas.clear());
    await _cargarEvidenciasLocales();
  }

  List<Map<String, dynamic>> _fichas = [];
  List<Map<String, dynamic>> _locales = [];
  String? _fichaActiva;
  int _paso = 0;
  bool _sincronizando = false;
  String? _edicionServidorId;
  late final List<String> _claves = [
    for (final grupo in campos.entries)
      for (final campo in grupo.value.keys) '${grupo.key}.${campo}',
    'observaciones',
  ];
  String get _fichaActual => _fichaActiva ?? '';
  int get _completados => _claves
      .where(
        (k) => k == 'observaciones'
            ? _observaciones.text.trim().isNotEmpty
            : _estados[k] != 'no_registrado',
      )
      .length;

  Future<void> _cargarLocal() async {
    await _cargarEvidenciasLocales();
    final fichas = await _repo.fichas();
    final registros = await _repo.registros();
    if (mounted) {
      setState(() {
        _fichas = fichas;
        _locales = registros;
      });
    }
  }

  Future<void> _sincronizar({bool manual = false}) async {
    if (_sincronizando || _guardando) return;
    if (mounted) setState(() => _sincronizando = true);

    var caracterizacionesEnviadas = 0;
    var evidenciasEnviadas = 0;
    final errores = <String>[];
    try {
      try {
        caracterizacionesEnviadas = await _repo.sincronizar(_apiService);
      } catch (e) {
        errores.add('caracterizaciones: $e');
        debugPrint('No se pudieron sincronizar caracterizaciones: $e');
      }

      try {
        final ids = await _repo.idsSincronizados();
        for (final entrada in ids.entries) {
          await _evidenciasRepo.vincularCaracterizacion(
            usuarioId: _usuarioEvidencias,
            registroLocalClave: entrada.key,
            caracterizacionId: entrada.value,
          );
        }
        evidenciasEnviadas = await _evidenciasRepo.sincronizar(
          _usuarioEvidencias,
        );
      } catch (e) {
        errores.add('fotografías: $e');
        debugPrint('No se pudieron sincronizar evidencias: $e');
      }

      await _cargarLocal();
      if (caracterizacionesEnviadas > 0 || manual) {
        await _listar();
      }
      if (!mounted) return;

      if (manual) {
        final pendientesRegistros = _locales
            .where((r) => r['sincronizado'] != 1)
            .length;
        final pendientesFotos = _evidenciasLocales
            .where((r) => r['sincronizado'] != 1)
            .length;
        if (errores.isNotEmpty) {
          _mensaje(
            'No se pudo completar la sincronización: ${errores.join(' / ')}',
          );
        } else if (pendientesRegistros > 0 || pendientesFotos > 0) {
          _mensaje(
            'Enviadas: $caracterizacionesEnviadas caracterizaciones y '
            '$evidenciasEnviadas fotografías. Quedan '
            '$pendientesRegistros registros y $pendientesFotos fotografías '
            'pendientes. Las fotografias antiguas sin registro asociado pueden vincularse manualmente.',
          );
        } else {
          _mensaje('Sincronización completada. No hay pendientes.');
        }
      } else if (caracterizacionesEnviadas > 0 || evidenciasEnviadas > 0) {
        _mensaje(
          'Sincronizadas: $caracterizacionesEnviadas caracterizaciones y '
          '$evidenciasEnviadas fotografías.',
        );
      }
    } catch (e) {
      debugPrint('Error durante la sincronización: $e');
      if (manual && mounted) _mensaje('No se pudo sincronizar: $e');
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

  Future<void> _crearFicha() async {
    if (_etapaSeleccionada == null) {
      _mensaje('Selecciona primero Planta, Mazorca o Grano.');
      return;
    }
    if (_parcelaId == null || _germoplasmaId == null) {
      _mensaje('Selecciona una parcela y un germoplasma.');
      return;
    }
    _limpiarCaracteristicas();
    await _repo.crearFicha(_parcelaId!, _germoplasmaId!);
    await _cargarLocal();
    if (!mounted) return;
    setState(() {
      _fichaActiva = _repo.claveFicha(_parcelaId!, _germoplasmaId!);
      _claveGuardadaEnProceso = null;
      _paso = 0;
      _seccionFotografia = _etapaSeleccionada!;
      _caracteristicaFotografia = null;
    });
  }

  void _abrirFicha(Map<String, dynamic> ficha) {
    _limpiarCaracteristicas();
    setState(() {
      _edicionServidorId = null;
      _parcelaId = ficha['parcela_id'] as String;
      _germoplasmaId = ficha['germoplasma_id'] as String;
      _fichaActiva = ficha['clave'] as String;
      _claveGuardadaEnProceso = null;
      _paso = 0;
      _pestana = 0;
      _etapaSeleccionada ??= 'planta';
      _seccionFotografia = _etapaSeleccionada!;
    });
  }

  String? _parcelaId;
  String? _germoplasmaId;
  List<ParcelaModel> _parcelas = [];
  List<GermoplasmaModel> _germoplasmas = [];
  bool _cargandoOpciones = false;
  final _observaciones = TextEditingController();
  final Map<String, String> _estados = {};
  final Map<String, TextEditingController> _valores = {};
  final Map<String, TextEditingController> _unidades = {};
  final Map<String, bool> _modoManualValores = {};
  List<CaracterizacionMaizModel> _registros = [];
  bool _guardando = false;
  String? _claveGuardadaEnProceso;
  bool _cargando = false;
  String? _errorListado;
  int _pestana = 0;

  @override
  void initState() {
    super.initState();
    for (final grupo in campos.entries) {
      for (final nombre in grupo.value.keys) {
        final clave = '${grupo.key}.$nombre';
        _estados[clave] = 'no_registrado';
        _valores[clave] = TextEditingController();
        _unidades[clave] = TextEditingController(text: unidades[clave] ?? '');
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _cargarOpciones();
      await _cargarLocal();
      await _listar();
      await _sincronizar();
    });
  }

  @override
  void dispose() {
    _observaciones.dispose();
    for (final c in _valores.values) {
      c.dispose();
    }
    for (final c in _unidades.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarOpciones() async {
    if (!mounted) return;
    setState(() => _cargandoOpciones = true);
    try {
      final localesP = await ConsultaOffline.modelos<ParcelaModel>(
        'parcelas_offline',
        ParcelaModel.fromJson,
      );
      final localesG = await ConsultaOffline.modelos<GermoplasmaModel>(
        'germoplasmas_offline',
        GermoplasmaModel.fromJson,
      );
      if (mounted)
        setState(() {
          _parcelas = localesP;
          _germoplasmas = localesG;
        });
    } catch (e) {
      debugPrint('Error leyendo catálogos locales: $e');
    }
    try {
      final datos = await _apiService.obtenerParcelas();
      if (mounted && datos.isNotEmpty) setState(() => _parcelas = datos);
    } catch (e) {
      debugPrint('Parcelas: caché local ($e)');
    }
    try {
      final datos = await _apiService.obtenerGermoplasmas();
      if (mounted && datos.isNotEmpty) setState(() => _germoplasmas = datos);
    } catch (e) {
      debugPrint('Germoplasmas: caché local ($e)');
    }
    if (mounted)
      setState(() {
        if (!_parcelas.any((p) => p.id == _parcelaId)) _parcelaId = null;
        if (!_germoplasmas.any((g) => g.id == _germoplasmaId))
          _germoplasmaId = null;
        _cargandoOpciones = false;
      });
  }

  bool _uuidValido(String value) => RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(value.trim());

  void _mensaje(String texto) {
    if (!mounted) return;
    final error =
        texto.toLowerCase().contains('no se pudo') ||
        texto.toLowerCase().contains('falta') ||
        texto.toLowerCase().contains('selecciona');
    final color = error ? colores.error : verde;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withOpacity(0.45)),
        ),
        content: Row(
          children: [
            Icon(
              error
                  ? Icons.info_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, DatoCaracterizacion> _grupo(String nombre) {
    return {
      for (final campo in campos[nombre]!.keys)
        campo: DatoCaracterizacion(
          estado: _estados['$nombre.$campo']!,
          valor: _estados['$nombre.$campo'] == 'conocido'
              ? _valores['$nombre.$campo']!.text.trim()
              : null,
          unidad:
              unidades.containsKey('$nombre.$campo') &&
                  _estados['$nombre.$campo'] == 'conocido' &&
                  _unidades['$nombre.$campo']!.text.trim().isNotEmpty
              ? _unidades['$nombre.$campo']!.text.trim()
              : null,
        ),
    };
  }

  Future<void> _guardar() async {
    if (_edicionServidorId != null) {
      await _actualizarServidor();
      return;
    }
    if (_fichaActiva == null || _parcelaId == null || _germoplasmaId == null) {
      _mensaje('Primero selecciona una parcela y un germoplasma.');
      return;
    }
    final etapa = _etapaSeleccionada;
    if (etapa == null) {
      _mensaje('Selecciona una parte de la planta para registrar.');
      return;
    }
    if (_registradosGrupo(etapa) == 0) {
      _mensaje(
        'Registra al menos una característica de ${_nombreEtapa(etapa)}.',
      );
      return;
    }
    for (final campo in campos[etapa]!.keys) {
      final clave = '$etapa.$campo';
      if (_estados[clave] == 'conocido' &&
          _valores[clave]!.text.trim().isEmpty) {
        _mensaje('Falta el valor de ${campos[etapa]![campo]}.');
        return;
      }
    }
    setState(() => _guardando = true);
    var guardadoCompleto = false;
    try {
      final registro = CaracterizacionMaizModel(
        parcelaId: _parcelaId!,
        germoplasmaId: _germoplasmaId!,
        planta: _grupo('planta'),
        mazorca: _grupo('mazorca'),
        grano: _grupo('grano'),
        observacionesGenerales: _observaciones.text.trim().isEmpty
            ? null
            : _observaciones.text.trim(),
      );
      _claveGuardadaEnProceso ??= await _repo.guardar(_fichaActiva!, registro);
      if (_fotosCapturadas.isNotEmpty) {
        await _guardarEvidenciasCapturadas(
          registroLocalClave: _claveGuardadaEnProceso,
        );
      }
      guardadoCompleto = true;
      _claveGuardadaEnProceso = null;
      if (!mounted) return;
      _limpiarCaracteristicas();
      setState(() {
        _fichaActiva = null;
        _edicionServidorId = null;
        _paso = 0;
        _pestana = 1;
        _filtroEtapa = etapa;
        _etapaSeleccionada = null;
        _seccionFotografia = 'planta';
        _caracteristicaFotografia = null;
      });
      await _cargarLocal();
      _mensaje('Caracterizacion y fotografias guardadas en el dispositivo.');
    } catch (e) {
      if (mounted) {
        _mensaje(
          'No se pudo completar el guardado local: $e. '
          'Puedes reintentar sin crear otra caracterizacion.',
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
    if (guardadoCompleto && mounted) {
      await _sincronizar();
    }
  }

  void _limpiarCaracteristicas() {
    setState(() {
      for (final key in _estados.keys) {
        _estados[key] = 'no_registrado';
        _valores[key]!.clear();
        _unidades[key]!.text = unidades[key] ?? '';
      }
      _observaciones.clear();
      _modoManualValores.clear();
    });
  }

  Future<void> _listar() async {
    if (!mounted) return;
    setState(() {
      _cargando = true;
      _errorListado = null;
    });
    try {
      final resultado = await _apiService.obtenerCaracterizacionesMaiz();
      if (mounted) setState(() => _registros = resultado);
    } catch (e) {
      if (mounted) setState(() => _errorListado = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Widget _ids() {
    final parcelas = <String, ParcelaModel>{};
    for (final p in _parcelas) {
      if (p.id != null && _uuidValido(p.id!)) parcelas[p.id!] = p;
    }
    final germoplasmas = <String, GermoplasmaModel>{};
    for (final g in _germoplasmas) {
      if (g.id != null && _uuidValido(g.id!)) germoplasmas[g.id!] = g;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_cargandoOpciones) const LinearProgressIndicator(),
        SelectorGeneral(
          titulo: 'Parcela',
          icono: Icons.landscape_outlined,
          obligatorio: true,
          valor: parcelas.containsKey(_parcelaId) ? _parcelaId : null,
          opciones: parcelas.entries
              .map(
                (e) => OpcionSelector(
                  e.key,
                  e.value.nombre?.trim().isNotEmpty == true
                      ? e.value.nombre!.trim()
                      : 'Parcela sin nombre',
                ),
              )
              .toList(),
          onChanged: (v) {
            if (!_guardando) setState(() => _parcelaId = v);
          },
        ),
        const SizedBox(height: 12),
        SelectorGeneral(
          titulo: 'Germoplasma',
          icono: Icons.grass_outlined,
          obligatorio: true,
          valor: germoplasmas.containsKey(_germoplasmaId)
              ? _germoplasmaId
              : null,
          opciones: germoplasmas.entries.map((e) {
            final codigo = e.value.codigoAccesion?.toString().trim() ?? '';
            final nombre = e.value.nombreLocal?.toString().trim() ?? '';
            final etiqueta = [
              codigo,
              nombre,
            ].where((x) => x.isNotEmpty).join(' · ');
            return OpcionSelector(
              e.key,
              etiqueta.isEmpty ? 'Germoplasma sin nombre' : etiqueta,
            );
          }).toList(),
          onChanged: (v) {
            if (!_guardando) setState(() => _germoplasmaId = v);
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _cargandoOpciones ? null : _cargarOpciones,
          icon: const Icon(Icons.refresh),
          label: const Text('Actualizar opciones'),
        ),
      ],
    );
  }

  Widget _caracteristica(String grupo, String campo, String etiqueta) {
    final clave = '$grupo.$campo';
    final conocido = _estados[clave] == 'conocido';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: fondoInput,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: GoogleFonts.spaceMono(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: texto,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            key: ValueKey('estado_$clave'),
            initialValue: _estados[clave],
            isExpanded: true,
            decoration: _decoracion('Estado de la característica'),
            items: estados.entries
                .map(
                  (e) => DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: _guardando
                ? null
                : (valor) {
                    if (valor == null) return;
                    setState(() {
                      _estados[clave] = valor;
                      if (valor != 'conocido') {
                        _valores[clave]!.clear();
                        _unidades[clave]!.clear();
                      } else if (_unidades[clave]!.text.isEmpty) {
                        _unidades[clave]!.text = unidades[clave] ?? '';
                      }
                    });
                  },
          ),
          if (conocido) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _valores[clave],
              decoration: _decoracion('Valor *'),
              validator: (_) =>
                  _estados[clave] == 'conocido' &&
                      _valores[clave]!.text.trim().isEmpty
                  ? 'Ingresa el valor'
                  : null,
            ),
            if (unidades.containsKey(clave)) ...[
              const SizedBox(height: 10),
              Text('Unidad: ${unidades[clave]}', style: detalleEstilo),
            ],
          ],
        ],
      ),
    );
  }

  Widget _fichasVista() => RefreshIndicator(
    onRefresh: () async {
      await _cargarOpciones();
      await _cargarLocal();
    },
    child: ListView(
      key: const PageStorageKey<String>('maiz_seleccion'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        _cabecera(
          titulo: 'Nueva caracterización',
          descripcion: 'Registro morfológico de planta, mazorca y grano',
          etiqueta: 'NUEVO',
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _seccionVisual(
                    numero: '01',
                    titulo: 'Parte de la planta',
                    descripcion:
                        'Elige qué deseas caracterizar. Solo se mostrarán los descriptores correspondientes.',
                    child: _selectorEtapas(paraRegistro: true),
                  ),
                  const SizedBox(height: 25),
                  _seccionVisual(
                    numero: '02',
                    titulo: 'Datos generales',
                    descripcion:
                        'Identifica la parcela y el germoplasma de la caracterización.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [_ids()],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _botonPrincipal(
                    titulo: 'Abrir formulario de la etapa',
                    icono: Icons.arrow_forward_rounded,
                    onPressed:
                        _guardando ||
                            _cargandoOpciones ||
                            _etapaSeleccionada == null ||
                            _parcelaId == null ||
                            _germoplasmaId == null
                        ? null
                        : _crearFicha,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Los datos se guardan primero en el dispositivo y se sincronizan cuando haya conexión.',
                    textAlign: TextAlign.center,
                    style: detalleEstilo,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _capturaPaso() {
    final clave = _claves[_paso];
    if (clave == 'observaciones') {
      return _tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _encabezado(
              '18',
              'Observaciones generales',
              'Agrega comentarios opcionales sobre esta caracterización.',
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _observaciones,
              maxLines: 5,
              onChanged: (_) => setState(() {}),
              decoration: _decoracion('Observaciones (opcional)'),
            ),
          ],
        ),
      );
    }
    final partes = clave.split('.');
    final grupo = partes.first;
    final campo = partes.last;
    final etiqueta = campos[grupo]![campo]!;
    final estado = _estados[clave]!;
    final icono = _iconoCampo(clave);
    final opciones = opcionesRapidas[clave];
    final esNumero = unidades.containsKey(clave) || campo.startsWith('numero_');
    return _tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, color: verde),
              const SizedBox(width: 9),
              Text(
                grupo[0].toUpperCase() + grupo.substring(1),
                style: GoogleFonts.spaceMono(
                  color: verde,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text('${_paso + 1} / ${_claves.length}', style: detalleEstilo),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: verdeSuave,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icono, color: verde, size: 27),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  etiqueta,
                  style: GoogleFonts.dmSerifDisplay(fontSize: 27, color: texto),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ayudasCampo[clave] ??
                'Selecciona el estado y registra el valor observado.',
            style: detalleEstilo,
          ),
          const SizedBox(height: 17),
          for (final opcion in estados.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _guardando
                    ? null
                    : () => setState(() {
                        _estados[clave] = opcion.key;
                        if (opcion.key != 'conocido') {
                          _valores[clave]!.clear();
                          _unidades[clave]!.clear();
                        } else if (_unidades[clave]!.text.isEmpty) {
                          _unidades[clave]!.text = unidades[clave] ?? '';
                        }
                      }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    color: estado == opcion.key ? verdeSuave : fondoInput,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: estado == opcion.key ? verde : borde,
                      width: estado == opcion.key ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        estado == opcion.key
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: estado == opcion.key ? verde : secundario,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          opcion.value,
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            color: texto,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (estado == 'conocido') ...[
            const SizedBox(height: 12),
            if (opciones != null) ...[
              Text('Elige una opción (o escribe otra):', style: detalleEstilo),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final opcion in opciones)
                    ChoiceChip(
                      selected: _valores[clave]!.text == opcion,
                      onSelected: _guardando
                          ? null
                          : (_) =>
                                setState(() => _valores[clave]!.text = opcion),
                      avatar: _colorMuestra(opcion) == null
                          ? null
                          : Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: _colorMuestra(opcion),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colores.outlineVariant,
                                ),
                              ),
                            ),
                      label: Text(opcion),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _valores[clave],
              autofocus: false,
              onChanged: (_) => setState(() {}),
              keyboardType: esNumero
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : TextInputType.text,
              decoration: _decoracion(
                opciones == null
                    ? 'Valor observado *'
                    : 'Valor seleccionado o personalizado *',
                icono: icono,
                ayuda: opciones == null
                    ? 'Escribe el valor observado'
                    : 'Puedes escribir una opción diferente',
              ),
            ),
            if (unidades.containsKey(clave)) ...[
              const SizedBox(height: 12),
              Text('Unidad: ${unidades[clave]}', style: detalleEstilo),
            ],
          ],
        ],
      ),
    );
  }

  int _registradosGrupo(String grupo) => campos[grupo]!.keys.where((campo) {
    return _estados['$grupo.$campo'] != 'no_registrado';
  }).length;

  Widget _valorConModo(String clave, List<String> opciones, String etiqueta) {
    final controlador = _valores[clave]!;
    final manual =
        _modoManualValores[clave] ??
        (controlador.text.trim().isNotEmpty &&
            !opciones.contains(controlador.text.trim()));
    final actual = controlador.text.trim();
    final items = <String>{...opciones, if (actual.isNotEmpty) actual}.toList();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: manual
              ? TextField(
                  key: ValueKey('valor_manual_$clave'),
                  controller: controlador,
                  enabled: !_guardando,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: etiqueta,
                    hintText: 'Escribe ${etiqueta.toLowerCase()}',
                    filled: true,
                    fillColor: colores.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide(color: borde),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(13),
                      borderSide: BorderSide(color: verde, width: 1.5),
                    ),
                  ),
                )
              : SelectorGeneral(
                  key: ValueKey('valor_lista_$clave'),
                  titulo: etiqueta,
                  icono: _iconoCampo(clave),
                  valor: items.contains(actual) && actual.isNotEmpty
                      ? actual
                      : null,
                  opciones: items
                      .map((opcion) => OpcionSelector(opcion, opcion))
                      .toList(),
                  onChanged: (valor) {
                    if (_guardando || valor == null) return;
                    setState(() => controlador.text = valor);
                  },
                ),
        ),
        const SizedBox(width: 5),
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: PopupMenuButton<String>(
            tooltip: 'Cambiar tipo de captura',
            enabled: !_guardando,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 145),
            icon: Icon(
              manual ? Icons.keyboard_outlined : Icons.list_alt_rounded,
              size: 22,
              color: verde,
            ),
            onSelected: (modo) => setState(() {
              _modoManualValores[clave] = modo == 'manual';
            }),
            itemBuilder: (context) => [
              PopupMenuItem<String>(
                value: 'lista',
                child: Row(
                  children: [
                    const Icon(Icons.list_alt_rounded, size: 18),
                    const SizedBox(width: 9),
                    const Text('Elegir de lista'),
                    if (!manual) ...[
                      const Spacer(),
                      const Icon(Icons.check_rounded, size: 17),
                    ],
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'manual',
                child: Row(
                  children: [
                    const Icon(Icons.keyboard_outlined, size: 18),
                    const SizedBox(width: 9),
                    const Text('Escribir manual'),
                    if (manual) ...[
                      const Spacer(),
                      const Icon(Icons.check_rounded, size: 17),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _campoAgrupado(String grupo, String campo, String etiqueta) {
    final clave = '$grupo.$campo';
    final estado = _estados[clave] ?? 'no_registrado';
    final opciones = opcionesRapidas[clave];
    final numerico = unidades.containsKey(clave) || campo.startsWith('numero_');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fondoInput.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(_iconoCampo(clave), size: 19, color: verde),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  etiqueta,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: texto,
                  ),
                ),
              ),
              if (estado != 'no_registrado')
                Icon(Icons.check_circle_rounded, size: 17, color: verde),
            ],
          ),
          const SizedBox(height: 10),
          SelectorGeneral(
            key: ValueKey('estado_$clave'),
            titulo: 'Estado de la caracteristica',
            icono: Icons.fact_check_outlined,
            valor: estado,
            opciones: estados.entries
                .map((e) => OpcionSelector(e.key, e.value))
                .toList(),
            onChanged: (valor) {
              if (_guardando || valor == null) return;
              setState(() {
                _estados[clave] = valor;
                if (valor != 'conocido') {
                  _valores[clave]!.clear();
                  _unidades[clave]!.text = unidades[clave] ?? '';
                }
              });
            },
          ),
          if (estado == 'conocido') ...[
            const SizedBox(height: 11),
            if (opciones != null)
              _valorConModo(clave, opciones, etiqueta)
            else
              TextField(
                controller: _valores[clave],
                enabled: !_guardando,
                keyboardType: numerico
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : TextInputType.text,
                decoration: _decoracion(
                  'Valor observado',
                  ayuda: 'Escribe el valor observado',
                ),
              ),
            if (unidades.containsKey(clave)) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text('Unidad: ${unidades[clave]}', style: detalleEstilo),
              ),
            ],
          ],
          if (estado == 'no_registrado')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(ayudasCampo[clave] ?? '', style: detalleEstilo),
            ),
        ],
      ),
    );
  }

  Widget _formulario() {
    if (_fichaActiva == null || _etapaSeleccionada == null) {
      return _fichasVista();
    }
    final etapa = _etapaSeleccionada!;
    final nombre = _nombreEtapa(etapa);
    final enEvidencias = _paso == 1;

    return ListView(
      key: const PageStorageKey<String>('maiz_formulario'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        _cabecera(
          titulo: 'Caracterización de maíz',
          descripcion: 'Captura de características y evidencias fenotípicas',
          etiqueta: nombre.toUpperCase(),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Volver a datos generales',
                        onPressed: _guardando
                            ? null
                            : () => setState(() {
                                _fichaActiva = null;
                                _edicionServidorId = null;
                                _paso = 0;
                              }),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nombreParcela(_parcelaId!),
                              style: GoogleFonts.dmSerifDisplay(
                                fontSize: 22,
                                color: texto,
                              ),
                            ),
                            Text(
                              _nombreGermoplasma(_germoplasmaId!),
                              style: detalleEstilo,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _tarjeta(
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: verdeSuave,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _iconoEtapa(etapa),
                            color: verde,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Caracterización de $nombre',
                                style: GoogleFonts.dmSerifDisplay(
                                  fontSize: 22,
                                  color: texto,
                                ),
                              ),
                              Text(
                                enEvidencias
                                    ? 'Observaciones y evidencia fotográfica'
                                    : 'Descriptores morfológicos',
                                style: detalleEstilo,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 19),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Paso ${_paso + 1} de 2',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: texto,
                          ),
                        ),
                      ),
                      Text(
                        enEvidencias ? 'OBSERVACIONES' : 'CARACTERÍSTICAS',
                        style: GoogleFonts.spaceMono(
                          fontSize: 9,
                          color: secundario,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: (_paso + 1) / 2,
                    minHeight: 6,
                    backgroundColor: fondoInput,
                    color: verde,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  const SizedBox(height: 25),
                  _seccionVisual(
                    numero: enEvidencias ? '02' : '01',
                    titulo: enEvidencias
                        ? 'Observaciones de $nombre'
                        : 'Características de ${nombre.toLowerCase()}',
                    descripcion: enEvidencias
                        ? 'Agrega notas de campo sobre la etapa seleccionada.'
                        : 'Registra los descriptores de $nombre. Selecciona el estado de cada característica.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!enEvidencias) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: verdeSuave,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${_registradosGrupo(etapa)} de ${campos[etapa]!.length} descriptores registrados',
                              style: GoogleFonts.spaceMono(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: colores.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          for (final campo in campos[etapa]!.entries)
                            _campoAgrupado(etapa, campo.key, campo.value),
                        ] else ...[
                          TextField(
                            controller: _observaciones,
                            maxLines: 4,
                            onChanged: (_) => setState(() {}),
                            decoration: _decoracion(
                              'Observaciones generales (opcional)',
                              icono: Icons.notes_outlined,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (enEvidencias) ...[
                    const SizedBox(height: 25),
                    _seccionEvidencias(),
                  ],
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _guardando || !enEvidencias
                              ? null
                              : () => setState(() => _paso = 0),
                          icon: const Icon(Icons.chevron_left),
                          label: Text(
                            'Anterior',
                            style: GoogleFonts.spaceMono(fontSize: 10),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: verde,
                            side: BorderSide(color: borde),
                            minimumSize: const Size(0, 50),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _botonPrincipal(
                          titulo: 'Continuar',
                          icono: Icons.chevron_right,
                          onPressed: _guardando || enEvidencias
                              ? null
                              : () {
                                  if (_registradosGrupo(etapa) == 0) {
                                    _mensaje(
                                      'Registra al menos una característica de $nombre.',
                                    );
                                    return;
                                  }
                                  for (final campo in campos[etapa]!.keys) {
                                    final clave = '$etapa.$campo';
                                    if (_estados[clave] == 'conocido' &&
                                        _valores[clave]!.text.trim().isEmpty) {
                                      _mensaje(
                                        'Falta el valor de ${campos[etapa]![campo]}.',
                                      );
                                      return;
                                    }
                                  }
                                  FocusScope.of(context).unfocus();
                                  setState(() => _paso = 1);
                                },
                        ),
                      ),
                    ],
                  ),
                  if (enEvidencias) ...[
                    const SizedBox(height: 16),
                    _botonPrincipal(
                      titulo: _guardando
                          ? 'Guardando...'
                          : _edicionServidorId == null
                          ? 'Guardar registro en el dispositivo'
                          : 'Actualizar registro en el servidor',
                      icono: Icons.save_outlined,
                      onPressed: _guardando ? null : _guardar,
                      cargando: _guardando,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _edicionServidorId == null
                          ? 'El registro se conserva sin internet y se sincroniza cuando haya conexión.'
                          : 'La edición de un registro del servidor requiere conexión.',
                      textAlign: TextAlign.center,
                      style: detalleEstilo,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _eliminarServidor(CaracterizacionMaizModel registro) async {
    final id = registro.id?.trim();
    if (id == null || id.isEmpty) {
      _mensaje('Este registro no tiene identificador del servidor.');
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Eliminar caracterización'),
        content: Text(
          '¿Eliminar definitivamente el registro de '
          '${_nombreParcela(registro.parcelaId)} y sus fotografías? '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogo, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogo).colorScheme.error,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    var evidenciasEliminadas = 0;
    try {
      const limite = 50;
      final evidencias = <Map<String, dynamic>>[];
      final idsEncontrados = <String>{};
      var pagina = 1;
      while (true) {
        if (pagina > 100) {
          throw StateError(
            'Demasiadas páginas de evidencias; se canceló la eliminación.',
          );
        }
        final lote = await _evidenciasRepo.listarServidor(
          caracterizacionId: id,
          limite: limite,
          pagina: pagina,
        );
        for (final foto in lote) {
          final idAsociado = foto['caracterizacion_id']?.toString().trim();
          if (idAsociado == null || idAsociado.isEmpty) {
            throw StateError(
              'El listado de evidencias no incluye caracterizacion_id. '
              'Se canceló la eliminación por seguridad.',
            );
          }
          if (idAsociado != id) {
            throw StateError(
              'El servidor devolvió evidencias de otra caracterización. '
              'Se canceló la eliminación por seguridad.',
            );
          }
          final idEvidencia = (foto['id'] ?? '').toString().trim().isNotEmpty
              ? foto['id'].toString().trim()
              : (foto['mongo_id'] ?? '').toString().trim();
          if (idEvidencia.isEmpty) {
            throw StateError(
              'Una evidencia no incluye id ni mongo_id; '
              'se canceló la eliminación por seguridad.',
            );
          }
          if (idsEncontrados.add(idEvidencia)) {
            evidencias.add({...foto, 'mongo_id': idEvidencia});
          }
        }
        if (lote.length < limite) break;
        pagina++;
      }

      for (final foto in evidencias) {
        await _evidenciasRepo.eliminarServidor(foto['mongo_id'].toString());
        evidenciasEliminadas++;
      }

      await _apiService.eliminarCaracterizacionMaiz(id);
      await _repo.quitarPorServidorId(id);
      _futurosEvidenciasServidor.remove(id);

      try {
        final fotosLocales = await _evidenciasRepo.obtenerEvidenciasLocales(
          _usuarioEvidencias,
          caracterizacionId: id,
        );
        for (final foto in fotosLocales) {
          await _evidenciasRepo.eliminarLocal(
            foto['clave'].toString(),
            _usuarioEvidencias,
          );
        }
      } catch (e) {
        debugPrint('Caracterización eliminada; limpieza local pendiente: $e');
      }

      await _cargarLocal();
      await _listar();
      if (mounted) {
        _mensaje(
          'Caracterización eliminada y $evidenciasEliminadas '
          'fotografía(s) eliminadas del servidor.',
        );
      }
    } catch (e) {
      debugPrint('Error eliminando caracterización y evidencias: $e');
      if (mounted) {
        _mensaje(
          'No se completó la eliminación. Se eliminaron '
          '$evidenciasEliminadas evidencia(s). '
          'La caracterización puede seguir en el servidor. Error: $e',
        );
      }
    }
  }

  void _cargarRegistroParaEditar(CaracterizacionMaizModel registro) {
    if (registro.id == null || registro.id!.isEmpty) {
      _mensaje('No se puede editar un registro sin ID del servidor.');
      return;
    }
    setState(() {
      _edicionServidorId = registro.id;
      _parcelaId = registro.parcelaId;
      _germoplasmaId = registro.germoplasmaId;
      for (final grupo in campos.keys) {
        final datos = grupo == 'planta'
            ? registro.planta
            : grupo == 'mazorca'
            ? registro.mazorca
            : registro.grano;
        for (final campo in campos[grupo]!.keys) {
          final clave = '$grupo.$campo';
          final dato = datos[campo];
          _estados[clave] = dato?.estado ?? 'no_registrado';
          _valores[clave]!.text = dato?.valor?.toString() ?? '';
          _modoManualValores[clave] =
              _valores[clave]!.text.isNotEmpty &&
              !(opcionesRapidas[clave]?.contains(_valores[clave]!.text) ??
                  true);
          _unidades[clave]!.text = dato?.unidad ?? unidades[clave] ?? '';
        }
      }
      _observaciones.text = registro.observacionesGenerales ?? '';
      _etapaSeleccionada = _filtroEtapa;
      _seccionFotografia = _filtroEtapa;
      _caracteristicaFotografia = null;
      _paso = 0;
      _pestana = 0;
      _fichaActiva = _repo.claveFicha(
        registro.parcelaId,
        registro.germoplasmaId,
      );
    });
  }

  Future<void> _actualizarServidor() async {
    final id = _edicionServidorId;
    if (id == null) return;
    final etapa = _etapaSeleccionada;
    if (etapa == null) {
      _mensaje('Selecciona una etapa para registrar.');
      return;
    }
    if (_registradosGrupo(etapa) == 0) {
      _mensaje(
        'Registra al menos una característica de ${_nombreEtapa(etapa)}.',
      );
      return;
    }
    for (final campo in campos[etapa]!.keys) {
      final clave = '$etapa.$campo';
      if (_estados[clave] == 'conocido' &&
          _valores[clave]!.text.trim().isEmpty) {
        _mensaje('Falta el valor de ${campos[etapa]![campo]}.');
        return;
      }
    }
    setState(() => _guardando = true);
    try {
      final cambios = CaracterizacionMaizModel(
        parcelaId: _parcelaId!,
        germoplasmaId: _germoplasmaId!,
        planta: _grupo('planta'),
        mazorca: _grupo('mazorca'),
        grano: _grupo('grano'),
        observacionesGenerales: _observaciones.text.trim().isEmpty
            ? null
            : _observaciones.text.trim(),
      );
      await _apiService.actualizarCaracterizacionMaiz(id, cambios);
      if (_fotosCapturadas.isNotEmpty) {
        await _guardarEvidenciasCapturadas(servidorId: id);
      }
      await _repo.quitarPorServidorId(id);
      if (!mounted) return;
      setState(() {
        _edicionServidorId = null;
        _fichaActiva = null;
        _paso = 0;
        _pestana = 1;
        _filtroEtapa = etapa;
        _etapaSeleccionada = null;
      });
      _limpiarCaracteristicas();
      await _cargarLocal();
      await _listar();
      _mensaje('Caracterización actualizada.');
    } catch (e) {
      _mensaje(
        'No se pudo actualizar. Los cambios siguen en el formulario: $e',
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
    if (mounted) await _sincronizar();
  }

  Widget _detalleGrupo(String titulo, Map<String, DatoCaracterizacion> datos) {
    final grupo = titulo.toLowerCase();
    final registrados = datos.entries
        .where((e) => e.value.estado != 'no_registrado')
        .toList();
    if (registrados.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12, top: 6),
          child: Text(
            'CARACTERÍSTICAS DE ${titulo.toUpperCase()}',
            style: GoogleFonts.spaceMono(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: verde,
            ),
          ),
        ),
        for (final entrada in registrados) ...[
          Builder(
            builder: (context) {
              final dato = entrada.value;
              final estado = estados[dato.estado] ?? dato.estado;
              final valor = dato.estado == 'conocido'
                  ? '${dato.valor ?? ''} ${dato.unidad ?? ''}'.trim()
                  : '';
              final etiqueta =
                  campos[grupo]?[entrada.key] ??
                  entrada.key.replaceAll('_', ' ');
              return Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: fondoInput.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            etiqueta,
                            softWrap: true,
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: texto,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(estado, style: detalleEstilo),
                        ],
                      ),
                    ),
                    if (valor.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Flexible(
                        flex: 2,
                        child: Text(
                          valor,
                          softWrap: true,
                          textAlign: TextAlign.end,
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            color: texto,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _etiquetaListado(IconData icono, String textoEtiqueta) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: verdeSuave.withOpacity(0.55),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: borde),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 14, color: verde),
        const SizedBox(width: 4),
        Text(
          textoEtiqueta,
          style: GoogleFonts.spaceMono(fontSize: 9, color: texto),
        ),
      ],
    ),
  );

  Future<void> _vincularFotografiaAntigua(Map<String, dynamic> foto) async {
    if (_registros.isEmpty) {
      _mensaje(
        'Primero actualiza los registros del servidor para vincular la foto.',
      );
      return;
    }
    final idSeleccionado = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Vincular fotografia'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                'Selecciona la caracterizacion correcta. '
                'Esta accion asocia la foto antigua al registro elegido.',
                style: detalleEstilo,
              ),
              const SizedBox(height: 12),
              for (final registro in _registros)
                if (registro.id != null && registro.id!.isNotEmpty)
                  ListTile(
                    title: Text(_nombreParcela(registro.parcelaId)),
                    subtitle: Text(_nombreGermoplasma(registro.germoplasmaId)),
                    onTap: () => Navigator.pop(dialogContext, registro.id),
                  ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
    if (idSeleccionado == null || !mounted) return;
    try {
      await _evidenciasRepo.vincularEvidenciaPorClave(
        usuarioId: _usuarioEvidencias,
        evidenciaClave: foto['clave'].toString(),
        caracterizacionId: idSeleccionado,
      );
      await _cargarLocal();
      if (!mounted) return;
      _mensaje('Fotografia vinculada. Intentando sincronizar...');
      await _sincronizar(manual: true);
    } catch (e) {
      if (mounted) _mensaje('No se pudo vincular la fotografia: $e');
    }
  }

  List<Map<String, dynamic>> get _registrosPendientes => _locales
      .where(
        (fila) =>
            fila['sincronizado'] != 1 && _localTieneEtapa(fila, _filtroEtapa),
      )
      .toList();

  List<Map<String, dynamic>> get _fotografiasPendientes => _evidenciasLocales
      .where(
        (fila) =>
            fila['sincronizado'] != 1 &&
            fila['seccion']?.toString() == _filtroEtapa,
      )
      .toList();

  Widget _apartadoPendientes() {
    final registros = _registrosPendientes;
    final fotografias = _fotografiasPendientes;
    if (registros.isEmpty && fotografias.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 10),
      child: _tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_upload_outlined, color: verde, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Pendientes de sincronización',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 21,
                      color: texto,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              '${registros.length} caracterización(es) y '
              '${fotografias.length} fotografía(s) por enviar. '
              'Puedes reintentar manualmente si falla la sincronización automática.',
              style: detalleEstilo,
            ),
            const SizedBox(height: 12),
            for (final fila in registros) ...[
              Builder(
                builder: (_) {
                  Map<String, dynamic> dato = {};
                  try {
                    final contenido = fila['contenido'];
                    if (contenido is String) {
                      dato = Map<String, dynamic>.from(
                        jsonDecode(contenido) as Map,
                      );
                    } else if (contenido is Map) {
                      dato = Map<String, dynamic>.from(contenido);
                    }
                  } catch (e) {
                    debugPrint('Registro local no legible: $e');
                  }
                  CaracterizacionMaizModel? modelo;
                  try {
                    if (dato.isNotEmpty) {
                      modelo = CaracterizacionMaizModel.fromJson(dato);
                    }
                  } catch (e) {
                    debugPrint('No se pudo reconstruir el registro local: $e');
                  }
                  final fotosDeRegistro = _evidenciasLocales
                      .where(
                        (foto) =>
                            foto['registro_local_clave']?.toString() ==
                                fila['clave']?.toString() &&
                            foto['seccion']?.toString() == _filtroEtapa,
                      )
                      .toList();
                  return ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(bottom: 12),
                    leading: Icon(Icons.description_outlined, color: verde),
                    title: Text(
                      dato['parcela_id'] == null
                          ? 'Caracterizacion local'
                          : _nombreParcela(dato['parcela_id'].toString()),
                      style: GoogleFonts.spaceMono(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: texto,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dato['germoplasma_id'] == null
                              ? 'Pendiente de envio'
                              : '${_nombreGermoplasma(dato['germoplasma_id'].toString())} · Pendiente',
                          style: detalleEstilo,
                        ),
                        Text(
                          '${fotosDeRegistro.length} fotografia(s) vinculadas',
                          style: detalleEstilo,
                        ),
                        if ((fila['ultimo_error'] ?? '').toString().isNotEmpty)
                          Text(
                            'Error: ${fila['ultimo_error']}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.spaceMono(
                              fontSize: 10,
                              color: colores.error,
                            ),
                          ),
                      ],
                    ),
                    children: [
                      if (modelo != null) ...[
                        _detalleGrupo(
                          _nombreEtapa(_filtroEtapa),
                          _datosEtapa(modelo, _filtroEtapa),
                        ),
                        if ((modelo.observacionesGenerales ?? '').isNotEmpty)
                          ListTile(
                            title: const Text('Observaciones generales'),
                            subtitle: Text(
                              modelo.observacionesGenerales!,
                              style: detalleEstilo,
                            ),
                          ),
                      ],
                      if (fotosDeRegistro.isNotEmpty)
                        _galeriaEvidenciasLocales(fotosDeRegistro),
                    ],
                  );
                },
              ),
              Divider(color: borde, height: 12),
            ],
            if (fotografias.isNotEmpty) ...[
              const SizedBox(height: 7),
              Text(
                'FOTOGRAFÍAS PENDIENTES',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: texto,
                ),
              ),
              const SizedBox(height: 9),
              for (final foto in fotografias) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.file(
                        File((foto['ruta_archivo'] ?? '').toString()),
                        width: 76,
                        height: 76,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 76,
                          height: 76,
                          color: fondoInput,
                          child: Icon(
                            Icons.broken_image_outlined,
                            color: secundario,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${foto['seccion'] ?? 'Sin sección'}'
                            '${foto['caracteristica'] == null || foto['caracteristica'].toString().isEmpty ? '' : ' · ${foto['caracteristica']}'}',
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: texto,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            foto['caracterizacion_id'] == null ||
                                    foto['caracterizacion_id']
                                        .toString()
                                        .isEmpty
                                ? 'Sin ID remoto: requiere vincular la caracterización'
                                : 'Lista para reintentar el envío',
                            style: detalleEstilo,
                          ),
                          if ((foto['caracterizacion_id'] ?? '')
                                  .toString()
                                  .isEmpty &&
                              !_locales.any(
                                (r) =>
                                    r['clave']?.toString() ==
                                    foto['registro_local_clave']?.toString(),
                              ))
                            TextButton.icon(
                              onPressed: _sincronizando
                                  ? null
                                  : () => _vincularFotografiaAntigua(foto),
                              icon: const Icon(Icons.link, size: 16),
                              label: const Text('Vincular a registro'),
                            ),
                          if (foto['ultimo_error'] != null &&
                              foto['ultimo_error'].toString().isNotEmpty)
                            Text(
                              'Error: ${foto['ultimo_error']}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.spaceMono(
                                fontSize: 10,
                                color: colores.error,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _sincronizando || _guardando
                    ? null
                    : () => _sincronizar(manual: true),
                icon: _sincronizando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
                label: Text(
                  _sincronizando
                      ? 'Sincronizando...'
                      : 'Sincronizar pendientes',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listado() => RefreshIndicator(
    onRefresh: () async {
      await _cargarOpciones();
      await _cargarLocal();
      await _listar();
    },
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        _cabecera(
          titulo: 'Caracterizaciones registradas',
          descripcion: 'Consulta y seguimiento de las fichas del cultivo',
          etiqueta: 'REGISTROS',
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 950),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _seccionVisual(
                    numero: '01',
                    titulo: 'Filtrar por etapa',
                    descripcion:
                        'Selecciona Planta, Mazorca o Grano para consultar los registros correspondientes.',
                    child: _selectorEtapas(paraRegistro: false),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _cargando
                        ? null
                        : () async {
                            await _cargarOpciones();
                            await _cargarLocal();
                            await _listar();
                          },
                    icon: const Icon(Icons.refresh),
                    label: Text(
                      'Actualizar resultados',
                      style: GoogleFonts.spaceMono(fontSize: 11),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: verde,
                      side: BorderSide(color: borde),
                    ),
                  ),
                  if (_sincronizando)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(
                        'Sincronizando pendientes...',
                        style: detalleEstilo,
                      ),
                    ),
                  _apartadoPendientes(),
                  if (_cargando)
                    Padding(
                      padding: const EdgeInsets.all(28),
                      child: Center(
                        child: CircularProgressIndicator(color: verde),
                      ),
                    ),
                  if (_errorListado != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        'No se pudo consultar el servidor. Tus registros locales siguen disponibles.',
                        style: TextStyle(color: colores.error),
                      ),
                    ),
                  if (!_cargando &&
                      _errorListado == null &&
                      !_registros.any(
                        (r) => _tieneDatosEtapa(r, _filtroEtapa),
                      ) &&
                      _registrosPendientes.isEmpty &&
                      _fotografiasPendientes.isEmpty)
                    _tarjeta(
                      child: Column(
                        children: [
                          Icon(
                            Icons.fact_check_outlined,
                            color: verde,
                            size: 32,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Aún no hay caracterizaciones para mostrar.',
                            style: detalleEstilo,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Icon(Icons.cloud_done_rounded, color: verde, size: 23),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'REGISTROS DEL SERVIDOR',
                          style: GoogleFonts.spaceMono(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: texto,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Caracterizaciones registradas en línea. Esta lista es independiente del almacenamiento local.',
                    style: detalleEstilo,
                  ),
                  Divider(color: borde, height: 22),
                  if (!_cargando &&
                      _errorListado == null &&
                      !_registros.any((r) => _tieneDatosEtapa(r, _filtroEtapa)))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'No hay registros de ${_nombreEtapa(_filtroEtapa)} en el servidor.',
                        style: detalleEstilo,
                      ),
                    ),
                  for (final registro in _registros.where(
                    (r) => _tieneDatosEtapa(r, _filtroEtapa),
                  )) ...[
                    const SizedBox(height: 12),
                    _tarjeta(
                      child: Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          key: ValueKey(
                            'servidor_${_filtroEtapa}_${registro.id}',
                          ),
                          onExpansionChanged: (abierto) {
                            final id = registro.id;
                            if (abierto && id != null && id.isNotEmpty) {
                              setState(() {
                                _futurosEvidenciasServidor[id] = _evidenciasRepo
                                    .listarServidor(caracterizacionId: id);
                              });
                            }
                          },
                          tilePadding: EdgeInsets.zero,
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: verdeSuave,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.grass_outlined, color: verde),
                          ),
                          title: Text(
                            _nombreParcela(registro.parcelaId),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.dmSerifDisplay(
                              fontSize: 20,
                              color: texto,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.spa_outlined,
                                      size: 15,
                                      color: verde,
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        _nombreGermoplasma(
                                          registro.germoplasmaId,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: detalleEstilo,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 5,
                                  children: [
                                    _etiquetaListado(
                                      _iconoEtapa(_filtroEtapa),
                                      _nombreEtapa(_filtroEtapa),
                                    ),
                                    if (registro
                                            .observacionesGenerales
                                            ?.isNotEmpty ==
                                        true)
                                      _etiquetaListado(
                                        Icons.notes_rounded,
                                        'Notas',
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          children: [
                            Divider(color: borde),
                            _detalleGrupo(
                              _nombreEtapa(_filtroEtapa),
                              _datosEtapa(registro, _filtroEtapa),
                            ),
                            if (registro.id != null && registro.id!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _cargarRegistroParaEditar(registro),
                                      icon: const Icon(Icons.edit_outlined),
                                      label: const Text('Editar registro'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _eliminarServidor(registro),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: colores.error,
                                      ),
                                      icon: const Icon(Icons.delete_outline),
                                      label: const Text('Eliminar registro'),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 12),
                            _evidenciasRegistroServidor(registro),
                            if (registro.observacionesGenerales?.isNotEmpty ==
                                true)
                              ListTile(
                                title: Text(
                                  'Observaciones generales',
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: texto,
                                  ),
                                ),
                                subtitle: Text(
                                  registro.observacionesGenerales!,
                                  style: detalleEstilo,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: theme.scaffoldBackgroundColor,
    resizeToAvoidBottomInset: true,
    appBar: AppBar(
      backgroundColor: verde,
      foregroundColor: colores.onPrimary,
      elevation: 0,
      title: Text(
        'AgroMaíz',
        style: GoogleFonts.dmSerifDisplay(
          fontSize: 26,
          color: colores.onPrimary,
        ),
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
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: colores.onPrimaryContainer,
              ),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(child: _pestana == 0 ? _formulario() : _listado()),
    bottomNavigationBar: BarraNavegacionAgromaiz(
      paginaActual: _pestana,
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
        if (_pestana == indice) return;
        FocusScope.of(context).unfocus();
        setState(() => _pestana = indice);
        if (indice == 1) {
          _cargarLocal();
          _listar();
        }
      },
    ),
  );
}
