import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:Agromaiz/widgets/error_servidor_widget.dart';
import 'package:Agromaiz/repo/observaciones_pendientes_repo.dart';
import 'package:flutter/material.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:Agromaiz/screens/camara_screen.dart';
import 'package:Agromaiz/services/almacenamiento_imagen_service.dart';
import 'package:Agromaiz/repo/observaciones_imagen_repo.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/services/consulta_offline_service.dart';
import 'package:Agromaiz/models/parcela_model.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/models/observaciones_fenologicas_model.dart';
import 'package:Agromaiz/widgets/selector_general_widget.dart';
import 'package:Agromaiz/widgets/barra_navegacion_widget.dart';

class CaracterizacionScreen extends StatefulWidget {
  const CaracterizacionScreen({super.key, required this.usuario});
  final Usuario usuario;
  @override
  State<CaracterizacionScreen> createState() => _CaracterizacionScreenState();
}

class _CaracterizacionScreenState extends State<CaracterizacionScreen> {
  final _api = ApiService();
  final _pendientesRepo = ObservacionesPendientesRepo();
  List<Map<String, dynamic>> _pendientes = [];
  final _notas = TextEditingController();
  List<ParcelaModel> _parcelas = [];
  List<GermoplasmaModel> _germoplasmas = [];
  List<ObservacionFenologicaModel> _registros = [];
  List<Map<String, dynamic>> _etapasCatalogo = [];
  bool _guardando = false,
      _cargandoRegistros = false,
      _sincronizandoObservaciones = false;
  String? _errorRegistros;
  String? _errorSincronizacion;
  final List<FotoCaracterizacionCapturada> _fotosEnCaptura = [];
  List<Map<String, dynamic>> _coloresGrano = [];
  String? _parcelaId,
      _germoplasmaId,
      _variedad,
      _etapa,
      _parte = 'Hoja',
      _severidad;
  bool _cargando = false, _iniciado = false;
  int _pestana = 0;

  String get _nombreCapturista {
    final nombre = widget.usuario.nombreCompleto.trim();
    return nombre.isNotEmpty ? nombre : widget.usuario.username;
  }

  ThemeData get _tema => Theme.of(context);
  ColorScheme get c => _tema.colorScheme;
  Color get _verde => c.primary;
  Color get _tierra => _tema.scaffoldBackgroundColor;
  Color get _dorado => c.tertiary;
  Color get _texto => c.onSurface;
  Color get _secundario => c.onSurfaceVariant;
  Color get _borde => _tema.dividerColor;
  Color get _verdeSuave => c.primaryContainer;
  Color get _fondoInput => c.surfaceContainerHighest;

  TextStyle get subtitulo =>
      GoogleFonts.spaceMono(fontSize: 10, color: _secundario, height: 1.5);

  TextStyle get _estiloCampo =>
      GoogleFonts.spaceMono(fontSize: 11, color: _texto, height: 1.4);

  @override
  void initState() {
    super.initState();
    _cargarOpciones();
    _cargarRegistros();
    _cargarPendientes();
  }

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  Future<void> _cargarOpciones() async {
    if (!mounted) return;
    setState(() => _cargando = true);
    try {
      final p = await ConsultaOffline.modelos<ParcelaModel>(
        'parcelas_offline',
        ParcelaModel.fromJson,
      );
      final g = await ConsultaOffline.modelos<GermoplasmaModel>(
        'germoplasmas_offline',
        GermoplasmaModel.fromJson,
      );
      if (mounted)
        setState(() {
          _parcelas = p;
          _germoplasmas = g;
        });
    } catch (_) {}
    try {
      final colores = await ConsultaOffline.modelos<Map<String, dynamic>>(
        'catalogos_color_grano',
        (json) => Map<String, dynamic>.from(json),
      );
      if (mounted) setState(() => _coloresGrano = colores);
    } catch (e) {
      debugPrint('Catálogo de colores offline: $e');
    }
    try {
      final p = await _api.obtenerParcelas();
      if (mounted) setState(() => _parcelas = p);
    } catch (_) {}
    try {
      final g = await _api.obtenerGermoplasmas();
      if (mounted) setState(() => _germoplasmas = g);
    } catch (_) {}
    try {
      final etapas = await ConsultaOffline.modelos<Map<String, dynamic>>(
        'catalogos_etapas_fenologicas',
        (json) => Map<String, dynamic>.from(json),
      );
      if (mounted) setState(() => _etapasCatalogo = etapas);
    } catch (_) {}
    try {
      final etapas = await _api.obtenerEtapasFenologicas();
      if (mounted) setState(() => _etapasCatalogo = etapas);
    } catch (_) {}
    if (mounted) setState(() => _cargando = false);
  }

  void _mensaje(String mensaje) {
    if (!mounted) return;
    final texto = mensaje.toLowerCase();
    final esError =
        texto.contains('no se pudo') ||
        texto.contains('error') ||
        texto.contains('falló');
    final esExito =
        texto.contains('correctamente') ||
        texto.contains('terminada') ||
        texto.contains('actualizada') ||
        texto.contains('eliminada') ||
        texto.contains('guardada');
    final icono = esError
        ? Icons.error_outline_rounded
        : esExito
        ? Icons.check_circle_outline_rounded
        : Icons.info_outline_rounded;
    final acento = esError
        ? const Color(0xFFB65B43)
        : esExito
        ? const Color(0xFF386A4D)
        : const Color(0xFF5B7F35);
    final fondoIcono = esError
        ? const Color(0xFFFFEDE7)
        : const Color(0xFFEAF1DE);

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: fondoIcono,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icono, color: acento, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  mensaje,
                  softWrap: true,
                  style: GoogleFonts.spaceMono(
                    color: _texto,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 2800),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 18),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          backgroundColor: c.surface,
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: BorderSide(color: _borde),
          ),
        ),
      );
  }

  String _nombreParcela(String? id) {
    for (final p in _parcelas) {
      if (p.id == id)
        return p.nombre?.trim().isNotEmpty == true
            ? p.nombre!.trim()
            : 'Parcela sin nombre';
    }
    return 'Parcela';
  }

  String _nombreGermoplasma(String? id) {
    for (final g in _germoplasmas) {
      if (g.id == id)
        return [
          g.codigoAccesion?.toString() ?? '',
          g.nombreLocal?.toString() ?? '',
        ].where((x) => x.trim().isNotEmpty).join(' · ');
    }
    return 'Germoplasma';
  }

  Widget _tarjeta(Widget child, {EdgeInsetsGeometry? padding}) => Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: c.surface,
      border: Border.all(color: _borde),
      borderRadius: BorderRadius.circular(15),
    ),
    child: child,
  );

  Widget _cabecera({
    required String titulo,
    required String descripcion,
    String? etiqueta,
  }) {
    final hoy = DateTime.now();
    final fecha =
        '${hoy.day.toString().padLeft(2, '0')}/'
        '${hoy.month.toString().padLeft(2, '0')}/${hoy.year}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(19, 20, 19, 20),
      decoration: BoxDecoration(
        color: _verde,
        border: Border(bottom: BorderSide(color: _dorado, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: GoogleFonts.dmSerifDisplay(color: c.onPrimary, fontSize: 30),
          ),
          const SizedBox(height: 3),
          Text(
            descripcion,
            style: GoogleFonts.spaceMono(
              color: c.onPrimary.withValues(alpha: .85),
              fontSize: 10,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: c.tertiaryContainer,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  etiqueta ?? 'CAMPO',
                  style: GoogleFonts.spaceMono(
                    color: c.onTertiaryContainer,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Text(
                fecha,
                style: GoogleFonts.spaceMono(
                  color: c.onPrimary.withValues(alpha: .85),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _seccion({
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
              color: _dorado,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              titulo,
              style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: _texto),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(descripcion, style: subtitulo),
      const SizedBox(height: 16),
      _tarjeta(child),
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
                color: c.onPrimary,
              ),
            )
          : Icon(icono, size: 19),
      label: Text(
        titulo,
        style: GoogleFonts.spaceMono(fontSize: 11, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _verde,
        foregroundColor: c.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    ),
  );

  Widget _selector({
    required String titulo,
    required IconData icono,
    required String? valor,
    required List<String> opciones,
    required ValueChanged<String?> cambiar,
    String Function(String)? etiqueta,
  }) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: SelectorGeneral(
      titulo: titulo,
      icono: icono,
      valor: opciones.contains(valor) ? valor : null,
      opciones: opciones
          .map(
            (opcion) =>
                OpcionSelector(opcion, etiqueta?.call(opcion) ?? opcion),
          )
          .toList(),
      onChanged: cambiar,
      alturaMaxima: 240,
    ),
  );

  Widget _campo(
    String titulo,
    IconData icono,
    TextEditingController controlador,
    String ayuda, {
    int lineas = 1,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        titulo,
        style: GoogleFonts.spaceMono(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: _texto,
        ),
      ),
      const SizedBox(height: 9),
      TextField(
        controller: controlador,
        maxLines: lineas,
        style: _estiloCampo,
        decoration: InputDecoration(
          hintText: ayuda,
          hintStyle: GoogleFonts.spaceMono(fontSize: 10, color: _secundario),
          alignLabelWithHint: lineas > 1,
          prefixIcon: Icon(icono, color: _verde, size: 20),
          filled: true,
          fillColor: _fondoInput,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: BorderSide(color: _borde),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: BorderSide(color: _borde),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: BorderSide(color: _verde, width: 1.6),
          ),
        ),
      ),
    ],
  );

  Widget _seleccionInicial() => ListView(
    key: const PageStorageKey<String>('observaciones_seleccion'),
    padding: EdgeInsets.zero,
    children: [
      _cabecera(
        titulo: 'Nueva observación',
        descripcion: 'Registro fenologico y evidencia del cultivo',
        etiqueta: 'NUEVO',
      ),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _seccion(
                  numero: '01',
                  titulo: 'Datos generales',
                  descripcion:
                      'Selecciona la parcela y el germoplasma antes de comenzar la observación.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_cargando) const LinearProgressIndicator(),
                      SelectorGeneral(
                        titulo: 'Parcela',
                        icono: Icons.landscape_outlined,
                        obligatorio: true,
                        valor: _parcelas.any((p) => p.id == _parcelaId)
                            ? _parcelaId
                            : null,
                        opciones: _parcelas
                            .where((p) => p.id != null && p.id!.isNotEmpty)
                            .map(
                              (p) => OpcionSelector(
                                p.id!,
                                p.nombre?.trim().isNotEmpty == true
                                    ? p.nombre!.trim()
                                    : 'Parcela sin nombre',
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _parcelaId = v),
                      ),
                      const SizedBox(height: 14),
                      SelectorGeneral(
                        titulo: 'Germoplasma',
                        icono: Icons.grass,
                        obligatorio: true,
                        valor: _germoplasmas.any((g) => g.id == _germoplasmaId)
                            ? _germoplasmaId
                            : null,
                        opciones: _germoplasmas
                            .where((g) => g.id != null && g.id!.isNotEmpty)
                            .map(
                              (g) => OpcionSelector(
                                g.id!,
                                _nombreGermoplasma(g.id),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _germoplasmaId = v),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _cargando ? null : _cargarOpciones,
                        icon: const Icon(Icons.refresh),
                        label: Text(
                          'Actualizar opciones',
                          style: GoogleFonts.spaceMono(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _botonPrincipal(
                  titulo: 'Comenzar observación',
                  icono: Icons.arrow_forward_rounded,
                  onPressed: _parcelaId == null || _germoplasmaId == null
                      ? null
                      : () => setState(() => _iniciado = true),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  Future<void> _abrirCapturaFotografica() async {
    if (_parcelaId == null || _germoplasmaId == null) return;
    final foto = await Navigator.of(context).push<FotoCaracterizacionCapturada>(
      MaterialPageRoute(
        builder: (_) => _CapturaFotograficaCaracterizacionScreen(
          nombreParcela: _nombreParcela(_parcelaId),
          parcelaId: _parcelaId!,
          germoplasmaId: _germoplasmaId!,
          nombreGermoplasma: _nombreGermoplasma(_germoplasmaId),
        ),
      ),
    );
    if (foto != null && mounted) setState(() => _fotosEnCaptura.add(foto));
  }

  int? _idEtapaSeleccionada() => int.tryParse(_etapa ?? '');

  String _nombreEtapa(int id) {
    for (final e in _etapasCatalogo) {
      if (int.tryParse('${e['id']}') == id) {
        final codigo = (e['codigo'] ?? '').toString();
        final nombre = (e['nombre'] ?? '').toString();
        return [codigo, nombre].where((v) => v.isNotEmpty).join(' · ');
      }
    }
    return 'Etapa #$id';
  }

  String get _usuarioId =>
      widget.usuario.syncId?.toString().trim().isNotEmpty == true
      ? widget.usuario.syncId.toString()
      : widget.usuario.username;

  Future<void> _cargarPendientes() async {
    try {
      final items = await _pendientesRepo.listar(_usuarioId);
      if (mounted) setState(() => _pendientes = items);
    } catch (e) {
      if (mounted) _mensaje('No se pudieron leer los pendientes: $e');
    }
  }

  Future<void> _cargarRegistros() async {
    if (_cargandoRegistros) return;
    setState(() {
      _cargandoRegistros = true;
      _errorRegistros = null;
    });
    try {
      _invalidarFotosServidor();
      final registros = await _api.obtenerObservacionesFenologicas();
      if (mounted) setState(() => _registros = registros);
    } catch (e) {
      if (mounted) setState(() => _errorRegistros = e.toString());
    } finally {
      if (mounted) setState(() => _cargandoRegistros = false);
    }
  }

  Future<void> _sincronizarPendientes() async {
    if (_sincronizandoObservaciones) return;
    setState(() {
      _sincronizandoObservaciones = true;
      _errorSincronizacion = null;
    });
    try {
      await _api.probarConexion();
      final enviados = await _pendientesRepo.sincronizar(_usuarioId, _api);
      await _cargarPendientes();
      _invalidarFotosServidor();
      await _cargarRegistros();
      final errores = _pendientes
          .where((p) => p['ultimo_error']?.toString().trim().isNotEmpty == true)
          .toList();
      if (!mounted) return;
      if (errores.isNotEmpty) {
        setState(
          () => _errorSincronizacion = errores
              .map((p) => 'Registro ${p['id']}: ${p['ultimo_error']}')
              .join('\n\n'),
        );
      } else {
        _mensaje('Sincronización terminada. Formularios creados: $enviados.');
      }
    } catch (e) {
      if (mounted) setState(() => _errorSincronizacion = e.toString());
    } finally {
      if (mounted) setState(() => _sincronizandoObservaciones = false);
    }
  }

  Future<void> _guardarObservacion() async {
    if (_guardando || _parcelaId == null || _germoplasmaId == null) return;
    final etapaId = _idEtapaSeleccionada();
    if (etapaId == null) {
      _mensaje('Selecciona una etapa fenológica del catálogo descargado.');
      return;
    }
    if (_severidad == null || _parte == null) {
      _mensaje('Selecciona la parte fotografiada y la severidad.');
      return;
    }
    setState(() => _guardando = true);
    try {
      final observacion = ObservacionFenologicaModel(
        parcelaId: _parcelaId!,
        germoplasmaId: _germoplasmaId!,
        etapaFenologicaId: etapaId,
        partePlanta: _parte!.toLowerCase(),
        severidad: _severidad!.split(' · ').first,
        diagnostico: null,
        notas: _notas.text.trim(),
        fotografias: const [],
      );
      await _pendientesRepo.guardar(
        observacion: observacion,
        usuarioId: _usuarioId,
        capturista: _nombreCapturista,
        fotos: List<FotoCaracterizacionCapturada>.from(_fotosEnCaptura),
      );
      if (!mounted) return;
      setState(() {
        _fotosEnCaptura.clear();
        _notas.clear();
        _etapa = null;
        _severidad = null;
        _variedad = null;
        _parte = 'Hoja';
        _iniciado = false;
        _pestana = 1;
      });
      await _cargarPendientes();
      if (!mounted) return;
      _mensaje('Observación guardada. Intentando sincronizar automáticamente…');
      await _sincronizarPendientes();
    } catch (e) {
      if (mounted) _mensaje('No se pudo guardar el registro: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  String _nombreColor(String? id) {
    for (final color in _coloresGrano) {
      if (color['id']?.toString() == id)
        return color['nombre']?.toString() ?? '';
    }
    return '';
  }

  Widget _evidencia(List<FotoCaracterizacionCapturada> fotos) => Wrap(
    spacing: 9,
    runSpacing: 9,
    children: [
      for (final foto in fotos)
        ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child: Image.file(
            foto.archivo,
            width: 90,
            height: 90,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(
              width: 90,
              height: 90,
              child: Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
    ],
  );

  Widget _formulario() {
    if (!_iniciado) return _seleccionInicial();
    return ListView(
      key: const PageStorageKey<String>('observaciones_formulario'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.zero,
      children: [
        _cabecera(
          titulo: 'Nueva observación',
          descripcion: 'Caracterización fenológica de maíz',
          etiqueta: 'EN CAPTURA',
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => setState(() => _iniciado = false),
                        icon: const Icon(Icons.arrow_back_rounded),
                        tooltip: 'Cambiar parcela o germoplasma',
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nombreParcela(_parcelaId),
                              style: GoogleFonts.dmSerifDisplay(
                                fontSize: 22,
                                color: _texto,
                              ),
                            ),
                            Text(
                              _nombreGermoplasma(_germoplasmaId),
                              style: subtitulo,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _seccion(
                    numero: '01',
                    titulo: 'Ubicación y parcela',
                    descripcion:
                        'Datos definidos al iniciar el registro; no es necesario capturarlos otra vez.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _detalleFila(
                          Icons.landscape_outlined,
                          'Parcela',
                          _nombreParcela(_parcelaId),
                        ),
                        _detalleFila(
                          Icons.grass_rounded,
                          'Germoplasma',
                          _nombreGermoplasma(_germoplasmaId),
                        ),
                        _detalleFila(
                          Icons.tag_outlined,
                          'ID de parcela',
                          _parcelaId ?? '',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _seccion(
                    numero: '02',
                    titulo: 'Cultivo',
                    descripcion:
                        'Selecciona las características observadas en campo.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _selector(
                          titulo: 'Variedad de maíz nativo (color de grano)',
                          icono: Icons.palette_outlined,
                          valor: _variedad,
                          opciones: _coloresGrano
                              .where((x) => x['id'] != null)
                              .map((x) => x['id'].toString())
                              .toList(),
                          cambiar: (v) => setState(() => _variedad = v),
                          etiqueta: (id) => _nombreColor(id),
                        ),
                        _selector(
                          titulo: 'Etapa fenológica',
                          icono: Icons.timeline,
                          valor: _etapa,
                          opciones: _etapasCatalogo
                              .where((e) => int.tryParse('${e['id']}') != null)
                              .map((e) => '${e['id']}')
                              .toSet()
                              .toList(),
                          etiqueta: (id) => _nombreEtapa(int.parse(id)),
                          cambiar: (v) => setState(() => _etapa = v),
                        ),
                        _selector(
                          titulo: 'Parte de la planta fotografiada',
                          icono: Icons.photo_camera_outlined,
                          valor: _parte,
                          opciones: const [
                            'Hoja',
                            'Tallo',
                            'Mazorca',
                            'Espiga',
                            'Planta completa',
                          ],
                          cambiar: (v) => setState(() => _parte = v),
                        ),
                        _selector(
                          titulo: 'Severidad',
                          icono: Icons.monitor_heart_outlined,
                          valor: _severidad,
                          opciones: const [
                            '0 · Sin síntomas',
                            '1 · Leve (menos de 5 %)',
                            '2 · Moderada (5–25 %)',
                            '3 · Severa (más de 25 %)',
                          ],
                          cambiar: (v) => setState(() => _severidad = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _seccion(
                    numero: '03',
                    titulo: 'Evidencia fotográfica',
                    descripcion:
                        'Opcional: agrega fotografías ahora o continúa sin ellas. El formulario se sincroniza primero.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_fotosEnCaptura.isNotEmpty) ...[
                          _evidencia(_fotosEnCaptura),
                          const SizedBox(height: 12),
                        ] else ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 21,
                            ),
                            decoration: BoxDecoration(
                              color: _fondoInput,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: _borde),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: _verde,
                                  size: 32,
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  'Sin fotografías añadidas',
                                  style: subtitulo,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        OutlinedButton.icon(
                          onPressed: _abrirCapturaFotografica,
                          icon: const Icon(Icons.add_a_photo_outlined),
                          label: Text(
                            'Agregar fotografía',
                            style: GoogleFonts.spaceMono(fontSize: 11),
                          ),
                        ),
                        if (_fotosEnCaptura.isNotEmpty)
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => _fotosEnCaptura.removeLast()),
                            icon: const Icon(Icons.delete_outline),
                            label: Text(
                              'Quitar última',
                              style: GoogleFonts.spaceMono(fontSize: 10),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _seccion(
                    numero: '04',
                    titulo: 'Notas de campo',
                    descripcion: 'Describe lo observado durante la captura.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _campo(
                          'Notas',
                          Icons.notes_outlined,
                          _notas,
                          'Síntomas, plagas vistas, clima reciente, manejo…',
                          lineas: 3,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'CAPTURISTA · USUARIO EN SESIÓN',
                          style: GoogleFonts.spaceMono(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: _secundario,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: _fondoInput,
                            border: Border.all(color: _borde),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                color: _verde,
                                size: 19,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _nombreCapturista,
                                  style: _estiloCampo,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 27),
                  Container(
                    padding: const EdgeInsets.only(top: 16),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: _borde)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Resumen del registro',
                                style: GoogleFonts.spaceMono(
                                  fontSize: 11,
                                  color: _secundario,
                                ),
                              ),
                            ),
                            Text(
                              '${_fotosEnCaptura.length} fotografía(s)',
                              style: GoogleFonts.spaceMono(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: _verde,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _botonPrincipal(
                          titulo: 'Guardar observación',
                          icono: Icons.arrow_forward_rounded,
                          onPressed: _guardando ? null : _guardarObservacion,
                          cargando: _guardando,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Primero se envía el formulario. Después se suben las fotografías disponibles. Un fallo en las imágenes no impide registrar la observación.',
                          style: subtitulo,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  bool _operacionServidor = false;

  Future<void> _editarRegistroServidor(
    ObservacionFenologicaModel registro,
  ) async {
    final id = registro.id?.trim() ?? '';
    if (id.isEmpty || _operacionServidor) {
      _mensaje('Este registro no tiene identificador de servidor válido.');
      return;
    }
    final notas = TextEditingController(text: registro.notas);
    String parte = registro.partePlanta;
    String severidad = registro.severidad;
    int etapa = registro.etapaFenologicaId;
    final opcionesEtapa = _etapasCatalogo
        .map((e) => int.tryParse('${e['id']}'))
        .whereType<int>()
        .toSet();
    if (!opcionesEtapa.contains(etapa)) opcionesEtapa.add(etapa);
    final guardar = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, cambiar) => AlertDialog(
          title: const Text('Editar observación'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: etapa,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Etapa fenológica',
                  ),
                  items: opcionesEtapa
                      .map(
                        (id) => DropdownMenuItem(
                          value: id,
                          child: Text(
                            _nombreEtapa(id),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) cambiar(() => etapa = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: parte,
                  decoration: const InputDecoration(
                    labelText: 'Parte fotografiada',
                  ),
                  onChanged: (v) => parte = v,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: severidad,
                  decoration: const InputDecoration(labelText: 'Severidad'),
                  onChanged: (v) => severidad = v,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notas,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Notas'),
                ),
                const SizedBox(height: 8),
                const Text('Las fotografías se conservan sin modificaciones.'),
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
    final notasEditadas = notas.text.trim();
    notas.dispose();
    if (guardar != true || !mounted) return;
    if (parte.trim().isEmpty || severidad.trim().isEmpty) {
      _mensaje('La parte fotografiada y la severidad son obligatorias.');
      return;
    }
    setState(() => _operacionServidor = true);
    try {
      await _api.actualizarObservacionFenologica(id, {
        'etapa_fenologica_id': etapa,
        'parte_planta': parte.trim(),
        'severidad': severidad.trim(),
        'notas': notasEditadas,
      });
      await _cargarRegistros();
      if (mounted) _mensaje('Observación actualizada.');
    } catch (e) {
      if (mounted) _mensaje('No se pudo actualizar: $e');
    } finally {
      if (mounted) setState(() => _operacionServidor = false);
    }
  }

  final _multimediaServidor = CaracterizacionMultimediaRepo();

  Future<void> _eliminarRegistroServidor(
    ObservacionFenologicaModel registro,
  ) async {
    final id = registro.id?.trim() ?? '';
    if (id.isEmpty || _operacionServidor) {
      _mensaje('Este registro no tiene identificador de servidor válido.');
      return;
    }
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar observación'),
        content: const Text(
          'Primero se eliminarán las fotografías asociadas y después la observación. Esta acción no se puede deshacer.',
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
    if (confirmar != true || !mounted) return;
    setState(() => _operacionServidor = true);
    try {
      await _multimediaServidor.eliminarMultimediaServidor(
        id,
        observacionFenologica: true,
      );
      await _api.eliminarObservacionFenologica(id);
      await _multimediaServidor.eliminarFotografiasLocalesPorServidor(id);
      _invalidarFotosServidor();
      await _cargarRegistros();
      if (mounted) _mensaje('Observación eliminada del servidor.');
    } catch (e) {
      if (mounted) _mensaje('No se pudo eliminar: $e');
    } finally {
      if (mounted) setState(() => _operacionServidor = false);
    }
  }

  final Map<String, Future<List<Map<String, dynamic>>>> _consultasFotos = {};
  final Map<String, Future<http.Response>> _descargasFotos = {};

  Future<List<Map<String, dynamic>>> _fotosDelServidor(String mongoId) =>
      _consultasFotos.putIfAbsent(
        mongoId,
        () => _multimediaServidor.listarMultimediaServidor(
          mongoId,
          observacionFenologica: true,
        ),
      );

  void _invalidarFotosServidor() {
    _consultasFotos.clear();
    _descargasFotos.clear();
  }

  String? _urlDeFoto(Map<String, dynamic> foto) {
    for (final key in [
      'url',
      'url_archivo',
      'archivo_url',
      'url_publica',
      'public_url',
      'download_url',
      'file_url',
      'ruta_publica',
    ]) {
      final valor = foto[key];
      if (valor is String && valor.trim().isNotEmpty) {
        final uri = Uri.tryParse(valor.trim());
        if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
          return uri.toString();
        }
        if (valor.startsWith('/')) {
          final base = Uri.tryParse(ApiService.baseUrl);
          if (base != null) return base.resolve(valor).toString();
        }
      }
    }
    final archivo = foto['archivo'];
    if (archivo is Map) {
      return _urlDeFoto(Map<String, dynamic>.from(archivo));
    }
    return null;
  }

  Future<http.Response> _descargarFoto(String url) async {
    final uri = Uri.parse(url);
    final esAlmacenamientoFirmado =
        uri.queryParameters.containsKey('X-Amz-Signature') ||
        uri.host.endsWith('.r2.cloudflarestorage.com');
    final token = esAlmacenamientoFirmado
        ? null
        : await _multimediaServidor.tokenParaImagenes();
    final respuesta = await http
        .get(
          uri,
          headers: {
            if (token != null && token.isNotEmpty)
              'Authorization': 'Bearer $token',
          },
        )
        .timeout(const Duration(seconds: 25));
    if (respuesta.statusCode < 200 || respuesta.statusCode >= 300) {
      debugPrint(
        '[Multimedia] Error HTTP ${respuesta.statusCode}; '
        'tipo=${respuesta.headers['content-type']}; '
        'respuesta=${respuesta.body.length > 250 ? respuesta.body.substring(0, 250) : respuesta.body}',
      );
      throw HttpException('HTTP ${respuesta.statusCode} al descargar imagen');
    }
    final tipo = respuesta.headers['content-type'] ?? '';
    if (!tipo.toLowerCase().startsWith('image/')) {
      throw const FormatException('La URL no devolvió una imagen');
    }
    return respuesta;
  }

  void _reintentarGaleria(String mongoId) {
    setState(() {
      _consultasFotos.remove(mongoId);
      _descargasFotos.clear();
    });
  }

  Widget _miniaturaServidor(Map<String, dynamic> foto, String mongoId) {
    final url = _urlDeFoto(foto);
    if (url == null) {
      return _marcoMiniatura(
        const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported_outlined),
            SizedBox(height: 5),
            Text('Sin enlace', style: TextStyle(fontSize: 11)),
          ],
        ),
      );
    }
    return FutureBuilder<http.Response>(
      future: _descargasFotos.putIfAbsent(url, () => _descargarFoto(url)),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('[Multimedia] Error de miniatura: ${snapshot.error}');
          return _marcoMiniatura(
            InkWell(
              onTap: () => _reintentarGaleria(mongoId),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.broken_image_outlined, size: 27),
                  SizedBox(height: 5),
                  Text('Reintentar', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return _marcoMiniatura(
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        final bytes = snapshot.data!.bodyBytes;
        return _marcoMiniatura(
          InkWell(
            onTap: () => showDialog<void>(
              context: context,
              builder: (ctx) => Dialog(
                insetPadding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 5,
                        child: Image.memory(
                          bytes,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image_outlined, size: 55),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close),
                      label: const Text('Cerrar'),
                    ),
                  ],
                ),
              ),
            ),
            child: Image.memory(
              bytes,
              width: 106,
              height: 106,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        );
      },
    );
  }

  Widget _marcoMiniatura(Widget contenido) => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: Container(
      width: 106,
      height: 106,
      color: c.surfaceContainerHighest,
      child: contenido,
    ),
  );

  Widget _galeriaServidor(String? mongoId) {
    if (mongoId == null || mongoId.trim().isEmpty) {
      return const Text('No se encontró el ID de la observación.');
    }
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _fotosDelServidor(mongoId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return ErrorServidorWidget(
            titulo: 'No se pudieron consultar las fotografías',
            mensaje:
                'El formulario sigue disponible. Puedes volver a intentar cargar la evidencia.',
            errorTecnico: snapshot.error.toString(),
            onReintentar: () => _reintentarGaleria(mongoId),
          );
        }
        final fotos = (snapshot.data ?? [])
            .where(
              (f) =>
                  f['tipo_medio'] == null ||
                  f['tipo_medio'].toString().toLowerCase() == 'imagen',
            )
            .toList();
        if (fotos.isEmpty) {
          return Text('Sin fotografías en el servidor', style: subtitulo);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${fotos.length} fotografía(s) en el servidor',
                    style: subtitulo,
                  ),
                ),
                IconButton(
                  tooltip: 'Actualizar fotografías',
                  onPressed: () => _reintentarGaleria(mongoId),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final foto in fotos) _miniaturaServidor(foto, mongoId),
              ],
            ),
            const SizedBox(height: 7),
            Text('Toca una imagen para ampliarla', style: subtitulo),
          ],
        );
      },
    );
  }

  Widget _detalleFila(IconData icono, String etiqueta, String valor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.primaryContainer,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icono, color: c.primary, size: 19),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                etiqueta,
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  color: c.onSurfaceVariant,
                ),
              ),
              Text(
                valor.isEmpty ? 'Sin registrar' : valor,
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: _texto,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _listado() => RefreshIndicator(
    onRefresh: () async {
      await _cargarPendientes();
      await _cargarRegistros();
    },
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
      children: [
        Text(
          'Consulta las observaciones de parcelas y germoplasmas registrados.',
          style: subtitulo,
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _cargandoRegistros
              ? null
              : () async {
                  await _cargarPendientes();
                  await _cargarRegistros();
                },
          icon: const Icon(Icons.refresh),
          label: const Text('Actualizar resultados'),
        ),
        if (_errorSincronizacion != null) ...[
          const SizedBox(height: 12),
          ErrorServidorWidget(
            titulo: 'No se completó la sincronización',
            mensaje:
                'Una o más fotografías o formularios no se pudieron enviar. El registro permanece en el dispositivo para revisión o reintento seguro.',
            errorTecnico: _errorSincronizacion!,
            onReintentar: _sincronizandoObservaciones
                ? null
                : _sincronizarPendientes,
          ),
        ],
        if (_pendientes.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: _borde),
            ),
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                initiallyExpanded: false,
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.phone_android_rounded, color: c.primary),
                ),
                title: Text(
                  'ALMACENAMIENTO LOCAL · ${_pendientes.length}',
                  style: GoogleFonts.spaceMono(
                    color: _texto,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  'Registros del dispositivo · toca para desplegar\nNo son registros adicionales del servidor',
                  style: subtitulo,
                ),
                children: [
                  for (final item in _pendientes)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _tarjeta(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.cloud_off_outlined,
                                  color: c.tertiary,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    _nombreParcela(
                                      (item['datos'] as Map)['parcela_id']
                                          ?.toString(),
                                    ),
                                    style: GoogleFonts.dmSerifDisplay(
                                      fontSize: 19,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _nombreGermoplasma(
                                (item['datos'] as Map)['germoplasma_id']
                                    ?.toString(),
                              ),
                              style: subtitulo,
                            ),
                            const SizedBox(height: 8),
                            _detalleFila(
                              Icons.timeline,
                              'Etapa fenológica',
                              _nombreEtapa(
                                int.tryParse(
                                      '${(item['datos'] as Map)['etapa_fenologica_id']}',
                                    ) ??
                                    0,
                              ),
                            ),
                            _detalleFila(
                              Icons.photo_camera_outlined,
                              'Parte fotografiada',
                              '${(item['datos'] as Map)['parte_planta']}',
                            ),
                            _detalleFila(
                              Icons.monitor_heart_outlined,
                              'Severidad',
                              '${(item['datos'] as Map)['severidad']}',
                            ),
                            _detalleFila(
                              Icons.photo_library_outlined,
                              'Fotografías locales',
                              '${(item['rutas_fotos'] as List).length}',
                            ),
                            if (item['estado'] == 'envio_incierto' ||
                                item['estado'] == 'requiere_revision')
                              const Text(
                                'ENVÍO SIN CONFIRMAR · Verifica en el servidor antes de reintentar',
                                style: TextStyle(
                                  color: Colors.deepOrange,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            if (item['estado'] == 'formulario_enviado')
                              const Text(
                                'Formulario enviado; fotografías pendientes',
                                style: TextStyle(color: Colors.orange),
                              ),
                            if (item['ultimo_error']
                                    ?.toString()
                                    .trim()
                                    .isNotEmpty ==
                                true)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: ErrorServidorWidget(
                                  titulo:
                                      'Registro pendiente de sincronización',
                                  mensaje:
                                      'El formulario y sus fotografías todavía no se han confirmado completamente.',
                                  errorTecnico: item['ultimo_error'].toString(),
                                ),
                              ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final ruta
                                    in (item['rutas_fotos'] as List)
                                        .cast<String>())
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(9),
                                    child: Image.file(
                                      File(ruta),
                                      width: 75,
                                      height: 75,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => const Icon(
                                        Icons.broken_image_outlined,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed:
                                    item['servidor_id']
                                            ?.toString()
                                            .isNotEmpty ==
                                        true
                                    ? null
                                    : () async {
                                        final ok = await showDialog<bool>(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            title: const Text(
                                              'Eliminar pendiente',
                                            ),
                                            content: const Text(
                                              'Se eliminarán el registro local y sus fotografías. ¿Continuar?',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, false),
                                                child: const Text('Cancelar'),
                                              ),
                                              FilledButton(
                                                onPressed: () =>
                                                    Navigator.pop(ctx, true),
                                                child: const Text('Eliminar'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (ok == true) {
                                          try {
                                            await _pendientesRepo.eliminar(
                                              item['id'].toString(),
                                              _usuarioId,
                                            );
                                            await _cargarPendientes();
                                          } catch (e) {
                                            if (mounted)
                                              _mensaje(
                                                'No se pudo eliminar: $e',
                                              );
                                          }
                                        }
                                      },
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Eliminar local'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _sincronizandoObservaciones
                        ? null
                        : _sincronizarPendientes,
                    icon: const Icon(Icons.cloud_upload_outlined),
                    label: Text(
                      _sincronizandoObservaciones
                          ? 'Sincronizando…'
                          : 'Sincronizar pendientes',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (_cargandoRegistros) const LinearProgressIndicator(),
        if (_errorRegistros != null)
          Padding(
            padding: const EdgeInsets.all(10),
            child: ErrorServidorWidget(
              titulo: 'No se pudo consultar el servidor',
              mensaje: 'Los registros locales siguen disponibles.',
              errorTecnico: _errorRegistros!,
              onReintentar: _cargarRegistros,
            ),
          ),
        const SizedBox(height: 25),
        Row(
          children: [
            Text(
              '01',
              style: GoogleFonts.spaceMono(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: _dorado,
              ),
            ),
            const SizedBox(width: 12),
            Icon(Icons.cloud_done_rounded, color: _verde),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                'REGISTROS DEL SERVIDOR',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _texto,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          'Observaciones guardadas en línea. Esta lista es independiente del almacenamiento local.',
          style: subtitulo,
        ),
        Divider(color: c.outlineVariant, height: 22),
        if (_registros.isEmpty &&
            !_cargandoRegistros &&
            _errorRegistros == null)
          _tarjeta(
            const Text('Aún no hay observaciones registradas en el servidor.'),
          ),
        for (final r in _registros)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _tarjeta(
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _verdeSuave,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(Icons.grass_rounded, color: c.primary),
                  ),
                  title: Text(
                    _nombreParcela(r.parcelaId),
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 20,
                      color: _texto,
                    ),
                  ),
                  subtitle: Text(
                    _nombreGermoplasma(r.germoplasmaId),
                    style: subtitulo,
                  ),
                  children: [
                    Divider(color: c.outlineVariant),
                    _detalleFila(
                      Icons.timeline_rounded,
                      'Etapa fenológica',
                      _nombreEtapa(r.etapaFenologicaId),
                    ),
                    _detalleFila(
                      Icons.photo_camera_outlined,
                      'Parte fotografiada',
                      r.partePlanta,
                    ),
                    _detalleFila(
                      Icons.monitor_heart_outlined,
                      'Severidad',
                      r.severidad,
                    ),
                    _detalleFila(Icons.notes_rounded, 'Notas', r.notas),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: _fondoInput,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _borde),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.photo_library_rounded,
                                color: c.primary,
                              ),
                              const SizedBox(width: 9),
                              const Expanded(
                                child: Text(
                                  'Evidencia fotográfica',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          // Las fotografías viven en /multimedia, no en
                          // r.fotografias del formulario.
                          _galeriaServidor(r.id),
                        ],
                      ),
                    ),
                    _detalleFila(
                      Icons.info_outline_rounded,
                      'Estado',
                      r.estado ?? '',
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                _operacionServidor ||
                                    r.id == null ||
                                    r.id!.isEmpty
                                ? null
                                : () => _editarRegistroServidor(r),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Editar'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                _operacionServidor ||
                                    r.id == null ||
                                    r.id!.isEmpty
                                ? null
                                : () => _eliminarRegistroServidor(r),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Eliminar'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: c.error,
                            ),
                          ),
                        ),
                      ],
                    ),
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
    resizeToAvoidBottomInset: true,
    backgroundColor: _tierra,
    appBar: AppBar(
      backgroundColor: _verde,
      foregroundColor: c.onPrimary,
      elevation: 0,
      title: Text(
        'AgroMaíz',
        style: GoogleFonts.dmSerifDisplay(fontSize: 26, color: c.onPrimary),
      ),
      actions: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(right: 17),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: _verdeSuave,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'CAMPO',
              style: GoogleFonts.spaceMono(
                color: c.onPrimaryContainer,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: _pestana == 0
          ? _formulario()
          : Column(
              children: [
                _cabecera(
                  titulo: 'Observaciones registradas',
                  descripcion:
                      'Consulta y seguimiento de observaciones fenológicas',
                  etiqueta: 'REGISTROS',
                ),
                Expanded(child: _listado()),
              ],
            ),
    ),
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
      onSeleccionar: (i) {
        setState(() => _pestana = i);
        if (i == 1) {
          _cargarRegistros();
          _cargarPendientes();
        }
      },
    ),
  );
}

class _CapturaFotograficaCaracterizacionScreen extends StatefulWidget {
  const _CapturaFotograficaCaracterizacionScreen({
    required this.nombreParcela,
    required this.parcelaId,
    required this.germoplasmaId,
    required this.nombreGermoplasma,
  });
  final String nombreParcela;
  final String parcelaId;
  final String germoplasmaId;
  final String nombreGermoplasma;

  @override
  State<_CapturaFotograficaCaracterizacionScreen> createState() =>
      _CapturaFotograficaCaracterizacionScreenState();
}

class _CapturaFotograficaCaracterizacionScreenState
    extends State<_CapturaFotograficaCaracterizacionScreen> {
  final _picker = ImagePicker();
  final _almacenamiento = AlmacenamientoImagenService();

  File? _foto;
  DateTime? _fechaFoto;
  Position? _ubicacion;
  String? _errorUbicacion;
  bool _cargandoFoto = false;
  bool _cargandoGps = false;

  Color get _verde => Theme.of(context).colorScheme.primary;
  Color get _texto => Theme.of(context).colorScheme.onSurface;
  Color get _secundario => Theme.of(context).colorScheme.onSurfaceVariant;
  Color get _borde => Theme.of(context).dividerColor;
  Color get _fondoInput =>
      Theme.of(context).colorScheme.surfaceContainerHighest;

  TextStyle get _detalle =>
      GoogleFonts.spaceMono(fontSize: 11, color: _secundario, height: 1.5);

  InputDecoration _decoracion(String etiqueta, {String? ayuda}) {
    return InputDecoration(
      labelText: etiqueta,
      hintText: ayuda,
      filled: true,
      fillColor: _fondoInput,
      labelStyle: GoogleFonts.spaceMono(fontSize: 11, color: _secundario),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _borde),
      ),
    );
  }

  void _aviso(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1DE),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF5B7F35),
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  mensaje,
                  style: GoogleFonts.spaceMono(
                    color: _texto,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.surface,
          duration: const Duration(milliseconds: 2800),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 18),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: BorderSide(color: _borde),
          ),
        ),
      );
  }

  Future<void> _tomarFoto() async {
    if (_cargandoFoto) return;
    try {
      final foto = await Navigator.push<File>(
        context,
        MaterialPageRoute(builder: (_) => const CamaraScreen()),
      );
      if (foto == null || !mounted) return;
      await _asignarFoto(foto);
    } catch (e) {
      _aviso('No se pudo abrir la cámara: $e');
    }
  }

  Future<void> _galeria() async {
    if (_cargandoFoto) return;
    setState(() => _cargandoFoto = true);
    try {
      final elegida = await _picker.pickImage(source: ImageSource.gallery);
      if (elegida == null) return;
      final optimizada = await _almacenamiento.guardarImagen(
        File(elegida.path),
      );
      if (!mounted) return;
      await _asignarFoto(optimizada);
    } catch (e) {
      _aviso('No se pudo procesar la fotografía: $e');
    } finally {
      if (mounted) setState(() => _cargandoFoto = false);
    }
  }

  Future<void> _asignarFoto(File archivo) async {
    if (!mounted) return;
    setState(() {
      _foto = archivo;
      _fechaFoto = DateTime.now();
      _ubicacion = null;
      _errorUbicacion = null;
    });
    await _actualizarUbicacion(mostrarAviso: false);
  }

  Future<void> _actualizarUbicacion({bool mostrarAviso = true}) async {
    if (_cargandoGps) return;
    setState(() {
      _cargandoGps = true;
      _errorUbicacion = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError(
          'GPS desactivado. Actívalo y toca Actualizar ubicación.',
        );
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        throw StateError(
          'Permiso de ubicación no concedido. Revisa los ajustes de la app.',
        );
      }
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: const Duration(seconds: 35),
        ),
      );
      if (!mounted) return;
      setState(() => _ubicacion = posicion);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _errorUbicacion = e.toString().replaceFirst('Bad state: ', ''),
      );
      if (mostrarAviso) _aviso(_errorUbicacion!);
    } finally {
      if (mounted) setState(() => _cargandoGps = false);
    }
  }

  Widget _imagen({double alto = 290}) {
    return Container(
      width: double.infinity,
      height: alto,
      decoration: BoxDecoration(
        color: _fondoInput,
        border: Border.all(color: _borde),
        borderRadius: BorderRadius.circular(16),
      ),
      child: _foto == null
          ? Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.camera_alt_outlined, color: _verde, size: 54),
                const SizedBox(height: 12),
                Text('Todavía no hay fotografía', style: _detalle),
              ],
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Image.file(
                _foto!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: _secundario,
                    size: 44,
                  ),
                ),
              ),
            ),
    );
  }

  void _agregarFotografia() {
    final archivo = _foto;
    if (archivo == null) {
      _aviso('Primero toma o selecciona una fotografía.');
      return;
    }
    Navigator.pop(
      context,
      FotoCaracterizacionCapturada(
        archivo: archivo,
        fechaCaptura: _fechaFoto ?? DateTime.now(),
        seccion: 'general',
        latitud: _ubicacion?.latitude,
        longitud: _ubicacion?.longitude,
        altitud: _ubicacion?.altitude,
        precisionGps: _ubicacion?.accuracy,
        datosFormulario: {
          'parcela_id': widget.parcelaId,
          'germoplasma_id': widget.germoplasmaId,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colores = tema.colorScheme;
    return Scaffold(
      backgroundColor: tema.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: _verde,
        foregroundColor: colores.onPrimary,
        title: Text(
          'AgroMaíz',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 26,
            color: colores.onPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(19, 20, 19, 20),
              decoration: BoxDecoration(
                color: _verde,
                border: Border(
                  bottom: BorderSide(color: colores.tertiary, width: 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Evidencia fotográfica',
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 29,
                      color: colores.onPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Captura de fotografías de caracterización',
                    style: GoogleFonts.spaceMono(
                      fontSize: 10,
                      color: colores.onPrimary.withValues(alpha: .85),
                    ),
                  ),
                ],
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '01',
                            style: GoogleFonts.spaceMono(
                              fontSize: 12,
                              color: colores.tertiary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Fotografía',
                              style: GoogleFonts.dmSerifDisplay(
                                fontSize: 24,
                                color: _texto,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Parcela: ${widget.nombreParcela}', style: _detalle),
                      Text(
                        'Germoplasma: ${widget.nombreGermoplasma}',
                        style: _detalle,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Toma una fotografía o elige una imagen de la galería. No necesitas llenar un formulario de observaciones.',
                        style: _detalle,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: colores.surface,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: _borde),
                        ),
                        child: Column(
                          children: [
                            _imagen(
                              alto: MediaQuery.of(context).size.height * 0.32,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _cargandoFoto
                                        ? null
                                        : _tomarFoto,
                                    icon: const Icon(Icons.camera_alt_rounded),
                                    label: Text(
                                      _foto == null
                                          ? 'Tomar foto'
                                          : 'Tomar otra',
                                      style: GoogleFonts.spaceMono(
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _cargandoFoto ? null : _galeria,
                                    icon: const Icon(
                                      Icons.photo_library_rounded,
                                    ),
                                    label: Text(
                                      'Galería',
                                      style: GoogleFonts.spaceMono(
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_cargandoFoto)
                              const Padding(
                                padding: EdgeInsets.only(top: 12),
                                child: LinearProgressIndicator(),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          Text(
                            '02',
                            style: GoogleFonts.spaceMono(
                              fontSize: 12,
                              color: colores.tertiary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Ubicación GPS',
                              style: GoogleFonts.dmSerifDisplay(
                                fontSize: 24,
                                color: _texto,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Ubicación asociada a la fotografía; se puede capturar sin conexión.',
                        style: _detalle,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: colores.surface,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: _borde),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.location_on_outlined, color: _verde),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'COORDENADAS',
                                    style: GoogleFonts.spaceMono(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: _texto,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            Text(
                              _ubicacion == null
                                  ? (_errorUbicacion == null
                                        ? 'Sin ubicación registrada'
                                        : 'GPS no disponible: $_errorUbicacion')
                                  : 'Latitud: ${_ubicacion!.latitude.toStringAsFixed(6)} · Longitud: ${_ubicacion!.longitude.toStringAsFixed(6)}',
                              style: _detalle,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _cargandoGps
                                  ? null
                                  : _actualizarUbicacion,
                              icon: const Icon(Icons.my_location),
                              label: Text(
                                _cargandoGps
                                    ? 'Obteniendo ubicación...'
                                    : 'Actualizar ubicación',
                                style: GoogleFonts.spaceMono(fontSize: 10),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          onPressed: _foto == null || _cargandoFoto
                              ? null
                              : _agregarFotografia,
                          icon: const Icon(Icons.add_photo_alternate_rounded),
                          label: Text(
                            'Agregar a la caracterización',
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _verde,
                            foregroundColor: colores.onPrimary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Después guarda el registro de caracterización. La fotografía quedará vinculada a ese registro y disponible sin conexión.',
                        style: _detalle,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}