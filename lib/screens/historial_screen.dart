import 'dart:async';
import 'package:flutter/material.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:Agromaiz/repo/historial_temporal_repo.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/models/parcela_model.dart';
import 'package:Agromaiz/models/historial_temporal_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/widgets/barra_navegacion_widget.dart';
import 'package:Agromaiz/widgets/selector_general_widget.dart';

const _tiposHistorial = <String, String>{
  'SIEMBRA': 'Siembra',
  'FERTILIZACION': 'Fertilización',
  'LLUVIA': 'Lluvia',
  'SEQUIA': 'Sequía',
  'PLAGA': 'Plaga',
  'ENFERMEDAD': 'Enfermedad',
  'VISITA': 'Visita',
  'MONITOREO': 'Monitoreo',
  'VUELO_DRON': 'Vuelo de dron',
  'MUESTREO': 'Muestreo',
  'COSECHA': 'Cosecha',
};
const _modulosHistorial = <String, String>{
  'agronomico': 'Agronómico',
  'ambiental': 'Ambiental',
  'geoespacial': 'Geoespacial',
  'fenotipo': 'Fenotipo',
  'manual': 'Manual',
};

class _HistorialParaCrear extends HistorialTemporalModel {
  const _HistorialParaCrear({
    required super.parcelaId,
    required super.fechaEvento,
    required super.tipoEvento,
    required super.moduloOrigen,
    required super.ubicacion,
    required super.descripcion,
    required super.evidencias,
    required super.datos,
  });

  @override
  Map<String, dynamic> toJson() {
    final json = super.toJson();
    final gps = ubicacion;
    if (gps != null && gps['latitud'] != null && gps['longitud'] != null) {
      json['ubicacion'] = '${gps['latitud']}, ${gps['longitud']}';
    } else {
      json.remove('ubicacion');
    }
    json['descripcion'] = descripcion?.trim() ?? '';
    return json;
  }
}

class _DatoSugerido {
  const _DatoSugerido(this.clave, this.etiqueta, {this.numerico = false});
  final String clave;
  final String etiqueta;
  final bool numerico;
}

const _camposPorEvento = <String, List<_DatoSugerido>>{
  'SIEMBRA': [
    _DatoSugerido('cultivo', 'Cultivo'),
    _DatoSugerido('actividad', 'Actividad'),
    _DatoSugerido('variedad', 'Variedad'),
    _DatoSugerido('superficie', 'Superficie', numerico: true),
    _DatoSugerido('unidad_superficie', 'Unidad de superficie'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'FERTILIZACION': [
    _DatoSugerido('fertilizante', 'Fertilizante'),
    _DatoSugerido('cantidad', 'Cantidad', numerico: true),
    _DatoSugerido('unidad', 'Unidad'),
    _DatoSugerido('metodo_aplicacion', 'Método de aplicación'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'LLUVIA': [
    _DatoSugerido('precipitacion', 'Precipitación', numerico: true),
    _DatoSugerido('unidad', 'Unidad'),
    _DatoSugerido('duracion', 'Duración'),
    _DatoSugerido('intensidad', 'Intensidad'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'SEQUIA': [
    _DatoSugerido('duracion_dias', 'Duración en días', numerico: true),
    _DatoSugerido('nivel_afectacion', 'Nivel de afectación'),
    _DatoSugerido('cultivo', 'Cultivo afectado'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'PLAGA': [
    _DatoSugerido('tipo_plaga', 'Tipo de plaga'),
    _DatoSugerido('cultivo', 'Cultivo afectado'),
    _DatoSugerido('nivel_afectacion', 'Nivel de afectación'),
    _DatoSugerido('tratamiento', 'Tratamiento'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'ENFERMEDAD': [
    _DatoSugerido('enfermedad', 'Enfermedad'),
    _DatoSugerido('cultivo', 'Cultivo afectado'),
    _DatoSugerido('sintomas', 'Síntomas'),
    _DatoSugerido('tratamiento', 'Tratamiento'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'VISITA': [
    _DatoSugerido('motivo', 'Motivo de la visita'),
    _DatoSugerido('responsable', 'Responsable'),
    _DatoSugerido('actividades', 'Actividades realizadas'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'MONITOREO': [
    _DatoSugerido('variable', 'Variable monitoreada'),
    _DatoSugerido('valor', 'Valor'),
    _DatoSugerido('unidad', 'Unidad'),
    _DatoSugerido('metodo', 'Método'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'VUELO_DRON': [
    _DatoSugerido('objetivo', 'Objetivo del vuelo'),
    _DatoSugerido('altura_metros', 'Altura (metros)', numerico: true),
    _DatoSugerido('duracion_minutos', 'Duración (minutos)', numerico: true),
    _DatoSugerido('operador', 'Operador'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'MUESTREO': [
    _DatoSugerido('tipo_muestra', 'Tipo de muestra'),
    _DatoSugerido('cantidad', 'Cantidad', numerico: true),
    _DatoSugerido('unidad', 'Unidad'),
    _DatoSugerido('responsable', 'Responsable'),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
  'COSECHA': [
    _DatoSugerido('cultivo', 'Cultivo'),
    _DatoSugerido('variedad', 'Variedad'),
    _DatoSugerido('cantidad_cosechada', 'Cantidad cosechada', numerico: true),
    _DatoSugerido('unidad', 'Unidad'),
    _DatoSugerido('rendimiento', 'Rendimiento', numerico: true),
    _DatoSugerido('observaciones', 'Observaciones'),
  ],
};

class _CampoExtra {
  final clave = TextEditingController();
  final valor = TextEditingController();
  void dispose() {
    clave.dispose();
    valor.dispose();
  }
}

class HistorialScreen extends StatefulWidget {
  const HistorialScreen({super.key, required this.usuario});
  final Usuario usuario;

  @override
  State<HistorialScreen> createState() => _HistorialScreenState();
}

class _HistorialScreenState extends State<HistorialScreen> {
  final _api = ApiService();
  final _offline = HistorialTemporalOfflineRepo();
  String get _usuarioId => widget.usuario.syncId;
  int _pendientes = 0;
  Set<String> _idsPendientes = <String>{};
  bool _sincronizando = false;
  final _formKey = GlobalKey<FormState>();
  Map<String, dynamic>? _ubicacionActual;
  bool _obteniendoUbicacion = false;
  final _descripcion = TextEditingController();
  final List<_CampoExtra> _datosExtras = [];
  final Map<String, Map<String, TextEditingController>> _camposEvento = {};
  final Map<String, bool> _modoManualCampos = {};
  final _scroll = ScrollController();

  List<ParcelaModel> _parcelas = [];
  List<Map<String, dynamic>> _razasMaiz = [];
  bool _cargandoRazasMaiz = false;
  List<HistorialTemporalModel> _registros = [];
  String? _parcela;
  String? _parcelaFiltro;
  String _tipo = 'SIEMBRA';
  String _modulo = 'manual';
  String? _tipoFiltro;
  String? _moduloFiltro;
  DateTime _fecha = DateTime.now();
  DateTime? _desde;
  DateTime? _hasta;
  int _pagina = 0;
  bool _cargandoParcelas = false;
  bool _consultando = false;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarParcelas();
    unawaited(_cargarRazasMaiz());
    unawaited(_consultar());
    unawaited(_sincronizarPendientes(silencioso: true));
  }

  @override
  void dispose() {
    _descripcion.dispose();
    for (final grupo in _camposEvento.values) {
      for (final controlador in grupo.values) {
        controlador.dispose();
      }
    }
    for (final item in _datosExtras) {
      item.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  String _iso(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  ThemeData get tema => Theme.of(context);
  ColorScheme get colores => tema.colorScheme;
  Color get verde => colores.primary;
  Color get textoPrincipal => colores.onSurface;
  Color get textoSecundario => colores.onSurfaceVariant;
  Color get bordeVisual => tema.dividerColor;
  Color get superficie => colores.surface;

  TextStyle get estiloAyuda =>
      GoogleFonts.spaceMono(fontSize: 10, height: 1.5, color: textoSecundario);

  InputDecoration _decoracion(String titulo, {String? pista}) =>
      InputDecoration(
        labelText: titulo,
        hintText: pista,
        filled: true,
        fillColor: colores.surfaceContainerHighest,
        labelStyle: GoogleFonts.spaceMono(fontSize: 11, color: textoSecundario),
        hintStyle: TextStyle(color: textoSecundario),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: bordeVisual),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: bordeVisual),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: verde, width: 1.5),
        ),
      );

  Widget _cabecera({
    required String titulo,
    required String descripcion,
    required String etiqueta,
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
          const SizedBox(height: 5),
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

  Widget _tarjetaVisual(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: superficie,
      border: Border.all(color: bordeVisual),
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );

  Widget _seccionVisual({
    required String numero,
    required String titulo,
    required String descripcion,
    required Widget child,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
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
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 24,
                color: textoPrincipal,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Text(descripcion, style: estiloAyuda),
      const SizedBox(height: 15),
      _tarjetaVisual(child),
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

  Widget _etiquetaEstado({required bool pendiente}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: pendiente ? colores.tertiaryContainer : colores.primaryContainer,
      borderRadius: BorderRadius.circular(7),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          pendiente ? Icons.cloud_upload_outlined : Icons.check_circle_outline,
          size: 14,
          color: pendiente
              ? colores.onTertiaryContainer
              : colores.onPrimaryContainer,
        ),
        const SizedBox(width: 6),
        Text(
          pendiente ? 'Pendiente de sincronizar' : 'Registro disponible',
          style: GoogleFonts.spaceMono(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: pendiente
                ? colores.onTertiaryContainer
                : colores.onPrimaryContainer,
          ),
        ),
      ],
    ),
  );

  Widget _fechaVisual({
    required String titulo,
    required DateTime? fecha,
    required VoidCallback onPressed,
  }) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: const Icon(Icons.calendar_today_outlined, size: 18),
    label: Text(
      fecha == null ? titulo : '$titulo: ${_iso(fecha)}',
      style: GoogleFonts.spaceMono(fontSize: 10),
    ),
    style: OutlinedButton.styleFrom(
      foregroundColor: textoPrincipal,
      side: BorderSide(color: bordeVisual),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  void _aviso(String texto, {bool error = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: superficie,
        elevation: 8,
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: error ? colores.error : bordeVisual),
        ),
        content: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: error
                    ? colores.errorContainer
                    : colores.primaryContainer,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                error
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                color: error ? colores.onErrorContainer : verde,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                texto,
                style: TextStyle(
                  color: textoPrincipal,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const Map<String, List<String>> _opcionesCampos = {
    'cultivo': ['Maíz'],
    'actividad': [
      'Preparación del terreno',
      'Siembra',
      'Resiembra',
      'Deshierbe',
      'Otro',
    ],
    'variedad': [
      'Maíz nativo',
      'Maíz mejorado o híbrido',
      'Material criollo',
      'Otro',
    ],
    'unidad_superficie': ['hectáreas', 'm²', 'parcelas'],
    'unidad': [
      'kg',
      'g',
      'L',
      'mL',
      'mm',
      'cm',
      'm',
      'días',
      'horas',
      'minutos',
      'ha',
    ],
    'metodo_aplicacion': [
      'Al suelo',
      'Foliar',
      'En banda',
      'Al voleo',
      'Por riego',
      'Otro',
    ],
    'intensidad': ['Baja', 'Moderada', 'Alta', 'Muy alta'],
    'nivel_afectacion': ['Leve', 'Moderado', 'Severo', 'Muy severo'],
    'tipo_plaga': [
      'Gusano cogollero',
      'Chapulín',
      'Gallina ciega',
      'Araña roja',
      'Otra',
    ],
    'tratamiento': [
      'Ninguno',
      'Control biológico',
      'Control químico',
      'Control cultural',
      'Otro',
    ],
    'motivo': [
      'Seguimiento',
      'Asesoría técnica',
      'Inspección',
      'Muestreo',
      'Otro',
    ],
    'variable': [
      'Altura de planta',
      'Número de hojas',
      'Diámetro de tallo',
      'Humedad del suelo',
      'Otra',
    ],
    'metodo': [
      'Observación directa',
      'Medición manual',
      'Equipo especializado',
      'Otro',
    ],
    'objetivo': [
      'Monitoreo del cultivo',
      'Levantamiento topográfico',
      'Evaluación de parcela',
      'Otro',
    ],
    'tipo_muestra': ['Suelo', 'Agua', 'Hoja', 'Grano', 'Mazorca', 'Otro'],
  };

  Widget _campoSugerido({
    required _DatoSugerido campo,
    required TextEditingController controller,
    required String keyCampo,
  }) {
    final opciones = campo.clave == 'cultivo'
        ? _razasMaiz
              .map((raza) => raza['nombre']?.toString().trim() ?? '')
              .where((nombre) => nombre.isNotEmpty)
              .toList()
        : _opcionesCampos[campo.clave];
    if (opciones == null) {
      return TextFormField(
        key: ValueKey(keyCampo),
        controller: controller,
        keyboardType: campo.numerico
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: _decoracion(campo.etiqueta),
        validator: campo.numerico
            ? (v) {
                final texto = v?.trim() ?? '';
                if (texto.isEmpty) return null;
                return num.tryParse(texto.replaceAll(',', '.')) == null
                    ? 'Ingresa un número válido'
                    : null;
              }
            : null,
      );
    }

    return StatefulBuilder(
      key: ValueKey('modo-$keyCampo'),
      builder: (context, actualizarCampo) {
        final modoManual = _modoManualCampos[keyCampo] ?? false;
        final actual = controller.text.trim();
        final items = <String>{
          ...opciones,
          if (actual.isNotEmpty) actual,
        }.toList();

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: modoManual
                  ? TextFormField(
                      key: ValueKey('$keyCampo-manual'),
                      controller: controller,
                      textCapitalization: TextCapitalization.sentences,
                      keyboardType: campo.numerico
                          ? const TextInputType.numberWithOptions(decimal: true)
                          : TextInputType.text,
                      decoration: _decoracion(
                        campo.etiqueta,
                        pista: 'Escribe ${campo.etiqueta.toLowerCase()}',
                      ),
                      validator: campo.numerico
                          ? (v) {
                              final texto = v?.trim() ?? '';
                              if (texto.isEmpty) return null;
                              return num.tryParse(texto.replaceAll(',', '.')) ==
                                      null
                                  ? 'Ingresa un número válido'
                                  : null;
                            }
                          : null,
                    )
                  : SelectorGeneral(
                      key: ValueKey('$keyCampo-lista'),
                      titulo: campo.etiqueta,
                      valor: items.contains(actual) ? actual : null,
                      icono: campo.clave == 'cultivo'
                          ? Icons.grass_rounded
                          : Icons.list_alt_rounded,
                      opciones: items
                          .map((valor) => OpcionSelector(valor, valor))
                          .toList(),
                      onChanged: (valor) {
                        controller.text = valor ?? '';
                        actualizarCampo(() {});
                      },
                    ),
            ),
            const SizedBox(width: 5),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: PopupMenuButton<String>(
                tooltip: 'Cambiar tipo de captura',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 145),
                icon: Icon(
                  modoManual ? Icons.keyboard_outlined : Icons.list_alt_rounded,
                  size: 21,
                  color: Theme.of(context).colorScheme.primary,
                ),
                onSelected: (valor) {
                  actualizarCampo(() {
                    _modoManualCampos[keyCampo] = valor == 'manual';
                  });
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'lista',
                    child: Row(
                      children: [
                        Icon(
                          Icons.list_alt_rounded,
                          size: 18,
                          color: modoManual
                              ? null
                              : Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 9),
                        const Text('Elegir de lista'),
                        if (!modoManual) ...[
                          const Spacer(),
                          const Icon(Icons.check_rounded, size: 17),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'manual',
                    child: Row(
                      children: [
                        Icon(
                          Icons.keyboard_outlined,
                          size: 18,
                          color: modoManual
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                        const SizedBox(width: 9),
                        const Text('Escribir manual'),
                        if (modoManual) ...[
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
      },
    );
  }

  Future<void> _cargarRazasMaiz() async {
    if (_cargandoRazasMaiz) return;
    if (mounted) setState(() => _cargandoRazasMaiz = true);
    try {
      final db = await AgroDatabase.instance.database;
      final tablas = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='catalogos_raza_maiz'",
      );
      if (tablas.isNotEmpty) {
        final filas = await db.query(
          'catalogos_raza_maiz',
          columns: ['id', 'nombre'],
          orderBy: 'nombre COLLATE NOCASE ASC',
        );
        final locales = filas
            .map((fila) => Map<String, dynamic>.from(fila))
            .where(
              (fila) => (fila['nombre']?.toString().trim() ?? '').isNotEmpty,
            )
            .toList();
        if (mounted && locales.isNotEmpty) {
          setState(() => _razasMaiz = locales);
        }
      }
    } catch (e) {
      debugPrint('No se pudo leer catalogos_raza_maiz: $e');
    }

    try {
      final remotas = await _api.obtenerRazasMaiz();
      final lista = remotas
          .map<Map<String, dynamic>>(
            (raza) => {'id': raza.id, 'nombre': raza.nombre},
          )
          .where((raza) => (raza['nombre']?.toString().trim() ?? '').isNotEmpty)
          .toList();
      if (mounted && lista.isNotEmpty) {
        setState(() => _razasMaiz = lista);
      }
    } catch (e) {
      debugPrint('Razas de maíz: se conserva el catálogo local ($e)');
    } finally {
      if (mounted) setState(() => _cargandoRazasMaiz = false);
    }
  }

  Future<void> _cargarParcelas() async {
    if (_cargandoParcelas) return;
    setState(() => _cargandoParcelas = true);
    try {
      final db = await AgroDatabase.instance.database;
      final tablas = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='parcelas_offline'",
      );
      if (tablas.isNotEmpty) {
        final filas = await db.query('parcelas_offline');
        final locales = <ParcelaModel>[];
        for (final fila in filas) {
          try {
            locales.add(ParcelaModel.fromJson(Map<String, dynamic>.from(fila)));
          } catch (e) {
            debugPrint('Parcela local inválida: $e');
          }
        }
        if (mounted && locales.isNotEmpty) {
          setState(() {
            _parcelas = locales.where((p) => p.id != null).toList();
            _parcela ??= _parcelas.isEmpty
                ? null
                : _parcelas.first.id.toString();
          });
        }
      }
    } catch (e) {
      debugPrint('Error leyendo parcelas offline: $e');
    }
    try {
      final lista = await _api.obtenerParcelas();
      if (!mounted) return;
      setState(() {
        _parcelas = lista.where((p) => p.id != null).toList();
        if (!_parcelas.any((p) => p.id.toString() == _parcela)) {
          _parcela = _parcelas.isEmpty ? null : _parcelas.first.id.toString();
        }
      });
    } catch (e) {
      debugPrint('Parcelas remotas no disponibles: $e');
      if (_parcelas.isEmpty)
        _aviso('Sin parcelas almacenadas en el dispositivo.', error: true);
    } finally {
      if (mounted) setState(() => _cargandoParcelas = false);
    }
    await _consultar();
  }

  Future<void> _sincronizarPendientes({bool silencioso = false}) async {
    if (_sincronizando || !mounted) return;
    setState(() => _sincronizando = true);
    try {
      await _offline.sincronizar(_usuarioId, _api);
      final restantes = await _offline.pendientes(_usuarioId);
      if (!mounted) return;
      setState(() => _pendientes = restantes);
      await _consultar();
      if (!silencioso)
        _aviso(
          restantes == 0
              ? 'Historial sincronizado.'
              : 'Quedan $restantes operaciones pendientes.',
          error: restantes != 0,
        );
    } catch (e) {
      debugPrint('Sincronización de historial: $e');
      final restantes = await _offline.pendientes(_usuarioId);
      if (mounted) {
        setState(() => _pendientes = restantes);
        if (!silencioso || !e.toString().contains('SocketException')) {
          _aviso('No se pudo sincronizar: $e', error: true);
        }
      }
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

  String _nombreParcela(String id) {
    for (final p in _parcelas) {
      if (p.id?.toString() == id) return p.nombre ?? id;
    }
    return id;
  }

  Future<DateTime?> _seleccionarFecha(DateTime inicial) => showDatePicker(
    context: context,
    initialDate: inicial,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

  Future<void> _guardar() async {
    if (_guardando || !_formKey.currentState!.validate()) return;
    if (_descripcion.text.trim().isEmpty) {
      _aviso('Escribe una descripción del evento.', error: true);
      return;
    }
    if (_parcela == null) {
      _aviso('Selecciona una parcela.', error: true);
      return;
    }
    final datos = <String, dynamic>{};
    final sugeridos = _camposEvento[_tipo] ?? {};
    for (final campo in _camposPorEvento[_tipo] ?? const <_DatoSugerido>[]) {
      final valor = sugeridos[campo.clave]?.text.trim() ?? '';
      if (valor.isEmpty) continue;
      if (campo.numerico) {
        final numero = num.tryParse(valor.replaceAll(',', '.'));
        if (numero == null) {
          _aviso(
            'Ingresa un número válido para ${campo.etiqueta}.',
            error: true,
          );
          return;
        }
        datos[campo.clave] = numero;
      } else {
        datos[campo.clave] = valor;
      }
    }
    for (final item in _datosExtras) {
      final clave = item.clave.text.trim();
      final valor = item.valor.text.trim();
      if (clave.isEmpty && valor.isEmpty) continue;
      if (clave.isEmpty || valor.isEmpty) {
        _aviso(
          'Completa el nombre y valor de cada dato adicional.',
          error: true,
        );
        return;
      }
      if (datos.containsKey(clave)) {
        _aviso('El dato "$clave" está repetido.', error: true);
        return;
      }
      final numero = num.tryParse(valor);
      datos[clave] = numero ?? valor;
    }
    const evidencias = <Map<String, dynamic>>[];
    setState(() => _guardando = true);
    try {
      final evento = _HistorialParaCrear(
        parcelaId: _parcela!,
        fechaEvento: _iso(_fecha),
        tipoEvento: _tipo,
        moduloOrigen: _modulo,
        ubicacion: _ubicacionActual,
        descripcion: _descripcion.text.trim(),
        evidencias: evidencias,
        datos: datos,
      );
      await _offline.crear(_usuarioId, evento);
      if (!mounted) return;
      _descripcion.clear();
      for (final grupo in _camposEvento.values) {
        for (final controlador in grupo.values) {
          controlador.clear();
        }
      }
      final datosAnteriores = List<_CampoExtra>.from(_datosExtras);
      _datosExtras.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final item in datosAnteriores) {
          item.dispose();
        }
      });
      setState(() {
        _fecha = DateTime.now();
        _parcelaFiltro = null;
        _tipoFiltro = null;
        _moduloFiltro = null;
        _desde = null;
        _hasta = null;
        _pagina = 1;
      });
      _aviso('Evento guardado en el dispositivo. Pendiente de sincronización.');
      await _consultar();
      unawaited(_sincronizarPendientes(silencioso: true));
    } catch (e) {
      _aviso('No se pudo registrar el evento: $e', error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _consultar() async {
    if (_consultando || !mounted) return;
    setState(() {
      _consultando = true;
      _error = null;
    });
    try {
      Future<void> mostrarLocales() async {
        final lista = await _offline.listar(
          _usuarioId,
          parcelaId: _parcelaFiltro,
          fechaDesde: _desde == null ? null : _iso(_desde!),
          fechaHasta: _hasta == null ? null : _iso(_hasta!),
          tipoEvento: _tipoFiltro,
          moduloOrigen: _moduloFiltro,
        );
        if (mounted) setState(() => _registros = lista);
      }

      await mostrarLocales();
      final ids = _parcelas.map((p) => p.id.toString()).toSet().toList();
      for (final id in ids) {
        try {
          final remotos = await _api.obtenerHistorialTemporal(parcelaId: id);
          await _offline.actualizarCache(_usuarioId, remotos, parcelaId: id);
        } catch (e) {
          debugPrint('Historial sin conexión para $id: $e');
        }
      }
      await mostrarLocales();
      final n = await _offline.pendientes(_usuarioId);
      final idsPendientes = await _offline.idsPendientes(_usuarioId);
      if (mounted)
        setState(() {
          _pendientes = n;
          _idsPendientes = idsPendientes;
        });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  Future<void> _capturarUbicacion() async {
    if (_obteniendoUbicacion) return;
    setState(() => _obteniendoUbicacion = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Activa la ubicación del teléfono.');
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        throw StateError('No se concedió permiso para acceder a la ubicación.');
      }
      final posicion = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(
        () => _ubicacionActual = {
          'latitud': posicion.latitude,
          'longitud': posicion.longitude,
        },
      );
    } catch (e) {
      _aviso('No se pudo obtener la ubicación: $e', error: true);
    } finally {
      if (mounted) setState(() => _obteniendoUbicacion = false);
    }
  }

  Widget _selectorParcela(
    String? valor,
    ValueChanged<String?> onChanged, {
    bool obligatorio = false,
  }) => SelectorGeneral(
    titulo: 'Parcela',
    valor: valor,
    icono: Icons.landscape_outlined,
    obligatorio: obligatorio,
    permitirLimpiar: !obligatorio,
    opciones: _parcelas
        .map(
          (p) => OpcionSelector(p.id.toString(), p.nombre ?? p.id.toString()),
        )
        .toList(),
    onChanged: onChanged,
  );

  Widget _selectorOpciones({
    required String titulo,
    required String? valor,
    required Map<String, String> opciones,
    required ValueChanged<String?> onChanged,
    required IconData icono,
    bool permitirTodos = false,
  }) => SelectorGeneral(
    titulo: titulo,
    valor: valor,
    icono: icono,
    obligatorio: !permitirTodos,
    permitirLimpiar: permitirTodos,
    opciones: opciones.entries
        .map((e) => OpcionSelector(e.key, e.value))
        .toList(),
    onChanged: onChanged,
  );

  void _quitarDato(_CampoExtra item) {
    setState(() => _datosExtras.remove(item));
    WidgetsBinding.instance.addPostFrameCallback((_) => item.dispose());
  }

  Map<String, TextEditingController> _controladoresPara(String tipo) {
    return _camposEvento.putIfAbsent(
      tipo,
      () => {
        for (final campo in _camposPorEvento[tipo] ?? const <_DatoSugerido>[])
          campo.clave: TextEditingController(),
      },
    );
  }

  Widget _formularioEvento() {
    final campos = _camposPorEvento[_tipo] ?? const <_DatoSugerido>[];
    final controladores = _controladoresPara(_tipo);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Información de ${_tiposHistorial[_tipo] ?? _tipo}',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 19,
            color: textoPrincipal,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          'Completa los datos correspondientes. Todos son opcionales.',
          style: estiloAyuda,
        ),
        const SizedBox(height: 16),
        for (final campo in campos) ...[
          _campoSugerido(
            campo: campo,
            controller: controladores[campo.clave]!,
            keyCampo: '$_tipo-${campo.clave}',
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _datosAdicionales() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Datos adicionales',
        style: GoogleFonts.dmSerifDisplay(fontSize: 19, color: textoPrincipal),
      ),
      const SizedBox(height: 7),
      Text(
        'Agrega información que no aparezca en los campos anteriores. No repitas los nombres.',
        style: estiloAyuda,
      ),
      const SizedBox(height: 14),
      for (final item in _datosExtras) ...[
        Container(
          key: ObjectKey(item),
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: colores.surfaceContainerHighest.withValues(alpha: .45),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: bordeVisual),
          ),
          child: Column(
            children: [
              TextFormField(
                controller: item.clave,
                decoration: _decoracion(
                  'Nombre del dato',
                  pista: 'Ej. superficie_sembrada',
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: item.valor,
                decoration: _decoracion('Valor', pista: 'Ej. 2 hectáreas'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => _quitarDato(item),
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Quitar dato'),
                  style: TextButton.styleFrom(foregroundColor: colores.error),
                ),
              ),
            ],
          ),
        ),
      ],
      OutlinedButton.icon(
        onPressed: () => setState(() => _datosExtras.add(_CampoExtra())),
        icon: const Icon(Icons.add),
        label: Text('Agregar dato', style: GoogleFonts.spaceMono(fontSize: 11)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: bordeVisual),
          foregroundColor: verde,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
      const SizedBox(height: 22),
      Text(
        'Evidencias',
        style: GoogleFonts.dmSerifDisplay(fontSize: 19, color: textoPrincipal),
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colores.tertiaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colores.tertiary.withValues(alpha: .35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.construction_outlined,
              color: colores.onTertiaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pendiente de implementar: la carga de fotografías y documentos estará disponible en una próxima actualización. Por ahora puedes registrar el evento sin adjuntar archivos.',
                style: TextStyle(
                  color: colores.onTertiaryContainer,
                  height: 1.4,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _registrar() => Form(
    key: _formKey,
    child: ListView(
      key: const PageStorageKey<String>('historial_registrar'),
      padding: EdgeInsets.zero,
      children: [
        _cabecera(
          titulo: 'Nuevo evento de parcela',
          descripcion:
              'Registra siembras, lluvias, visitas, monitoreos y actividades de campo',
          etiqueta: 'NUEVO',
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _seccionVisual(
                    numero: '01',
                    titulo: 'Identificación del evento',
                    descripcion:
                        'Selecciona la parcela, fecha y clasificación del evento.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_cargandoParcelas) ...[
                          const LinearProgressIndicator(),
                          const SizedBox(height: 12),
                        ],
                        _selectorParcela(
                          _parcela,
                          (v) => setState(() => _parcela = v),
                          obligatorio: true,
                        ),
                        const SizedBox(height: 14),
                        _fechaVisual(
                          titulo: 'Fecha del evento',
                          fecha: _fecha,
                          onPressed: () async {
                            final fecha = await _seleccionarFecha(_fecha);
                            if (fecha != null && mounted)
                              setState(() => _fecha = fecha);
                          },
                        ),
                        const SizedBox(height: 14),
                        _selectorOpciones(
                          titulo: 'Tipo de evento *',
                          valor: _tipo,
                          opciones: _tiposHistorial,
                          icono: Icons.event_note_outlined,
                          onChanged: (v) =>
                              setState(() => _tipo = v ?? 'SIEMBRA'),
                        ),
                        const SizedBox(height: 14),
                        _selectorOpciones(
                          titulo: 'Módulo de origen *',
                          valor: _modulo,
                          opciones: _modulosHistorial,
                          icono: Icons.layers_outlined,
                          onChanged: (v) =>
                              setState(() => _modulo = v ?? 'manual'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _seccionVisual(
                    numero: '02',
                    titulo: 'Ubicación y descripción',
                    descripcion:
                        'Añade coordenadas GPS y describe lo que ocurrió en la parcela.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _obteniendoUbicacion
                              ? null
                              : _capturarUbicacion,
                          icon: _obteniendoUbicacion
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.my_location_outlined),
                          label: Text(
                            _ubicacionActual == null
                                ? 'Obtener mi ubicación'
                                : 'Ubicación: ${_ubicacionActual!['latitud']}, ${_ubicacionActual!['longitud']}',
                            style: GoogleFonts.spaceMono(fontSize: 10),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: verde,
                            side: BorderSide(color: bordeVisual),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                              horizontal: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descripcion,
                          minLines: 2,
                          maxLines: 4,
                          decoration: _decoracion(
                            'Descripción *',
                            pista: 'Describe el evento registrado',
                          ),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Describe el evento'
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _seccionVisual(
                    numero: '03',
                    titulo: 'Datos del evento',
                    descripcion:
                        'Los campos se adaptan al tipo de evento seleccionado.',
                    child: _formularioEvento(),
                  ),
                  const SizedBox(height: 25),
                  _seccionVisual(
                    numero: '04',
                    titulo: 'Información complementaria',
                    descripcion:
                        'Registra otros datos y consulta el estado de las evidencias.',
                    child: _datosAdicionales(),
                  ),
                  const SizedBox(height: 25),
                  _botonPrincipal(
                    titulo: _guardando ? 'Guardando...' : 'Registrar evento',
                    icono: Icons.save_outlined,
                    cargando: _guardando,
                    onPressed: _guardando ? null : _guardar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _eliminarEvento(HistorialTemporalModel evento) async {
    final id = evento.id?.trim();
    if (id == null || id.isEmpty) {
      _aviso('El evento no tiene ID para eliminarlo.', error: true);
      return;
    }
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: superficie,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        title: Text(
          'Eliminar evento',
          style: GoogleFonts.dmSerifDisplay(fontSize: 24),
        ),
        content: Text(
          '¿Eliminar definitivamente el evento ${_tiposHistorial[evento.tipoEvento] ?? evento.tipoEvento} del ${evento.fechaEvento}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    try {
      await _offline.eliminar(_usuarioId, id);
      if (!mounted) return;
      setState(() => _registros.removeWhere((r) => r.id == id));
      _aviso('Eliminacion guardada localmente. Pendiente de sincronizacion.');
      await _consultar();
      unawaited(_sincronizarPendientes(silencioso: true));
    } catch (e) {
      _aviso('No se pudo eliminar el evento: $e', error: true);
    }
  }

  Future<void> _editarEvento(HistorialTemporalModel evento) async {
    final id = evento.id?.trim();
    if (id == null || id.isEmpty) {
      _aviso('El evento no tiene ID para actualizarlo.', error: true);
      return;
    }
    final formulario = GlobalKey<FormState>();
    var fecha = DateTime.tryParse(evento.fechaEvento) ?? DateTime.now();
    var tipo = evento.tipoEvento;
    var modulo = evento.moduloOrigen;
    final descripcion = TextEditingController(text: evento.descripcion ?? '');
    final ubicacion = TextEditingController(
      text: evento.ubicacion == null
          ? ''
          : (evento.ubicacion!['latitud'] != null &&
                    evento.ubicacion!['longitud'] != null
                ? '${evento.ubicacion!['latitud']}, ${evento.ubicacion!['longitud']}'
                : ''),
    );
    final datos = <String, TextEditingController>{
      for (final e in evento.datos.entries)
        e.key: TextEditingController(text: e.value.toString()),
    };
    bool guardando = false;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (ctx, actualizar) {
            final sugeridos = _camposPorEvento[tipo] ?? const <_DatoSugerido>[];
            for (final campo in sugeridos) {
              datos.putIfAbsent(campo.clave, () => TextEditingController());
            }
            final clavesSugeridas = sugeridos.map((e) => e.clave).toSet();
            return AlertDialog(
              backgroundColor: superficie,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(17),
              ),
              title: Text(
                'Editar evento',
                style: GoogleFonts.dmSerifDisplay(fontSize: 24),
              ),
              content: SizedBox(
                width: 540,
                child: Form(
                  key: formulario,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Parcela: ${_nombreParcela(evento.parcelaId)}'),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: guardando
                              ? null
                              : () async {
                                  final nueva = await showDatePicker(
                                    context: ctx,
                                    initialDate: fecha,
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                  );
                                  if (nueva != null && ctx.mounted)
                                    actualizar(() => fecha = nueva);
                                },
                          icon: const Icon(Icons.event),
                          label: Text('Fecha: ${_iso(fecha)}'),
                        ),
                        const SizedBox(height: 12),
                        SelectorGeneral(
                          titulo: 'Tipo de evento',
                          valor: _tiposHistorial.containsKey(tipo)
                              ? tipo
                              : null,
                          icono: Icons.event_note_rounded,
                          opciones: _tiposHistorial.entries
                              .map((e) => OpcionSelector(e.key, e.value))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) actualizar(() => tipo = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        SelectorGeneral(
                          titulo: 'Módulo de origen',
                          valor: _modulosHistorial.containsKey(modulo)
                              ? modulo
                              : null,
                          icono: Icons.widgets_outlined,
                          opciones: _modulosHistorial.entries
                              .map((e) => OpcionSelector(e.key, e.value))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) actualizar(() => modulo = v);
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: descripcion,
                          maxLines: 3,
                          decoration: _decoracion('Descripción *'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Describe el evento'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: ubicacion,
                          decoration: _decoracion(
                            'Ubicación (texto, opcional)',
                            pista: '21.986, -99.015',
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Datos de ${_tiposHistorial[tipo] ?? tipo}',
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        for (final campo in sugeridos) ...[
                          _campoSugerido(
                            campo: campo,
                            controller: datos[campo.clave]!,
                            keyCampo: 'editar-$tipo-${campo.clave}',
                          ),
                          const SizedBox(height: 10),
                        ],
                        if (datos.keys.any(
                          (k) => !clavesSugeridas.contains(k),
                        )) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Otros datos existentes',
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          for (final clave in datos.keys.where(
                            (k) => !clavesSugeridas.contains(k),
                          )) ...[
                            TextFormField(
                              controller: datos[clave],
                              decoration: _decoracion(clave),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colores.tertiaryContainer,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: colores.tertiary.withValues(alpha: .35),
                            ),
                          ),
                          child: Text(
                            'Carga de fotografías y documentos: pendiente de implementar. Las evidencias existentes se conservarán sin cambios.',
                            style: TextStyle(
                              color: colores.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: guardando ? null : () => Navigator.pop(ctx),
                  child: const Text('Cancelar'),
                ),
                FilledButton.icon(
                  onPressed: guardando
                      ? null
                      : () async {
                          if (formulario.currentState?.validate() != true)
                            return;
                          final nuevosDatos = <String, dynamic>{};
                          for (final e in datos.entries) {
                            final valor = e.value.text.trim();
                            if (valor.isEmpty) continue;
                            final numerico =
                                (_camposPorEvento[tipo] ??
                                        const <_DatoSugerido>[])
                                    .any((c) => c.clave == e.key && c.numerico);
                            nuevosDatos[e.key] = numerico
                                ? num.parse(valor.replaceAll(',', '.'))
                                : (num.tryParse(valor) ?? valor);
                          }
                          final gps = ubicacion.text.trim();
                          Map<String, dynamic>? gpsMapa;
                          if (gps.isNotEmpty) {
                            final partes = gps.split(',');
                            if (partes.length == 2 &&
                                double.tryParse(partes[0].trim()) != null &&
                                double.tryParse(partes[1].trim()) != null) {
                              gpsMapa = {
                                'latitud': double.parse(partes[0].trim()),
                                'longitud': double.parse(partes[1].trim()),
                              };
                            } else {
                              _aviso(
                                'La ubicación debe tener el formato latitud, longitud.',
                                error: true,
                              );
                              return;
                            }
                          }
                          actualizar(() => guardando = true);
                          try {
                            final cambios = _HistorialParaCrear(
                              parcelaId: evento.parcelaId,
                              fechaEvento: _iso(fecha),
                              tipoEvento: tipo,
                              moduloOrigen: modulo,
                              ubicacion: gpsMapa,
                              descripcion: descripcion.text.trim(),
                              evidencias: evento.evidencias,
                              datos: nuevosDatos,
                            );
                            await _offline.actualizar(_usuarioId, id, cambios);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            _aviso(
                              'Cambios guardados localmente. Pendientes de sincronización.',
                            );
                            await _consultar();
                            unawaited(_sincronizarPendientes(silencioso: true));
                          } catch (e) {
                            _aviso('No se pudo actualizar: $e', error: true);
                            if (ctx.mounted)
                              actualizar(() => guardando = false);
                          }
                        },
                  icon: const Icon(Icons.save_outlined),
                  label: Text(guardando ? 'Guardando...' : 'Guardar cambios'),
                ),
              ],
            );
          },
        ),
      );
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      descripcion.dispose();
      ubicacion.dispose();
      for (final c in datos.values) {
        c.dispose();
      }
    }
  }

  Widget _registro(HistorialTemporalModel evento) {
    final pendiente =
        evento.id != null &&
        (_idsPendientes.contains(evento.id) || evento.id!.startsWith('local_'));
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bordeVisual),
      ),
      child: Theme(
        data: tema.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey<String>(
            evento.id ??
                '${evento.parcelaId}_${evento.tipoEvento}_${evento.fechaEvento}',
          ),
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: pendiente
                  ? colores.tertiaryContainer
                  : colores.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              pendiente ? Icons.cloud_upload_outlined : Icons.history_rounded,
              color: pendiente
                  ? colores.onTertiaryContainer
                  : colores.onPrimaryContainer,
            ),
          ),
          title: Text(
            _tiposHistorial[evento.tipoEvento] ?? evento.tipoEvento,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 19,
              color: textoPrincipal,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${evento.fechaEvento} · ${_modulosHistorial[evento.moduloOrigen] ?? evento.moduloOrigen}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceMono(
                    fontSize: 9,
                    color: textoSecundario,
                  ),
                ),
                const SizedBox(height: 7),
                _etiquetaEstado(pendiente: pendiente),
              ],
            ),
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 14),
            Text(
              'Información del evento',
              style: GoogleFonts.spaceMono(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: verde,
              ),
            ),
            const SizedBox(height: 12),
            _detalle('Parcela', _nombreParcela(evento.parcelaId)),
            if (evento.ubicacion != null && evento.ubicacion!.isNotEmpty)
              _detalle('Ubicación', evento.ubicacion.toString()),
            if (evento.descripcion?.isNotEmpty == true)
              _detalle('Descripción', evento.descripcion!),
            if (evento.id?.isNotEmpty == true) _detalle('ID', evento.id!),
            if (evento.datos.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Datos del evento',
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: verde,
                ),
              ),
              const SizedBox(height: 10),
              for (final entry in evento.datos.entries)
                _detalle(
                  entry.key.replaceAll('_', ' '),
                  entry.value.toString(),
                ),
            ],
            if (evento.evidencias.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Evidencias (${evento.evidencias.length})',
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: verde,
                ),
              ),
              const SizedBox(height: 10),
              for (final evidencia in evento.evidencias)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      evidencia.entries
                          .map((e) => '${e.key}: ${e.value}')
                          .join(' · '),
                      style: GoogleFonts.spaceMono(
                        fontSize: 9,
                        color: textoSecundario,
                      ),
                    ),
                  ),
                ),
            ],
            if (evento.id?.trim().isNotEmpty == true) ...[
              const Divider(height: 24),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 5,
                children: [
                  TextButton.icon(
                    onPressed: () => _editarEvento(evento),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: () => _eliminarEvento(evento),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Eliminar'),
                    style: TextButton.styleFrom(foregroundColor: colores.error),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detalle(String titulo, String valor) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            titulo,
            style: GoogleFonts.spaceMono(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: textoSecundario,
            ),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          flex: 3,
          child: Text(
            valor.isEmpty ? 'Sin registrar' : valor,
            textAlign: TextAlign.right,
            style: GoogleFonts.spaceMono(fontSize: 9, color: textoPrincipal),
          ),
        ),
      ],
    ),
  );

  Widget _listado() => RefreshIndicator(
    onRefresh: _consultar,
    child: ListView(
      key: const PageStorageKey<String>('historial_registros'),
      controller: _scroll,
      padding: EdgeInsets.zero,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        _cabecera(
          titulo: 'Historial temporal',
          descripcion:
              'Consulta, edita y sincroniza los eventos registrados por parcela',
          etiqueta: 'REGISTROS',
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 950),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _seccionVisual(
                    numero: '01',
                    titulo: 'Consulta de eventos',
                    descripcion:
                        'Filtra los registros por parcela, tipo, módulo o periodo.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _sincronizando
                              ? null
                              : () => _sincronizarPendientes(),
                          icon: _sincronizando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.sync),
                          label: Text(
                            'Sincronizar pendientes ($_pendientes)',
                            style: GoogleFonts.spaceMono(fontSize: 10),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: verde,
                            side: BorderSide(color: bordeVisual),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _selectorParcela(_parcelaFiltro, (v) {
                          setState(() {
                            _parcelaFiltro = v;
                            _registros = [];
                          });
                        }),
                        const SizedBox(height: 14),
                        _selectorOpciones(
                          titulo: 'Tipo de evento',
                          valor: _tipoFiltro,
                          opciones: _tiposHistorial,
                          icono: Icons.event_note_outlined,
                          permitirTodos: true,
                          onChanged: (v) => setState(() => _tipoFiltro = v),
                        ),
                        const SizedBox(height: 14),
                        _selectorOpciones(
                          titulo: 'Módulo de origen',
                          valor: _moduloFiltro,
                          opciones: _modulosHistorial,
                          icono: Icons.layers_outlined,
                          permitirTodos: true,
                          onChanged: (v) => setState(() => _moduloFiltro = v),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: [
                            _fechaVisual(
                              titulo: 'Desde',
                              fecha: _desde,
                              onPressed: () async {
                                final fecha = await _seleccionarFecha(
                                  _desde ?? DateTime.now(),
                                );
                                if (fecha != null && mounted)
                                  setState(() => _desde = fecha);
                              },
                            ),
                            _fechaVisual(
                              titulo: 'Hasta',
                              fecha: _hasta,
                              onPressed: () async {
                                final fecha = await _seleccionarFecha(
                                  _hasta ?? DateTime.now(),
                                );
                                if (fecha != null && mounted)
                                  setState(() => _hasta = fecha);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _botonPrincipal(
                          titulo: 'Buscar eventos',
                          icono: Icons.search,
                          onPressed: _consultando ? null : _consultar,
                          cargando: _consultando,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _parcelaFiltro = null;
                                _tipoFiltro = null;
                                _moduloFiltro = null;
                                _desde = null;
                                _hasta = null;
                              });
                              _consultar();
                            },
                            icon: const Icon(
                              Icons.filter_alt_off_outlined,
                              size: 17,
                            ),
                            label: const Text('Limpiar filtros'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      Text(
                        '02',
                        style: GoogleFonts.spaceMono(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colores.tertiary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Eventos registrados',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 24,
                            color: textoPrincipal,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colores.primaryContainer,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          '${_registros.length}',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: colores.onPrimaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_consultando) const LinearProgressIndicator(),
                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: colores.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Error al consultar: $_error',
                        style: TextStyle(
                          color: colores.onErrorContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  if (!_consultando && _error == null && _registros.isEmpty)
                    _tarjetaVisual(
                      Column(
                        children: [
                          Icon(
                            Icons.event_note_outlined,
                            size: 36,
                            color: textoSecundario,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No hay eventos para los filtros seleccionados.',
                            textAlign: TextAlign.center,
                            style: estiloAyuda,
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  for (final evento in _registros) _registro(evento),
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
    backgroundColor: tema.scaffoldBackgroundColor,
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
              color: colores.primaryContainer,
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
    body: SafeArea(
      child: IndexedStack(index: _pagina, children: [_registrar(), _listado()]),
    ),
    bottomNavigationBar: BarraNavegacionAgromaiz(
      paginaActual: _pagina,
      paginas: const [
        OpcionBarraAgromaiz(
          etiqueta: 'Registrar',
          icono: Icons.edit_note_outlined,
          iconoSeleccionado: Icons.edit_note,
        ),
        OpcionBarraAgromaiz(
          etiqueta: 'Registros',
          icono: Icons.list_alt_outlined,
          iconoSeleccionado: Icons.list_alt,
        ),
      ],
      onSeleccionar: (indice) {
        FocusScope.of(context).unfocus();
        setState(() => _pagina = indice);
        if (indice == 1 && _registros.isEmpty) _consultar();
      },
    ),
  );
}