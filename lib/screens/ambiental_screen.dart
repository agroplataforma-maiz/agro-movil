import 'dart:async';
import 'package:flutter/material.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/repo/informacion_ambiental_offline_repo.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/parcela_model.dart';
import 'package:Agromaiz/models/informacion_ambiental_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/widgets/selector_general_widget.dart';
import 'package:Agromaiz/widgets/barra_navegacion_widget.dart';

const Map<String, String> _variablesAmbientales = {
  'temperatura': 'Temperatura',
  'precipitacion': 'Precipitación',
  'humedad': 'Humedad',
  'humedad_suelo': 'Humedad del suelo',
  'tipo_suelo': 'Tipo de suelo',
  'ph': 'pH',
  'altitud': 'Altitud',
  'pendiente': 'Pendiente',
  'exposicion': 'Exposición',
  'cobertura': 'Cobertura',
  'condiciones_climaticas': 'Condiciones climáticas',
};

const Map<String, String> _unidadesAmbientales = {
  '°C': 'Grados Celsius (°C)',
  '°F': 'Grados Fahrenheit (°F)',
  'mm': 'Milímetros (mm)',
  'cm': 'Centímetros (cm)',
  '%': 'Porcentaje (%)',
  'm': 'Metros (m)',
  'm s. n. m.': 'Metros sobre el nivel del mar',
  '°': 'Grados (°)',
  'pH': 'Escala pH',
  'hPa': 'Hectopascales (hPa)',
  'km/h': 'Kilómetros por hora (km/h)',
  'm/s': 'Metros por segundo (m/s)',
  'textual': 'Descripción textual',
  'sin_unidad': 'Sin unidad',
};

class _MedicionFormulario {
  String? variable;
  String? unidad;
  final valor = TextEditingController();
  final metodo = TextEditingController();
  final responsable = TextEditingController();

  _MedicionFormulario();

  void dispose() {
    valor.dispose();
    metodo.dispose();
    responsable.dispose();
  }
}

class AmbientalScreen extends StatefulWidget {
  const AmbientalScreen({super.key, required this.usuario});
  final Usuario usuario;

  @override
  State<AmbientalScreen> createState() => _AmbientalScreenState();
}

class _AmbientalScreenState extends State<AmbientalScreen> {
  final _api = ApiService();
  final _offline = InformacionAmbientalOfflineRepo();
  String get _usuarioId => widget.usuario.syncId;
  int _pendientes = 0;
  bool _sincronizando = false;
  final _formKey = GlobalKey<FormState>();
  final _identificadorFuente = TextEditingController();
  final List<_MedicionFormulario> _mediciones = [_MedicionFormulario()];
  List<ParcelaModel> _parcelas = [];
  List<InformacionAmbientalModel> _registros = [];
  String? _parcelaId;
  String _fuente = 'manual';
  DateTime _fecha = DateTime.now();
  int _paginaActual = 0;
  bool _cargandoParcelas = true;
  bool _consultando = false;
  bool _guardando = false;
  String? _errorParcelas;
  String? _errorRegistros;
  String? _filtroParcela;
  String? _filtroFuente;
  DateTime? _filtroFecha;

  @override
  void initState() {
    super.initState();
    _cargarParcelas();
    _consultar();
    unawaited(_sincronizarPendientes(silencioso: true));
  }

  @override
  void dispose() {
    _identificadorFuente.dispose();
    for (final medicion in _mediciones) {
      medicion.dispose();
    }
    super.dispose();
  }

  String _fechaIso(DateTime fecha) =>
      '${fecha.year.toString().padLeft(4, '0')}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  ThemeData get _tema => Theme.of(context);
  ColorScheme get _colores => _tema.colorScheme;
  Color get _verde => _colores.primary;
  Color get _texto => _colores.onSurface;
  Color get _secundario => _colores.onSurfaceVariant;
  Color get _borde => _tema.dividerColor;
  Color get _superficie => _colores.surface;

  TextStyle get _estiloAyuda =>
      GoogleFonts.spaceMono(fontSize: 10, height: 1.5, color: _secundario);

  InputDecoration _decoracion(String titulo, {String? pista, String? ayuda}) =>
      InputDecoration(
        labelText: titulo,
        hintText: pista,
        helperText: ayuda,
        filled: true,
        fillColor: _colores.surfaceContainerHighest,
        labelStyle: GoogleFonts.spaceMono(fontSize: 10.5, color: _secundario),
        hintStyle: GoogleFonts.spaceMono(fontSize: 10, color: _secundario),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _verde, width: 1.5),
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
        color: _verde,
        border: Border(bottom: BorderSide(color: _colores.tertiary, width: 2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 30,
              color: _colores.onPrimary,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            descripcion,
            style: GoogleFonts.spaceMono(
              fontSize: 10,
              height: 1.5,
              color: _colores.onPrimary.withValues(alpha: .85),
            ),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: _colores.tertiaryContainer,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  etiqueta,
                  style: GoogleFonts.spaceMono(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: _colores.onTertiaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                fecha,
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  color: _colores.onPrimary.withValues(alpha: .85),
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
      color: _superficie,
      border: Border.all(color: _borde),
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
              color: _colores.tertiary,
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
      const SizedBox(height: 8),
      Text(descripcion, style: _estiloAyuda),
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
                color: _colores.onPrimary,
              ),
            )
          : Icon(icono, size: 19),
      label: Text(
        titulo,
        textAlign: TextAlign.center,
        style: GoogleFonts.spaceMono(fontSize: 11, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: _verde,
        foregroundColor: _colores.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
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
      fecha == null ? titulo : '$titulo: ${_fechaIso(fecha)}',
      style: GoogleFonts.spaceMono(fontSize: 10),
    ),
    style: OutlinedButton.styleFrom(
      foregroundColor: _texto,
      side: BorderSide(color: _borde),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );

  Widget _selectorFuente({
    required String titulo,
    required String? valor,
    required ValueChanged<String?> onChanged,
    bool permitirLimpiar = false,
  }) => SelectorGeneral(
    titulo: titulo,
    valor: valor,
    icono: Icons.sensors_outlined,
    permitirLimpiar: permitirLimpiar,
    opciones: const [
      OpcionSelector('manual', 'Manual'),
      OpcionSelector('sensor', 'Sensor'),
      OpcionSelector('fuente_externa', 'Fuente externa'),
    ],
    onChanged: onChanged,
  );

  void _mensaje(String mensaje, {bool error = false}) {
    if (!mounted) return;
    final color = error ? const Color(0xFFE58A2B) : const Color(0xFF285D40);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _superficie,
        elevation: 5,
        duration: Duration(seconds: error ? 6 : 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withValues(alpha: .45)),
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
              child: Text(mensaje, style: TextStyle(color: _texto)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _cargarParcelas() async {
    try {
      final db = await AgroDatabase.instance.database;
      final existe = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='parcelas_offline'",
      );
      if (existe.isNotEmpty) {
        final filas = await db.query('parcelas_offline');
        final locales = <ParcelaModel>[];
        for (final fila in filas) {
          try {
            locales.add(ParcelaModel.fromJson(Map<String, dynamic>.from(fila)));
          } catch (_) {}
        }
        if (mounted && locales.isNotEmpty) setState(() => _parcelas = locales);
      }
    } catch (e) {
      debugPrint('Parcelas offline: $e');
    }
    try {
      final parcelas = await _api.obtenerParcelas();
      if (mounted)
        setState(() {
          _parcelas = parcelas;
          _errorParcelas = null;
        });
    } catch (e) {
      if (mounted && _parcelas.isEmpty)
        setState(
          () => _errorParcelas = 'No hay parcelas guardadas en el dispositivo.',
        );
    } finally {
      if (mounted) setState(() => _cargandoParcelas = false);
    }
  }

  Future<void> _consultar() async {
    if (_consultando) return;
    setState(() {
      _consultando = true;
      _errorRegistros = null;
    });
    try {
      final fecha = _filtroFecha == null ? null : _fechaIso(_filtroFecha!);
      final locales = await _offline.listar(
        _usuarioId,
        parcelaId: _filtroParcela,
        fecha: fecha,
        fuenteDatos: _filtroFuente,
      );
      if (mounted) setState(() => _registros = locales);
      try {
        final remotos = await _api.obtenerInformacionAmbiental();
        await _offline.actualizarCache(_usuarioId, remotos);
        final fusion = await _offline.listar(
          _usuarioId,
          parcelaId: _filtroParcela,
          fecha: fecha,
          fuenteDatos: _filtroFuente,
        );
        if (mounted) setState(() => _registros = fusion);
      } catch (e) {
        debugPrint('Consulta ambiental sin conexión: $e');
      }
      _pendientes = await _offline.pendientes(_usuarioId);
    } catch (e) {
      if (mounted) setState(() => _errorRegistros = e.toString());
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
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
      if (!mounted) return;
      if (restantes == 0) {
        if (!silencioso) _mensaje('Información ambiental sincronizada.');
      } else if (!silencioso) {
        _mensaje(
          'Quedan $restantes operaciones pendientes de sincronización.',
          error: true,
        );
      }
    } catch (e) {
      debugPrint('Error de sincronización ambiental: $e');
      try {
        final restantes = await _offline.pendientes(_usuarioId);
        if (mounted) setState(() => _pendientes = restantes);
      } catch (errorConteo) {
        debugPrint('Error contando pendientes ambientales: $errorConteo');
      }
      if (mounted) {
        _mensaje('No se pudo sincronizar: $e', error: true);
      }
    } finally {
      if (mounted) setState(() => _sincronizando = false);
    }
  }

  Future<void> _elegirFecha({bool filtro = false}) async {
    final elegida = await showDatePicker(
      context: context,
      initialDate: filtro ? (_filtroFecha ?? DateTime.now()) : _fecha,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted || elegida == null) return;
    setState(() {
      if (filtro) {
        _filtroFecha = elegida;
      } else {
        _fecha = elegida;
      }
    });
  }

  void _agregarMedicion() =>
      setState(() => _mediciones.add(_MedicionFormulario()));

  void _quitarMedicion(int indice) {
    if (_mediciones.length == 1) return;
    final medicion = _mediciones.removeAt(indice);
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => medicion.dispose());
  }

  Future<void> _guardar() async {
    if (_guardando || !_formKey.currentState!.validate()) return;
    if (_parcelaId == null) {
      _mensaje('Selecciona una parcela.', error: true);
      return;
    }
    for (var i = 0; i < _mediciones.length; i++) {
      if (_mediciones[i].variable == null) {
        _mensaje(
          'Selecciona la variable de la medición ${i + 1}.',
          error: true,
        );
        return;
      }
    }
    if (_fuente == 'sensor' && _identificadorFuente.text.trim().isEmpty) {
      _mensaje(
        'Indica el identificador del sensor antes de guardar.',
        error: true,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _guardando = true);
    try {
      final informacion = InformacionAmbientalModel(
        parcelaId: _parcelaId!,
        fecha: _fechaIso(_fecha),
        fuenteDatos: _fuente,
        identificadorFuente: _identificadorFuente.text.trim().isEmpty
            ? null
            : _identificadorFuente.text.trim(),
        mediciones: _mediciones
            .map(
              (m) => MedicionAmbientalModel(
                variable: m.variable!,
                valor: m.valor.text.trim(),
                unidad: m.unidad == 'sin_unidad' ? null : m.unidad,
                metodoMedicion: m.metodo.text.trim().isEmpty
                    ? null
                    : m.metodo.text.trim(),
                responsable: m.responsable.text.trim().isEmpty
                    ? null
                    : m.responsable.text.trim(),
              ),
            )
            .toList(),
      );
      await _offline.crear(_usuarioId, informacion);
      if (!mounted) return;
      for (final m in _mediciones) {
        m.valor.clear();
        m.metodo.clear();
        m.responsable.clear();
        m.variable = null;
        m.unidad = null;
      }
      setState(() {
        _fecha = DateTime.now();
        _fuente = 'manual';
        _identificadorFuente.clear();
        _paginaActual = 1;
      });
      _mensaje(
        'Registro guardado en el dispositivo. Pendiente de sincronización.',
      );
      await _consultar();
      unawaited(_sincronizarPendientes(silencioso: true));
    } catch (e) {
      if (!mounted) return;
      final detalle = e.toString();
      _mensaje(
        detalle.contains('422')
            ? 'El servidor rechazó algún valor (422). Revisa las variables y los datos capturados.'
            : 'No se pudo registrar la información ambiental: $detalle',
        error: true,
      );
      debugPrint('Error al registrar información ambiental: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  String? _idRegistro(InformacionAmbientalModel registro) {
    final id = registro.id?.trim();
    return id == null || id.isEmpty ? null : id;
  }

  Future<void> _eliminarRegistro(InformacionAmbientalModel registro) async {
    final id = _idRegistro(registro);
    if (id == null) {
      _mensaje(
        'Este registro no tiene identificador para eliminarlo.',
        error: true,
      );
      return;
    }
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar información ambiental'),
        content: const Text(
          '¿Deseas eliminar este registro y sus mediciones? Esta acción no se puede deshacer.',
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
    try {
      await _offline.eliminar(_usuarioId, id);
      if (!mounted) return;
      _mensaje('Eliminación guardada localmente. Pendiente de sincronización.');
      await _consultar();
      unawaited(_sincronizarPendientes(silencioso: true));
    } catch (e) {
      _mensaje('No se pudo eliminar: $e', error: true);
    }
  }

  Future<void> _editarRegistro(InformacionAmbientalModel registro) async {
    final id = _idRegistro(registro);
    if (id == null) {
      _mensaje(
        'Este registro no tiene identificador para actualizarlo.',
        error: true,
      );
      return;
    }
    final formKey = GlobalKey<FormState>();
    DateTime fecha = DateTime.tryParse(registro.fecha) ?? DateTime.now();
    String fuente = registro.fuenteDatos;
    final identificador = TextEditingController(
      text: registro.identificadorFuente ?? '',
    );
    final mediciones = registro.mediciones.map((m) {
      final item = _MedicionFormulario();
      item.variable = m.variable;
      item.unidad = m.unidad;
      item.valor.text = m.valor;
      item.metodo.text = m.metodoMedicion ?? '';
      item.responsable.text = m.responsable ?? '';
      return item;
    }).toList();
    if (mediciones.isEmpty) mediciones.add(_MedicionFormulario());
    bool guardando = false;
    try {
      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, actualizar) => AlertDialog(
            backgroundColor: _superficie,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
            title: Text(
              'Editar información ambiental',
              style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: _texto),
            ),
            content: SizedBox(
              width: 520,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Parcela: ${_nombreParcela(registro.parcelaId)}'),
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
                        label: Text(
                          'Fecha: ${_fechaIso(fecha)}',
                          style: GoogleFonts.spaceMono(fontSize: 10),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _selectorFuente(
                        titulo: 'Fuente de datos',
                        valor:
                            [
                              'manual',
                              'sensor',
                              'fuente_externa',
                            ].contains(fuente)
                            ? fuente
                            : 'manual',
                        onChanged: (v) {
                          if (!guardando && v != null)
                            actualizar(() => fuente = v);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: identificador,
                        decoration: _decoracion(
                          fuente == 'sensor'
                              ? 'Identificador del sensor *'
                              : 'Identificador de fuente (opcional)',
                          ayuda: fuente == 'sensor'
                              ? 'Escribe el identificador real del sensor.'
                              : null,
                        ),
                        validator: (v) =>
                            fuente == 'sensor' &&
                                (v == null || v.trim().isEmpty)
                            ? 'El identificador es obligatorio para sensores'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      for (var i = 0; i < mediciones.length; i++) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Medición ${i + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (mediciones.length > 1)
                              IconButton(
                                onPressed: guardando
                                    ? null
                                    : () {
                                        final item = mediciones.removeAt(i);
                                        actualizar(() {});
                                        WidgetsBinding.instance
                                            .addPostFrameCallback(
                                              (_) => item.dispose(),
                                            );
                                      },
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SelectorGeneral(
                          titulo: 'Variable *',
                          valor: mediciones[i].variable,
                          icono: Icons.thermostat_outlined,
                          opciones: _variablesAmbientales.entries
                              .map((e) => OpcionSelector(e.key, e.value))
                              .toList(),
                          onChanged: (v) =>
                              actualizar(() => mediciones[i].variable = v),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: mediciones[i].valor,
                          decoration: _decoracion('Valor *'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Ingresa el valor'
                              : null,
                        ),
                        const SizedBox(height: 8),
                        SelectorGeneral(
                          titulo: 'Unidad',
                          valor: mediciones[i].unidad,
                          icono: Icons.straighten_outlined,
                          permitirLimpiar: true,
                          opciones: _unidadesAmbientales.entries
                              .map((e) => OpcionSelector(e.key, e.value))
                              .toList(),
                          onChanged: (v) =>
                              actualizar(() => mediciones[i].unidad = v),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: mediciones[i].metodo,
                          decoration: _decoracion('Método de medición'),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: mediciones[i].responsable,
                          decoration: _decoracion('Responsable'),
                        ),
                        const Divider(height: 24),
                      ],
                      OutlinedButton.icon(
                        onPressed: guardando
                            ? null
                            : () => actualizar(
                                () => mediciones.add(_MedicionFormulario()),
                              ),
                        icon: const Icon(Icons.add),
                        label: const Text('Agregar medición'),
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
                        if (formKey.currentState?.validate() != true) return;
                        if (mediciones.any(
                          (m) => m.variable == null || m.variable!.isEmpty,
                        )) {
                          _mensaje(
                            'Selecciona una variable en todas las mediciones.',
                            error: true,
                          );
                          return;
                        }
                        if (fuente == 'sensor' &&
                            identificador.text.trim().isEmpty) {
                          _mensaje(
                            'Indica el identificador del sensor para sincronizar este registro.',
                            error: true,
                          );
                          return;
                        }
                        actualizar(() => guardando = true);
                        try {
                          final cambios = InformacionAmbientalModel(
                            parcelaId: registro.parcelaId,
                            fecha: _fechaIso(fecha),
                            fuenteDatos: fuente,
                            identificadorFuente:
                                identificador.text.trim().isEmpty
                                ? null
                                : identificador.text.trim(),
                            mediciones: mediciones
                                .map(
                                  (m) => MedicionAmbientalModel(
                                    variable: m.variable!,
                                    valor: m.valor.text.trim(),
                                    unidad: m.unidad == 'sin_unidad'
                                        ? null
                                        : m.unidad,
                                    metodoMedicion: m.metodo.text.trim().isEmpty
                                        ? null
                                        : m.metodo.text.trim(),
                                    responsable:
                                        m.responsable.text.trim().isEmpty
                                        ? null
                                        : m.responsable.text.trim(),
                                  ),
                                )
                                .toList(),
                          );
                          await _offline.actualizar(_usuarioId, id, cambios);
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          _mensaje(
                            'Cambios guardados localmente. Pendientes de sincronización.',
                          );
                          await _consultar();
                          unawaited(_sincronizarPendientes(silencioso: true));
                        } catch (e) {
                          _mensaje('No se pudo actualizar: $e', error: true);
                          if (ctx.mounted) actualizar(() => guardando = false);
                        }
                      },
                icon: const Icon(Icons.save_outlined),
                label: Text(guardando ? 'Guardando...' : 'Guardar cambios'),
              ),
            ],
          ),
        ),
      );
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      identificador.dispose();
      for (final item in mediciones) {
        item.dispose();
      }
    }
  }

  String _nombreParcela(String id) {
    for (final p in _parcelas) {
      if (p.id?.toString() == id) return p.nombre ?? id;
    }
    return id;
  }

  Widget _selectorParcela({
    required String? valor,
    required ValueChanged<String?> onChanged,
    bool obligatorio = false,
  }) {
    return SelectorGeneral(
      titulo: 'Parcela',
      valor: valor,
      icono: Icons.landscape_outlined,
      obligatorio: obligatorio,
      permitirLimpiar: !obligatorio,
      opciones: _parcelas
          .where((p) => p.id != null)
          .map(
            (p) => OpcionSelector(p.id.toString(), p.nombre ?? p.id.toString()),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _selectorVariable(_MedicionFormulario m) => SelectorGeneral(
    titulo: 'Variable *',
    valor: m.variable,
    icono: Icons.thermostat_outlined,
    obligatorio: true,
    permitirLimpiar: false,
    opciones: _variablesAmbientales.entries
        .map((e) => OpcionSelector(e.key, e.value))
        .toList(),
    onChanged: (v) => setState(() {
      m.variable = v;
    }),
  );

  Widget _selectorUnidad(_MedicionFormulario m) => SelectorGeneral(
    titulo: 'Unidad (opcional)',
    valor: m.unidad,
    icono: Icons.straighten_outlined,
    permitirLimpiar: true,
    opciones: _unidadesAmbientales.entries
        .map((e) => OpcionSelector(e.key, e.value))
        .toList(),
    onChanged: (v) => setState(() => m.unidad = v),
  );

  Widget _campo(
    TextEditingController controller,
    String titulo, {
    bool requerido = false,
    TextInputType? teclado,
  }) => TextFormField(
    controller: controller,
    keyboardType: teclado,
    style: GoogleFonts.spaceMono(fontSize: 12, color: _texto),
    decoration: _decoracion(titulo),
    validator: requerido
        ? (v) => v == null || v.trim().isEmpty ? 'Campo obligatorio' : null
        : null,
  );

  Widget _tarjetaMedicion(int indice) {
    final m = _mediciones[indice];
    return Container(
      key: ObjectKey(m),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _colores.surfaceContainerHighest.withValues(alpha: .42),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: _borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _colores.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${indice + 1}',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _verde,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Medición ${indice + 1}',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 19,
                    color: _texto,
                  ),
                ),
              ),
              if (_mediciones.length > 1)
                IconButton(
                  tooltip: 'Eliminar medición',
                  onPressed: () => _quitarMedicion(indice),
                  icon: Icon(Icons.delete_outline, color: _colores.error),
                ),
            ],
          ),
          const SizedBox(height: 15),
          _selectorVariable(m),
          const SizedBox(height: 13),
          _campo(m.valor, 'Valor *', requerido: true),
          const SizedBox(height: 13),
          _selectorUnidad(m),
          const SizedBox(height: 13),
          _campo(m.metodo, 'Método de medición'),
          const SizedBox(height: 13),
          _campo(m.responsable, 'Responsable'),
        ],
      ),
    );
  }

  Widget _formulario() => Form(
    key: _formKey,
    child: ListView(
      key: const PageStorageKey<String>('ambiental_registrar'),
      padding: EdgeInsets.zero,
      children: [
        _cabecera(
          titulo: 'Nuevo registro ambiental',
          descripcion:
              'Captura información del entorno y mediciones asociadas a una parcela',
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
                    titulo: 'Parcela y fecha',
                    descripcion:
                        'Identifica el sitio y el día en que se realizaron las mediciones.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_cargandoParcelas) ...[
                          const LinearProgressIndicator(),
                          const SizedBox(height: 12),
                        ],
                        if (_errorParcelas != null) ...[
                          Text(
                            'No se pudieron cargar las parcelas.',
                            style: TextStyle(color: _colores.error),
                          ),
                          TextButton.icon(
                            onPressed: _cargarParcelas,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reintentar'),
                          ),
                          const SizedBox(height: 10),
                        ],
                        _selectorParcela(
                          valor: _parcelaId,
                          obligatorio: true,
                          onChanged: (v) => setState(() => _parcelaId = v),
                        ),
                        const SizedBox(height: 14),
                        _fechaVisual(
                          titulo: 'Fecha de medición',
                          fecha: _fecha,
                          onPressed: _elegirFecha,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _seccionVisual(
                    numero: '02',
                    titulo: 'Origen de los datos',
                    descripcion:
                        'Indica si los datos se capturaron manualmente o proceden de otra fuente.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _selectorFuente(
                          titulo: 'Fuente de datos',
                          valor: _fuente,
                          onChanged: (v) =>
                              setState(() => _fuente = v ?? 'manual'),
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _identificadorFuente,
                          style: GoogleFonts.spaceMono(
                            fontSize: 12,
                            color: _texto,
                          ),
                          decoration: _decoracion(
                            _fuente == 'sensor'
                                ? 'Identificador del sensor *'
                                : 'Identificador de fuente (opcional)',
                            ayuda: _fuente == 'sensor'
                                ? 'Escribe el identificador real del sensor.'
                                : null,
                          ),
                          validator: (v) =>
                              _fuente == 'sensor' &&
                                  (v == null || v.trim().isEmpty)
                              ? 'El identificador es obligatorio para sensores'
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _seccionVisual(
                    numero: '03',
                    titulo: 'Mediciones ambientales',
                    descripcion:
                        'Añade una o varias variables con su valor, unidad y responsable.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < _mediciones.length; i++)
                          _tarjetaMedicion(i),
                        OutlinedButton.icon(
                          onPressed: _agregarMedicion,
                          icon: const Icon(Icons.add_circle_outline),
                          label: Text(
                            'Agregar otra medición',
                            style: GoogleFonts.spaceMono(fontSize: 10.5),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _verde,
                            side: BorderSide(color: _borde),
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  _botonPrincipal(
                    titulo: _guardando
                        ? 'Guardando...'
                        : 'Registrar información ambiental',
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

  Widget _datoRegistro(String etiqueta, String valor, {IconData? icono}) {
    final colores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 17, color: colores.onSurfaceVariant),
            const SizedBox(width: 8),
          ],
          Expanded(
            flex: 2,
            child: Text(
              etiqueta,
              style: GoogleFonts.spaceMono(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: colores.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              valor.isEmpty ? 'Sin registrar' : valor,
              textAlign: TextAlign.right,
              style: GoogleFonts.spaceMono(
                fontSize: 9.5,
                color: colores.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _medicionDetalle(MedicionAmbientalModel medicion, int indice) {
    final colores = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colores.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 29,
                height: 29,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colores.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${indice + 1}',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colores.primary,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _variablesAmbientales[medicion.variable] ?? medicion.variable,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colores.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _datoRegistro(
            'Valor',
            medicion.valor,
            icono: Icons.analytics_outlined,
          ),
          _datoRegistro(
            'Unidad',
            medicion.unidad ?? 'Sin unidad',
            icono: Icons.straighten_outlined,
          ),
          if (medicion.metodoMedicion?.isNotEmpty == true)
            _datoRegistro(
              'Método',
              medicion.metodoMedicion!,
              icono: Icons.science_outlined,
            ),
          if (medicion.responsable?.isNotEmpty == true)
            _datoRegistro(
              'Responsable',
              medicion.responsable!,
              icono: Icons.person_outline,
            ),
        ],
      ),
    );
  }

  Widget _tarjetaRegistro(InformacionAmbientalModel registro) {
    final colores = Theme.of(context).colorScheme;
    final pendiente = _idRegistro(registro)?.startsWith('local_') == true;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(
            _idRegistro(registro) ??
                '${registro.parcelaId}_${registro.fecha}_${registro.fuenteDatos}',
          ),
          tilePadding: const EdgeInsets.fromLTRB(14, 6, 12, 6),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colores.primaryContainer,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.eco_outlined, color: colores.primary),
          ),
          title: Text(
            _nombreParcela(registro.parcelaId),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 18,
              color: colores.onSurface,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              '${registro.fecha} · ${registro.mediciones.length} medición(es)'
              '${pendiente ? ' · Pendiente' : ''}',
              style: GoogleFonts.spaceMono(
                fontSize: 8.5,
                color: colores.onSurfaceVariant,
              ),
            ),
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Información del registro',
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: colores.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            _datoRegistro(
              'Parcela',
              _nombreParcela(registro.parcelaId),
              icono: Icons.landscape_outlined,
            ),
            _datoRegistro(
              'Fecha',
              registro.fecha,
              icono: Icons.calendar_today_outlined,
            ),
            _datoRegistro(
              'Fuente de datos',
              registro.fuenteDatos,
              icono: Icons.sensors_outlined,
            ),
            if (registro.identificadorFuente?.isNotEmpty == true)
              _datoRegistro(
                'Identificador',
                registro.identificadorFuente!,
                icono: Icons.tag_outlined,
              ),
            if (pendiente) ...[
              const SizedBox(height: 5),
              Row(
                children: [
                  Icon(
                    Icons.sync_problem_outlined,
                    size: 17,
                    color: colores.primary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Pendiente de sincronización',
                      style: GoogleFonts.spaceMono(
                        fontSize: 9,
                        color: colores.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  'Mediciones',
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colores.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colores.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${registro.mediciones.length}',
                    style: GoogleFonts.spaceMono(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: colores.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < registro.mediciones.length; i++)
              _medicionDetalle(registro.mediciones[i], i),
            if (_idRegistro(registro) != null) ...[
              const SizedBox(height: 5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => _editarRegistro(registro),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: () => _eliminarRegistro(registro),
                    icon: const Icon(Icons.delete_outline),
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

  Widget _listado() => RefreshIndicator(
    onRefresh: _consultar,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1050),
        child: ListView(
          key: const PageStorageKey<String>('lista_ambiental'),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            _cabecera(
              titulo: 'Registros ambientales',
              descripcion:
                  'Consulta mediciones capturadas, aplica filtros y sincroniza los pendientes',
              etiqueta: 'REGISTROS',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _seccionVisual(
                    numero: '01',
                    titulo: 'Filtros de consulta',
                    descripcion:
                        'Localiza los registros por parcela, fuente o fecha de medición.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _selectorParcela(
                          valor: _filtroParcela,
                          onChanged: (v) => setState(() => _filtroParcela = v),
                        ),
                        const SizedBox(height: 13),
                        _selectorFuente(
                          titulo: 'Filtrar por fuente',
                          valor: _filtroFuente,
                          permitirLimpiar: true,
                          onChanged: (v) => setState(() => _filtroFuente = v),
                        ),
                        const SizedBox(height: 13),
                        _fechaVisual(
                          titulo: 'Filtrar por fecha',
                          fecha: _filtroFecha,
                          onPressed: () => _elegirFecha(filtro: true),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 7,
                          children: [
                            FilledButton.icon(
                              onPressed: _consultando ? null : _consultar,
                              icon: const Icon(Icons.search),
                              label: const Text('Buscar'),
                            ),
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _filtroParcela = null;
                                  _filtroFuente = null;
                                  _filtroFecha = null;
                                });
                                _consultar();
                              },
                              icon: const Icon(Icons.filter_alt_off_outlined),
                              label: const Text('Limpiar filtros'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '02  Mediciones registradas',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 23,
                            color: _texto,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Los detalles de cada registro se despliegan al seleccionarlo.',
                    style: _estiloAyuda,
                  ),
                  const SizedBox(height: 14),
                  _tarjetaVisual(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.cloud_upload_outlined, color: _verde),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Pendientes de sincronización: $_pendientes',
                                style: GoogleFonts.spaceMono(
                                  fontSize: 10,
                                  color: _texto,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _sincronizando
                              ? null
                              : _sincronizarPendientes,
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
                            _sincronizando
                                ? 'Sincronizando...'
                                : 'Sincronizar pendientes ($_pendientes)',
                            style: GoogleFonts.spaceMono(fontSize: 10),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _verde,
                            side: BorderSide(color: _borde),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_consultando) ...[
                    const SizedBox(height: 14),
                    const LinearProgressIndicator(),
                  ],
                  if (_errorRegistros != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'No se pudieron consultar los registros: $_errorRegistros',
                      style: TextStyle(color: _colores.error),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (!_consultando && _registros.isEmpty)
                    _tarjetaVisual(
                      Column(
                        children: [
                          Icon(
                            Icons.eco_outlined,
                            size: 32,
                            color: _secundario,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Aun no hay registros ambientales para mostrar.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.spaceMono(
                              fontSize: 10,
                              color: _secundario,
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final registro in _registros) _tarjetaRegistro(registro),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        'Informacion ambiental',
        style: GoogleFonts.dmSerifDisplay(fontSize: 22),
      ),
    ),
    body: SafeArea(
      child: IndexedStack(
        index: _paginaActual,
        children: [_formulario(), _listado()],
      ),
    ),
    bottomNavigationBar: BarraNavegacionAgromaiz(
      paginaActual: _paginaActual,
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
        setState(() => _paginaActual = indice);
      },
    ),
  );
}