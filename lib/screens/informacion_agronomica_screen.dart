import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/models/parcela_model.dart';
import 'package:Agromaiz/models/informacion_agronomica_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/widgets/selector_general_widget.dart';
import 'package:Agromaiz/widgets/barra_navegacion_widget.dart';
import 'package:Agromaiz/repo/infromacion_agronomica_offline_repo.dart';
import 'package:Agromaiz/database/agro_database.dart';

class InformacionAgronomicaScreen extends StatefulWidget {
  final Usuario usuario;
  const InformacionAgronomicaScreen({super.key, required this.usuario});

  @override
  State<InformacionAgronomicaScreen> createState() =>
      _InformacionAgronomicaScreenState();
}

class _InformacionAgronomicaScreenState
    extends State<InformacionAgronomicaScreen> {
  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;
  Color get verde => colores.primary;
  Color get texto => colores.onSurface;
  Color get secundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;
  Color get fondoInput => colores.surfaceContainerHighest;
  Color get verdeSuave => colores.primaryContainer;

  final _api = ApiService();
  final _offline = InformacionAgronomicaOfflineRepo();
  String get _usuarioId => widget.usuario.syncId;
  int _pendientes = 0;
  final _formKey = GlobalKey<FormState>();
  final _valor = TextEditingController();
  final _unidad = TextEditingController();
  final _metodo = TextEditingController();
  final _responsable = TextEditingController();
  final _ciclo = TextEditingController();
  final _filtroCiclo = TextEditingController();
  List<ParcelaModel> _parcelas = [];
  List<Map<String, dynamic>> _etapasFenologicas = [];
  int? _etapaSeleccionadaId;
  bool _cargandoEtapas = false;
  String? _errorEtapas;
  List<InformacionAgronomicaModel> _registros = [];
  String? _parcelaId, _variable, _filtroParcela, _filtroVariable;
  DateTime _fecha = DateTime.now();
  bool _cargando = true, _guardando = false, _consultando = false;
  final Set<String> _registrosProcesando = <String>{};
  int _vista = 0;
  String? _errorParcelas, _errorListado;

  static const variables = <String>[
    'fecha_siembra',
    'ciclo',
    'superficie_sembrada',
    'densidad',
    'sistema_cultivo',
    'practicas_agricolas',
    'fertilizacion',
    'riego',
    'manejo_malezas',
    'manejo_plagas',
    'etapa_fenologica',
    'fecha_estimada_cosecha',
    'rendimiento_observado',
  ];

  @override
  void initState() {
    super.initState();
    _inicializar();
    _cargarEtapasFenologicas();
  }

  @override
  void dispose() {
    for (final c in [
      _valor,
      _unidad,
      _metodo,
      _responsable,
      _ciclo,
      _filtroCiclo,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _cargarEtapasFenologicas() async {
    setState(() {
      _cargandoEtapas = true;
      _errorEtapas = null;
    });
    try {
      final locales = await _offline.etapas();
      if (mounted) setState(() => _etapasFenologicas = locales);
      try {
        final remotas = await _api.obtenerEtapasFenologicas();
        await _offline.guardarEtapas(remotas);
        if (mounted) setState(() => _etapasFenologicas = remotas);
      } catch (e) {
        if (locales.isEmpty && mounted)
          setState(() => _errorEtapas = e.toString());
      }
    } finally {
      if (mounted) setState(() => _cargandoEtapas = false);
    }
  }

  Widget _selectorEtapaFenologica() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SelectorGeneral(
        titulo: 'Etapa fenológica (opcional)',
        valor: _etapaSeleccionadaId?.toString(),
        icono: Icons.spa_outlined,
        permitirLimpiar: true,
        opciones: _etapasFenologicas
            .map(
              (e) => OpcionSelector(e['id'].toString(), e['nombre'].toString()),
            )
            .toList(),
        onChanged: (v) => setState(
          () => _etapaSeleccionadaId = v == null ? null : int.tryParse(v),
        ),
      ),
      if (_cargandoEtapas) const LinearProgressIndicator(),
      if (_errorEtapas != null) ...[
        const SizedBox(height: 8),
        Text(
          'No se pudieron cargar las etapas fenológicas.',
          style: TextStyle(color: colores.error, fontSize: 12),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _cargarEtapasFenologicas,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ),
      ],
    ],
  );

  Future<void> _inicializar() async {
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
      debugPrint('Parcelas locales: $e');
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
        setState(() => _errorParcelas = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
    await _listar();
  }

  Future<void> _listar() async {
    if (_consultando) return;
    setState(() => _consultando = true);
    try {
      final ciclo = _filtroCiclo.text.trim().isEmpty
          ? null
          : _filtroCiclo.text.trim();
      final locales = await _offline.listar(
        _usuarioId,
        parcelaId: _filtroParcela,
        variable: _filtroVariable,
        ciclo: ciclo,
      );
      if (mounted)
        setState(() {
          _registros = locales;
          _errorListado = null;
        });
      try {
        // Cache global para que los filtros locales no borren registros descargados.
        final remotos = await _api.obtenerInformacionAgronomica();
        await _offline.actualizarCache(_usuarioId, remotos);
        final fusion = await _offline.listar(
          _usuarioId,
          parcelaId: _filtroParcela,
          variable: _filtroVariable,
          ciclo: ciclo,
        );
        if (mounted) setState(() => _registros = fusion);
      } catch (e) {
        if (locales.isEmpty && mounted)
          setState(
            () => _errorListado =
                'Sin conexión: se muestran los registros disponibles localmente.',
          );
      }
      _pendientes = await _offline.pendientes(_usuarioId);
    } finally {
      if (mounted) setState(() => _consultando = false);
    }
  }

  Future<void> _sincronizarPendientes() async {
    await _offline.sincronizar(_usuarioId, _api);
    if (mounted) await _listar();
    if (mounted)
      _mensaje(
        _pendientes == 0
            ? 'Registros sincronizados.'
            : 'Quedan $_pendientes cambios pendientes.',
      );
  }

  String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _mensaje(String mensaje, {bool error = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colores.surface,
        elevation: 8,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: error ? colores.error : borde),
        ),
        content: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: error ? colores.errorContainer : verdeSuave,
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
                mensaje,
                style: GoogleFonts.spaceMono(
                  color: texto,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _seleccionarFecha() async {
    final seleccion = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (seleccion != null && mounted) setState(() => _fecha = seleccion);
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _guardando = true);
    try {
      final modelo = InformacionAgronomicaModel(
        parcelaId: _parcelaId!,
        variable: _variable!,
        valor: _valor.text.trim(),
        unidad: _unidad.text.trim().isEmpty ? null : _unidad.text.trim(),
        fecha: _iso(_fecha),
        metodoMedicion: _metodo.text.trim().isEmpty
            ? null
            : _metodo.text.trim(),
        responsable: _responsable.text.trim().isEmpty
            ? null
            : _responsable.text.trim(),
        ciclo: _ciclo.text.trim().isEmpty ? null : _ciclo.text.trim(),
        etapaFenologicaId: _etapaSeleccionadaId,
      );
      await _offline.crear(_usuarioId, modelo);
      if (!mounted) return;
      _valor.clear();
      _unidad.clear();
      _metodo.clear();
      _responsable.clear();
      _ciclo.clear();

      setState(() {
        _variable = null;
        _etapaSeleccionadaId = null;
        _fecha = DateTime.now();
      });
      _mensaje(
        'Registro guardado en el dispositivo. Pendiente de sincronizar.',
      );
      await _listar();
    } catch (e) {
      if (mounted)
        _mensaje(
          'No se pudo registrar la información. Intenta nuevamente.',
          error: true,
        );
      debugPrint('Error creando información agronómica: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  InputDecoration _decoracion(String titulo, {String? pista}) =>
      InputDecoration(
        labelText: titulo,
        hintText: pista,
        filled: true,
        fillColor: fondoInput,
        labelStyle: GoogleFonts.spaceMono(fontSize: 11, color: secundario),
        hintStyle: TextStyle(color: secundario),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: verde, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 15,
        ),
      );

  Widget _campo(
    TextEditingController controller,
    String titulo, {
    String? pista,
    TextInputType? teclado,
    String? Function(String?)? validar,
  }) => TextFormField(
    controller: controller,
    decoration: _decoracion(titulo, pista: pista),
    keyboardType: teclado,
    validator: validar,
  );

  String _nombreParcela(String id) {
    for (final parcela in _parcelas) {
      if (parcela.id?.toString() == id) return parcela.nombre ?? id;
    }
    return id;
  }

  Widget _selectorParcela({
    required String? valor,
    required ValueChanged<String?> cambio,
    bool obligatorio = false,
  }) => SelectorGeneral(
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
    onChanged: cambio,
  );

  Widget _selectorVariable({
    required String? valor,
    required ValueChanged<String?> cambio,
    bool obligatorio = false,
  }) => SelectorGeneral(
    titulo: 'Variable agronómica',
    valor: valor,
    icono: Icons.eco_outlined,
    obligatorio: obligatorio,
    permitirLimpiar: !obligatorio,
    opciones: variables
        .map((v) => OpcionSelector(v, v.replaceAll('_', ' ')))
        .toList(),
    onChanged: cambio,
  );

  TextStyle get _estiloAyuda =>
      GoogleFonts.spaceMono(fontSize: 10.5, height: 1.5, color: secundario);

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

  Widget _tarjetaVisual(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: colores.surface,
      border: Border.all(color: borde),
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
    crossAxisAlignment: CrossAxisAlignment.start,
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
              style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: texto),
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

  Widget _etiquetaEstado(String titulo, {required bool pendiente}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: pendiente ? colores.tertiaryContainer : verdeSuave,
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
          titulo,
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

  Widget _registro() => Form(
    key: _formKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_errorParcelas != null) ...[
          ErrorServidorWidget(
            titulo: 'No se pudieron cargar las parcelas',
            mensaje:
                'Revisa tu conexión y vuelve a intentar. Los datos escritos se conservarán.',
            errorTecnico: _errorParcelas!,
            onReintentar: _inicializar,
          ),
          const SizedBox(height: 20),
        ],
        _seccionVisual(
          numero: '01',
          titulo: 'Identificación del cultivo',
          descripcion:
              'Selecciona la parcela y la variable agronómica que vas a registrar.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _selectorParcela(
                valor: _parcelaId,
                obligatorio: true,
                cambio: (v) => setState(() => _parcelaId = v),
              ),
              const SizedBox(height: 14),
              _selectorVariable(
                valor: _variable,
                obligatorio: true,
                cambio: (v) => setState(() => _variable = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        _seccionVisual(
          numero: '02',
          titulo: 'Dato observado',
          descripcion: 'Captura el valor, su unidad y la fecha de la medición.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _campo(
                _valor,
                'Valor *',
                pista: 'Dato observado o registrado',
                validar: (v) =>
                    v == null || v.trim().isEmpty ? 'Ingresa el valor' : null,
              ),
              const SizedBox(height: 14),
              _campo(_unidad, 'Unidad', pista: 'Ej. ha, plantas/ha, kg/ha'),
              const SizedBox(height: 14),
              Text(
                'FECHA DE REGISTRO',
                style: GoogleFonts.spaceMono(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: secundario,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _seleccionarFecha,
                icon: Icon(Icons.calendar_today_outlined, color: verde),
                label: Text(
                  _iso(_fecha),
                  style: GoogleFonts.spaceMono(fontSize: 12, color: texto),
                ),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  side: BorderSide(color: borde),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        _seccionVisual(
          numero: '03',
          titulo: 'Contexto agronómico',
          descripcion:
              'Agrega información complementaria para interpretar el registro.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _campo(_metodo, 'Método de medición'),
              const SizedBox(height: 14),
              _campo(_responsable, 'Responsable'),
              const SizedBox(height: 14),
              _campo(_ciclo, 'Ciclo', pista: 'Ej. Primavera-Verano 2026'),
              const SizedBox(height: 14),
              _selectorEtapaFenologica(),
            ],
          ),
        ),
        const SizedBox(height: 25),
        _botonPrincipal(
          titulo: _guardando
              ? 'Guardando...'
              : 'Registrar información agronómica',
          icono: Icons.save_outlined,
          cargando: _guardando,
          onPressed: _guardando ? null : _guardar,
        ),
        const SizedBox(height: 13),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_outlined, size: 17, color: secundario),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                'Los datos se guardan primero en el dispositivo, incluso sin internet.',
                textAlign: TextAlign.center,
                style: _estiloAyuda,
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
      ],
    ),
  );

  Widget _listado() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _seccionVisual(
        numero: '01',
        titulo: 'Filtros de consulta',
        descripcion:
            'Busca registros por parcela, variable agronómica o ciclo.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _selectorParcela(
              valor: _filtroParcela,
              cambio: (v) => setState(() => _filtroParcela = v),
            ),
            const SizedBox(height: 13),
            _selectorVariable(
              valor: _filtroVariable,
              cambio: (v) => setState(() => _filtroVariable = v),
            ),
            const SizedBox(height: 13),
            _campo(_filtroCiclo, 'Filtrar por ciclo'),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _consultando ? null : _listar,
                  icon: const Icon(Icons.search),
                  label: Text(
                    'Buscar',
                    style: GoogleFonts.spaceMono(fontSize: 11),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    _filtroCiclo.clear();
                    setState(() {
                      _filtroParcela = null;
                      _filtroVariable = null;
                    });
                    _listar();
                  },
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: Text(
                    'Limpiar filtros',
                    style: GoogleFonts.spaceMono(fontSize: 11),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 25),
      _seccionVisual(
        numero: '02',
        titulo: 'Sincronización',
        descripcion:
            'Consulta los registros almacenados en el dispositivo y envía los pendientes.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: _etiquetaEstado(
                    '$_pendientes pendientes',
                    pendiente: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _etiquetaEstado(
                    '${_registros.length} registros',
                    pendiente: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _botonPrincipal(
              titulo: 'Sincronizar pendientes ($_pendientes)',
              icono: Icons.sync_rounded,
              onPressed: _sincronizarPendientes,
            ),
          ],
        ),
      ),
      const SizedBox(height: 25),
      Row(
        children: [
          Text(
            '03',
            style: GoogleFonts.spaceMono(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colores.tertiary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Registros agronómicos',
              style: GoogleFonts.dmSerifDisplay(fontSize: 24, color: texto),
            ),
          ),
        ],
      ),
      const SizedBox(height: 7),
      Text(
        'Toca un registro para desplegar sus detalles y acciones.',
        style: _estiloAyuda,
      ),
      const SizedBox(height: 13),
      if (_errorListado != null) ...[
        ErrorServidorWidget(
          titulo: 'No se pudo consultar la información',
          mensaje:
              'No fue posible actualizar el listado. Puedes reintentar sin perder los filtros.',
          errorTecnico: _errorListado!,
          onReintentar: _listar,
        ),
        const SizedBox(height: 12),
      ],
      if (_consultando) const LinearProgressIndicator(),
      if (!_consultando && _errorListado == null && _registros.isEmpty)
        _tarjetaVisual(
          Column(
            children: [
              Icon(Icons.agriculture_outlined, size: 34, color: secundario),
              const SizedBox(height: 9),
              Text(
                'Aún no hay registros agronómicos para mostrar.',
                textAlign: TextAlign.center,
                style: _estiloAyuda,
              ),
            ],
          ),
        ),
    ],
  );

  Future<void> _eliminarRegistro(InformacionAgronomicaModel registro) async {
    final id = registro.id;
    if (id == null || id.isEmpty || _registrosProcesando.contains(id)) return;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar registro agronómico'),
        content: Text(
          '¿Deseas eliminar definitivamente el registro de '
          '"${registro.variable.replaceAll('_', ' ')}"? Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado != true || !mounted) return;
    setState(() => _registrosProcesando.add(id));
    try {
      await _offline.eliminar(_usuarioId, id);
      if (!mounted) return;
      _mensaje('Eliminación guardada; se sincronizará cuando haya conexión.');
      await _listar();
    } catch (e) {
      debugPrint('Error eliminando información agronómica: $e');
      if (mounted) _mensaje('No se pudo eliminar: $e', error: true);
    } finally {
      if (mounted) setState(() => _registrosProcesando.remove(id));
    }
  }

  Future<void> _editarRegistro(InformacionAgronomicaModel registro) async {
    final id = registro.id;
    if (id == null || id.isEmpty || _registrosProcesando.contains(id)) return;

    final claveFormulario = GlobalKey<FormState>();
    final valorCtrl = TextEditingController(text: registro.valor);
    final unidadCtrl = TextEditingController(text: registro.unidad ?? '');
    final metodoCtrl = TextEditingController(
      text: registro.metodoMedicion ?? '',
    );
    final responsableCtrl = TextEditingController(
      text: registro.responsable ?? '',
    );
    final cicloCtrl = TextEditingController(text: registro.ciclo ?? '');
    DateTime fechaEdicion = DateTime.tryParse(registro.fecha) ?? DateTime.now();
    int? etapaEdicion = registro.etapaFenologicaId;
    bool guardandoEdicion = false;
    bool guardado = false;
    String? errorEdicion;

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, actualizarDialogo) => AlertDialog(
            title: const Text('Editar información agronómica'),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: claveFormulario,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        registro.variable.replaceAll('_', ' '),
                        style: TextStyle(
                          color: Theme.of(
                            dialogContext,
                          ).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: valorCtrl,
                        decoration: _decoracion('Valor *'),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Ingresa un valor'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: unidadCtrl,
                        decoration: _decoracion('Unidad'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: guardandoEdicion
                            ? null
                            : () async {
                                final fecha = await showDatePicker(
                                  context: dialogContext,
                                  initialDate: fechaEdicion,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );
                                if (fecha != null && dialogContext.mounted) {
                                  actualizarDialogo(() => fechaEdicion = fecha);
                                }
                              },
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text('Fecha: ${_iso(fechaEdicion)}'),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: metodoCtrl,
                        decoration: _decoracion('Método de medición'),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: responsableCtrl,
                        decoration: _decoracion('Responsable'),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: cicloCtrl,
                        decoration: _decoracion('Ciclo'),
                      ),
                      const SizedBox(height: 10),
                      SelectorGeneral(
                        titulo: 'Etapa fenológica (opcional)',
                        valor: etapaEdicion?.toString(),
                        icono: Icons.spa_outlined,
                        permitirLimpiar: true,
                        opciones: _etapasFenologicas
                            .map(
                              (e) => OpcionSelector(
                                e['id'].toString(),
                                e['nombre'].toString(),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => actualizarDialogo(
                          () =>
                              etapaEdicion = v == null ? null : int.tryParse(v),
                        ),
                      ),
                      if (errorEdicion != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          errorEdicion!,
                          style: TextStyle(
                            color: Theme.of(dialogContext).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: guardandoEdicion
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: guardandoEdicion
                    ? null
                    : () async {
                        if (claveFormulario.currentState?.validate() != true)
                          return;
                        actualizarDialogo(() {
                          guardandoEdicion = true;
                          errorEdicion = null;
                        });
                        try {
                          await _offline.actualizar(_usuarioId, id, {
                            'valor': valorCtrl.text.trim(),
                            'unidad': unidadCtrl.text.trim().isEmpty
                                ? null
                                : unidadCtrl.text.trim(),
                            'fecha': _iso(fechaEdicion),
                            'metodo_medicion': metodoCtrl.text.trim().isEmpty
                                ? null
                                : metodoCtrl.text.trim(),
                            'responsable': responsableCtrl.text.trim().isEmpty
                                ? null
                                : responsableCtrl.text.trim(),
                            'ciclo': cicloCtrl.text.trim().isEmpty
                                ? null
                                : cicloCtrl.text.trim(),
                            'etapa_fenologica_id': etapaEdicion,
                          });

                          guardado = true;
                          if (dialogContext.mounted)
                            Navigator.pop(dialogContext);
                        } catch (e) {
                          if (dialogContext.mounted)
                            actualizarDialogo(
                              () => errorEdicion = e.toString(),
                            );
                        } finally {
                          if (!guardado && dialogContext.mounted) {
                            actualizarDialogo(() => guardandoEdicion = false);
                          }
                        }
                      },
                icon: guardandoEdicion
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(
                  guardandoEdicion ? 'Guardando...' : 'Guardar cambios',
                ),
              ),
            ],
          ),
        ),
      );
    } finally {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      valorCtrl.dispose();
      unidadCtrl.dispose();
      metodoCtrl.dispose();
      responsableCtrl.dispose();
      cicloCtrl.dispose();
    }
    if (guardado && mounted) {
      _mensaje('Cambios guardados localmente; pendientes de sincronizar.');
      await _listar();
    }
  }

  String _nombreEtapa(int? id) {
    if (id == null) return 'Sin registrar';
    for (final etapa in _etapasFenologicas) {
      if (etapa['id'].toString() == id.toString()) {
        return etapa['nombre']?.toString() ?? id.toString();
      }
    }
    return id.toString();
  }

  Widget _tituloDetalle(String titulo, {IconData? icono}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        if (icono != null) ...[
          Icon(icono, size: 17, color: verde),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            titulo,
            style: GoogleFonts.spaceMono(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: verde,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _detalle(String titulo, String? valor, {IconData? icono}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icono != null) ...[
          Icon(icono, size: 17, color: secundario),
          const SizedBox(width: 8),
        ],
        Expanded(
          flex: 2,
          child: Text(
            titulo,
            style: GoogleFonts.spaceMono(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: secundario,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Text(
            valor == null || valor.trim().isEmpty ? 'Sin registrar' : valor,
            textAlign: TextAlign.right,
            style: GoogleFonts.spaceMono(fontSize: 9, color: texto),
          ),
        ),
      ],
    ),
  );

  Widget _tarjeta(InformacionAgronomicaModel registro) {
    final pendiente = registro.id?.startsWith('local_') == true;
    final procesando = _registrosProcesando.contains(registro.id);
    final variable = registro.variable.replaceAll('_', ' ');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borde),
      ),
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey(
            registro.id ??
                '${registro.parcelaId}_${registro.variable}_${registro.fecha}',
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
              color: verdeSuave,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(Icons.agriculture_rounded, color: verde),
          ),
          title: Text(
            variable.isEmpty
                ? 'Variable agronómica'
                : '${variable[0].toUpperCase()}${variable.substring(1)}',
            style: GoogleFonts.dmSerifDisplay(fontSize: 18, color: texto),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_nombreParcela(registro.parcelaId)} · ${registro.fecha}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceMono(fontSize: 9, color: secundario),
                ),
                const SizedBox(height: 7),
                _etiquetaEstado(
                  pendiente
                      ? 'Pendiente de sincronizar'
                      : 'Registro disponible',
                  pendiente: pendiente,
                ),
              ],
            ),
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 14),
            _tituloDetalle(
              'Información del registro',
              icono: Icons.description_outlined,
            ),
            _detalle('Variable', variable, icono: Icons.eco_outlined),
            _detalle('Valor', registro.valor, icono: Icons.analytics_outlined),
            _detalle(
              'Unidad',
              registro.unidad,
              icono: Icons.straighten_outlined,
            ),
            _detalle(
              'Fecha',
              registro.fecha,
              icono: Icons.calendar_today_outlined,
            ),
            const SizedBox(height: 8),
            _tituloDetalle('Datos de campo', icono: Icons.grass_outlined),
            _detalle(
              'Parcela',
              _nombreParcela(registro.parcelaId),
              icono: Icons.landscape_outlined,
            ),
            _detalle(
              'Método de medición',
              registro.metodoMedicion,
              icono: Icons.science_outlined,
            ),
            _detalle(
              'Responsable',
              registro.responsable,
              icono: Icons.person_outline,
            ),
            _detalle('Ciclo', registro.ciclo, icono: Icons.autorenew_rounded),
            _detalle(
              'Etapa fenológica',
              _nombreEtapa(registro.etapaFenologicaId),
              icono: Icons.spa_outlined,
            ),
            if (registro.id != null && registro.id!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _tituloDetalle(
                'Estado y acciones',
                icono: Icons.settings_outlined,
              ),
              _detalle(
                'Estado',
                pendiente ? 'Pendiente de sincronizar' : 'Registro disponible',
                icono: pendiente
                    ? Icons.cloud_upload_outlined
                    : Icons.check_circle_outline,
              ),
              _detalle('ID', registro.id, icono: Icons.tag_rounded),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton.icon(
                    onPressed: procesando
                        ? null
                        : () => _editarRegistro(registro),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: procesando
                        ? null
                        : () => _eliminarRegistro(registro),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Eliminar'),
                    style: TextButton.styleFrom(foregroundColor: colores.error),
                  ),
                ],
              ),
              if (procesando) const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
      body: SafeArea(
        child: _cargando
            ? Center(child: CircularProgressIndicator(color: verde))
            : _vista == 0
            ? ListView(
                key: const PageStorageKey<String>('agronomica_registrar'),
                padding: EdgeInsets.zero,
                children: [
                  _cabecera(
                    titulo: 'Nueva información agronómica',
                    descripcion:
                        'Registro y seguimiento de variables del cultivo',
                    etiqueta: 'NUEVO',
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
                        child: _registro(),
                      ),
                    ),
                  ),
                ],
              )
            : RefreshIndicator(
                onRefresh: _listar,
                child: CustomScrollView(
                  key: const PageStorageKey<String>('agronomica_registros'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _cabecera(
                        titulo: 'Registros agronómicos',
                        descripcion:
                            'Consulta, edición y sincronización de datos de campo',
                        etiqueta: 'REGISTROS',
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
                      sliver: SliverToBoxAdapter(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 950),
                            child: _listado(),
                          ),
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 32),
                      sliver: SliverList.builder(
                        itemCount: _registros.length,
                        itemBuilder: (context, i) => Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 950),
                            child: _tarjeta(_registros[i]),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      bottomNavigationBar: BarraNavegacionAgromaiz(
        paginaActual: _vista,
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
          if (_vista == indice) return;
          FocusScope.of(context).unfocus();
          setState(() => _vista = indice);
        },
      ),
    );
  }
}

class ErrorServidorWidget extends StatelessWidget {
  final String titulo;
  final String mensaje;
  final String errorTecnico;
  final VoidCallback? onReintentar;

  const ErrorServidorWidget({
    super.key,
    required this.titulo,
    required this.mensaje,
    required this.errorTecnico,
    this.onReintentar,
  });

  void _mostrarErrorTecnico(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Detalle técnico'),
        content: SingleChildScrollView(
          child: SelectableText(
            errorTecnico,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
        color: Theme.of(context).colorScheme.error.withValues(alpha: .35),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Problema de conexión',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          titulo,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.onErrorContainer,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          mensaje,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(
              context,
            ).colorScheme.onErrorContainer.withValues(alpha: .8),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          children: [
            TextButton.icon(
              onPressed: () => _mostrarErrorTecnico(context),
              icon: const Icon(Icons.code, size: 18),
              label: const Text('Ver error técnico'),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.onErrorContainer,
                padding: EdgeInsets.zero,
              ),
            ),
            if (onReintentar != null)
              TextButton.icon(
                onPressed: onReintentar,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reintentar'),
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(
                    context,
                  ).colorScheme.onErrorContainer,
                  padding: EdgeInsets.zero,
                ),
              ),
          ],
        ),
      ],
    ),
  );
}