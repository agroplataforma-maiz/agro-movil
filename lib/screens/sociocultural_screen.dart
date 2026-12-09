import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/comunidad_model.dart';
import '../models/tipo_comunidad_model.dart';
import '../database/agro_database.dart';
import '../repo/comunidad_pendiente_repo.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/api_service.dart';
import '../widgets/selector_general_widget.dart';

class SocioculturalScreen extends StatefulWidget {
  const SocioculturalScreen({super.key});

  @override
  State<SocioculturalScreen> createState() => _SocioculturalScreenState();
}

class _SocioculturalScreenState extends State<SocioculturalScreen>
    with AutomaticKeepAliveClientMixin<SocioculturalScreen> {
  final ApiService _api = ApiService();
  final ScrollController _scroll = ScrollController();
  static const _etapas = [
    'Productor',
    'Territorio',
    'Prácticas',
    'Saberes',
    'Economía',
  ];
  static const _iconos = [
    Icons.person_outline,
    Icons.place_outlined,
    Icons.agriculture_outlined,
    Icons.menu_book_outlined,
    Icons.payments_outlined,
  ];
  static const _dorado = Color(0xFFD4A73A);
  static const _verde = Color(0xFF356B4F);

  List<Map<String, dynamic>> _productores = [];
  List<Map<String, dynamic>> _tecnicos = [];
  String? _productorId;
  String? _tecnicoId;
  DateTime? _fechaEntrevista;
  bool? _consentimientoInformado;
  bool _cargando = true;
  String? _errorCarga;
  int _etapa = 0;
  final _comunidadRepo = ComunidadPendienteRepo();
  final nombreController = TextEditingController();
  final nombreLenguaController = TextEditingController();
  final poblacionController = TextEditingController();
  final localidadesController = TextEditingController();
  final fuenteController = TextEditingController(text: 'INEGI 2020');
  List<MunicipioModel> municipios = [];
  List<String> tiposComunidad = [];
  MunicipioModel? municipioSeleccionado;
  String? tipoComunidadSeleccionado;
  bool presenciaMaizNativo = false;
  bool presenciaHistoricaMaiz = false;
  int diversidadEcologicaScore = 1;
  int riquezaCulturalScore = 1;
  String prioridadMuestreo = 'media';
  LatLng? ubicacionSeleccionada;
  static const centroInicial = LatLng(21.95, -99.00);
  bool _cargandoTerritorio = false;
  String? _errorTerritorio;
  bool _territorioVisitado = false;
  bool _guardandoComunidadFinal = false;
  String? _idComunidadLocal;
  bool _comunidadEncolada = false;
  bool get guardando => _guardandoComunidadFinal;
  Color get verdeCultivo => _acento;
  Color get fondoInput => _colores.surfaceContainerHighest;
  Color get verdeSuave => _colores.primaryContainer;
  Color get borde => _borde;
  Color get textoPrincipal => _tinta;
  Color get textoSecundario => _muted;
  ColorScheme get colores => _colores;
  bool _enteroValido(TextEditingController c) =>
      (int.tryParse(c.text.trim()) ?? -1) >= 0;
  int get _territorioCompletados => [
    nombreController.text.trim().isNotEmpty,
    tipoComunidadSeleccionado != null,
    municipioSeleccionado != null,
    _enteroValido(poblacionController),
    _enteroValido(localidadesController),
    ubicacionSeleccionada != null,
  ].where((v) => v).length;
  int _avance(int i) => i == 0
      ? _completados
      : i == 1
      ? _territorioCompletados
      : 0;
  int _total(int i) => i == 0
      ? 4
      : i == 1
      ? 6
      : 0;
  bool _completa(int i) => _total(i) > 0 && _avance(i) == _total(i);
  int get _camposCapturados => _completados + _territorioCompletados;
  bool get _puedeTerritorio =>
      _completados == 4 && _consentimientoInformado == true;

  @override
  bool get wantKeepAlive => true;
  ColorScheme get _colores => Theme.of(context).colorScheme;
  Color get _borde => Theme.of(context).dividerColor;
  Color get _tinta => _colores.onSurface;
  Color get _muted => _colores.onSurfaceVariant;
  Color get _acento => _colores.primary;
  int get _completados => [
    _productorId != null,
    _tecnicoId != null,
    _fechaEntrevista != null,
    _consentimientoInformado != null,
  ].where((v) => v).length;

  @override
  void initState() {
    super.initState();
    _cargarCatalogos();
  }

  @override
  void dispose() {
    for (final c in [
      nombreController,
      nombreLenguaController,
      poblacionController,
      localidadesController,
      fuenteController,
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  String _valor(Map<String, dynamic> item, List<String> claves) {
    for (final clave in claves) {
      final v = item[clave];
      if (v != null &&
          v.toString().trim().isNotEmpty &&
          v.toString() != 'null') {
        return v.toString().trim();
      }
    }
    return '';
  }

  String _nombre(Map<String, dynamic> item) {
    final completo = _valor(item, ['nombre_completo']);
    if (completo.isNotEmpty) return completo;
    final apellidos = _valor(item, ['apellidos']);
    final nombre = [
      _valor(item, ['nombres', 'nombre']),
      apellidos.isNotEmpty ? apellidos : _valor(item, ['apellido_paterno']),
      if (apellidos.isEmpty) _valor(item, ['apellido_materno']),
    ].where((v) => v.isNotEmpty).join(' ');
    if (nombre.isNotEmpty) return nombre;
    final usuario = _valor(item, ['username', 'nombre_usuario']);
    return usuario.isEmpty ? 'Sin nombre' : usuario;
  }

  String _idProductor(Map<String, dynamic> p) =>
      _valor(p, ['id', 'productor_id']);
  String _idTecnico(Map<String, dynamic> t) =>
      _valor(t, ['id', 'tecnico_campo_id']);

  List<Map<String, dynamic>> _lista(dynamic respuesta) {
    dynamic datos = respuesta;
    for (var i = 0; i < 3 && datos is Map; i++) {
      final mapa = datos;
      datos =
          mapa['results'] ??
          mapa['data'] ??
          mapa['items'] ??
          mapa['productores'] ??
          mapa['tecnicos'];
    }
    if (datos is! List)
      throw const FormatException('Respuesta de catálogo inválida.');
    return datos
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<Map<String, dynamic>> _ordenar(
    List<Map<String, dynamic>> lista,
    String Function(Map<String, dynamic>) id,
  ) {
    final unicos = <String, Map<String, dynamic>>{};
    for (final item in lista) {
      final clave = id(item);
      if (clave.isNotEmpty) unicos[clave] = item;
    }
    return unicos.values.toList()..sort(
      (a, b) => _nombre(a).toLowerCase().compareTo(_nombre(b).toLowerCase()),
    );
  }

  Future<void> _cargarCatalogos() async {
    setState(() {
      _cargando = true;
      _errorCarga = null;
    });
    try {
      final resultados = await Future.wait<dynamic>([
        _api.obtenerProductores(),
        _api.obtenerTecnicos(),
      ]).timeout(const Duration(seconds: 25));
      final productores = _ordenar(_lista(resultados[0]), _idProductor);
      final tecnicos = _ordenar(_lista(resultados[1]), _idTecnico);
      if (!mounted) return;
      setState(() {
        _productores = productores;
        _tecnicos = tecnicos;
        if (!productores.any((p) => _idProductor(p) == _productorId))
          _productorId = null;
        if (!tecnicos.any((t) => _idTecnico(t) == _tecnicoId))
          _tecnicoId = null;
        if (!_puedeTerritorio) _etapa = 0;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _errorCarga =
            'No se pudieron cargar los catálogos. Revisa tu conexión y permisos.',
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted)
          _mensaje(
            _errorCarga ?? 'No se pudieron cargar los catálogos.',
            error: true,
          );
      });
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Map<String, dynamic>? _buscar(
    List<Map<String, dynamic>> lista,
    String? id,
    String Function(Map<String, dynamic>) clave,
  ) {
    for (final item in lista) {
      if (clave(item) == id) return item;
    }
    return null;
  }

  Map<String, dynamic>? get _productor =>
      _buscar(_productores, _productorId, _idProductor);
  Map<String, dynamic>? get _tecnico =>
      _buscar(_tecnicos, _tecnicoId, _idTecnico);

  String _fechaApi(DateTime f) =>
      '${f.year.toString().padLeft(4, '0')}-'
      '${f.month.toString().padLeft(2, '0')}-${f.day.toString().padLeft(2, '0')}';
  String get _fechaVisible {
    final f = _fechaEntrevista;
    return f == null
        ? 'dd/mm/aaaa'
        : '${f.day.toString().padLeft(2, '0')}/'
              '${f.month.toString().padLeft(2, '0')}/${f.year}';
  }

  // Borrador interno. Las claves definitivas se adaptaran al endpoint final.
  // Se conservan ambos identificadores del tecnico hasta conocer el contrato.
  Map<String, dynamic> get _datosEtapaProductor => {
    'productor_id': _productorId,
    'tecnico_id': _tecnicoId,
    'tecnico_user_id': _tecnico == null ? null : _tecnico!['user_id'],
    'fecha_entrevista': _fechaEntrevista == null
        ? null
        : _fechaApi(_fechaEntrevista!),
    'consentimiento_informado': _consentimientoInformado,
  };

  Future<void> _elegirFecha() async {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaEntrevista ?? hoy,
      firstDate: DateTime(1900),
      lastDate: hoy,
      helpText: 'Fecha de la entrevista',
    );
    if (mounted && fecha != null) setState(() => _fechaEntrevista = fecha);
  }

  void _mensaje(String mensaje, {bool error = false}) {
    if (!mounted) return;
    final color = error ? const Color(0xFFE58A2B) : const Color(0xFF285D40);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: _colores.surface,
        elevation: 5,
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
              child: Text(mensaje, style: TextStyle(color: _tinta)),
            ),
          ],
        ),
      ),
    );
  }

  void _irEtapa(int etapa) {
    FocusScope.of(context).unfocus();
    setState(() => _etapa = etapa);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _siguiente() {
    if (_productorId == null) {
      _mensaje('Selecciona un productor.', error: true);
      return;
    }
    if (_tecnicoId == null) {
      _mensaje('Selecciona al técnico responsable.', error: true);
      return;
    }
    if (_fechaEntrevista == null) {
      _mensaje('Selecciona la fecha de la entrevista.', error: true);
      return;
    }
    if (_consentimientoInformado == null) {
      _mensaje('Indica el consentimiento informado.', error: true);
      return;
    }
    if (_consentimientoInformado != true) {
      _mensaje(
        'No se puede continuar la entrevista sin autorización.',
        error: true,
      );
      return;
    }
    _irEtapa(1);
    if (!_territorioVisitado) _cargarTerritorio();
    _mensaje('Primera etapa completada. Datos conservados en el formulario.');
  }

  TextStyle _mono({double size = 11, Color? color, bool bold = false}) =>
      GoogleFonts.spaceMono(
        fontSize: size,
        color: color ?? _tinta,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      );
  TextStyle _serif(double size, {Color? color}) =>
      GoogleFonts.dmSerifDisplay(fontSize: size, color: color ?? _tinta);

  Widget _tarjeta(
    Widget child, {
    EdgeInsets padding = const EdgeInsets.all(18),
  }) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: _colores.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _borde),
    ),
    child: child,
  );

  Widget _encabezado() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(
        colors: [Color(0xFF254B38), Color(0xFF356B4F)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'SOCIOCULTURAL · REGISTRO DE CAMPO',
                style: _mono(size: 10, color: _dorado, bold: true),
              ),
            ),
            IconButton(
              onPressed: _cargando ? null : _cargarCatalogos,
              tooltip: 'Actualizar catálogos',
              icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
          ],
        ),
        Text.rich(
          TextSpan(
            style: _serif(30, color: Colors.white),
            children: const [
              TextSpan(text: 'Registro '),
              TextSpan(
                text: 'Sociocultural',
                style: TextStyle(color: _dorado),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Documenta prácticas, saberes, territorio y economía local del maíz.',
          style: _mono(size: 11, color: Colors.white70),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white24),
          ),
          child: Row(
            children: [
              Expanded(child: _metrica('${_etapa + 1}/5', 'ETAPA')),
              Expanded(
                child: _metrica('${_productores.length}', 'PRODUCTORES'),
              ),
              Expanded(child: _metrica('$_camposCapturados/10', 'REQUERIDOS')),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _metrica(String valor, String etiqueta) => Column(
    children: [
      Text(valor, style: _serif(25, color: _dorado)),
      Text(
        etiqueta,
        textAlign: TextAlign.center,
        style: _mono(size: 8, color: Colors.white70),
      ),
    ],
  );

  Widget _pasos() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (var i = 0; i < _etapas.length; i++)
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: i == 0
                ? () => _irEtapa(0)
                : i == 1 &&
                      _puedeTerritorio &&
                      !_cargando &&
                      _errorCarga == null
                ? _siguiente
                : i == 2 &&
                      _puedeTerritorio &&
                      _completa(1) &&
                      !_cargandoTerritorio &&
                      !_cargando &&
                      _errorCarga == null
                ? _siguienteTerritorio
                : null,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == 0 ? Colors.transparent : _borde,
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _etapa
                            ? _dorado
                            : _completa(i)
                            ? _acento
                            : _colores.surface,
                        border: Border.all(
                          color: i == _etapa ? _dorado : _borde,
                        ),
                      ),
                      child: Center(
                        child: _completa(i) && i != _etapa
                            ? Icon(
                                Icons.check,
                                size: 18,
                                color: _colores.onPrimary,
                              )
                            : Text(
                                '${i + 1}',
                                style: _mono(
                                  bold: true,
                                  color: i == _etapa
                                      ? const Color(0xFF26332C)
                                      : _muted,
                                ),
                              ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 2,
                        color: i == 4 ? Colors.transparent : _borde,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Icon(
                  _iconos[i],
                  size: 17,
                  color: i == _etapa ? _acento : _muted,
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _etapas[i],
                    style: _mono(
                      size: 10,
                      bold: i == _etapa,
                      color: i == _etapa ? _tinta : _muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _progreso() => Column(
    children: [
      Row(
        children: [
          Icon(_iconos[_etapa], size: 18, color: _acento),
          const SizedBox(width: 7),
          Expanded(child: Text(_etapas[_etapa], style: _mono(bold: true))),
          Text(
            '${_avance(_etapa)} / ${_total(_etapa)} · ${(_avance(_etapa) * 100 / _total(_etapa)).round()}%',
            style: _mono(color: _muted),
          ),
        ],
      ),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: LinearProgressIndicator(
          value: _avance(_etapa) / _total(_etapa),
          minHeight: 7,
          color: _dorado,
          backgroundColor: _colores.surfaceContainerHighest,
        ),
      ),
    ],
  );

  Widget _etiqueta(String texto) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Text(texto, style: _mono(size: 11, color: _acento, bold: true)),
  );

  Widget _selector({
    required String titulo,
    required String? valor,
    required List<Map<String, dynamic>> lista,
    required String Function(Map<String, dynamic>) id,
    required IconData icono,
    required ValueChanged<String?> onChanged,
  }) => SelectorGeneral(
    key: ValueKey(titulo),
    titulo: titulo,
    valor: valor,
    icono: icono,
    obligatorio: true,
    permitirLimpiar: true,
    opciones: lista.map((e) => OpcionSelector(id(e), _nombre(e))).toList(),
    onChanged: onChanged,
  );

  Widget _opcionConsentimiento(bool valor, String texto, IconData icono) {
    final activo = _consentimientoInformado == valor;
    final color = valor ? _acento : _colores.error;
    return Expanded(
      child: Semantics(
        selected: activo,
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _consentimientoInformado = valor),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: activo ? color.withValues(alpha: .12) : _colores.surface,
              border: Border.all(
                color: activo ? color : _borde,
                width: activo ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  activo ? Icons.radio_button_checked : icono,
                  color: activo ? color : _muted,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    texto,
                    textAlign: TextAlign.center,
                    style: _mono(
                      size: 11,
                      bold: activo,
                      color: activo ? color : _tinta,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _formulario() => _tarjeta(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.person_outline_rounded, color: _acento),
            const SizedBox(width: 9),
            Expanded(child: Text('Productor', style: _serif(23))),
            Text('1 DE 5', style: _mono(color: _muted)),
          ],
        ),
        const Divider(height: 30),
        Text(
          'DATOS DEL PRODUCTOR ENTREVISTADO',
          style: _mono(color: _acento, bold: true),
        ),
        const SizedBox(height: 20),
        if (_cargando)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else ...[
          if (_errorCarga != null) ...[
            Text(_errorCarga!, style: _mono(color: _colores.error)),
            TextButton.icon(
              onPressed: _cargarCatalogos,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
          _selector(
            titulo: 'Productor',
            valor: _productorId,
            lista: _productores,
            id: _idProductor,
            icono: Icons.person_search_outlined,
            onChanged: (v) => setState(() => _productorId = v),
          ),
          if (_productores.isEmpty)
            Text(
              'No hay productores disponibles.',
              style: _mono(color: _muted),
            ),
          const SizedBox(height: 18),
          _selector(
            titulo: 'Entrevistador / técnico responsable',
            valor: _tecnicoId,
            lista: _tecnicos,
            id: _idTecnico,
            icono: Icons.badge_outlined,
            onChanged: (v) => setState(() => _tecnicoId = v),
          ),
          if (_tecnicos.isEmpty)
            Text('No hay técnicos disponibles.', style: _mono(color: _muted)),
        ],
        const SizedBox(height: 20),
        _etiqueta('FECHA DE LA ENTREVISTA'),
        InkWell(
          onTap: _elegirFecha,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              border: Border.all(color: _borde),
              borderRadius: BorderRadius.circular(13),
              color: _colores.surfaceContainerHighest.withValues(alpha: .35),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _fechaVisible,
                    style: _mono(
                      color: _fechaEntrevista == null ? _muted : _tinta,
                    ),
                  ),
                ),
                Icon(Icons.calendar_today_outlined, color: _acento, size: 20),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        _etiqueta('CONSENTIMIENTO INFORMADO'),
        Row(
          children: [
            _opcionConsentimiento(
              true,
              'Sí, autorizo',
              Icons.check_circle_outline,
            ),
            const SizedBox(width: 10),
            _opcionConsentimiento(false, 'No autorizo', Icons.cancel_outlined),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Registra la respuesta del productor sobre la entrevista. No modifica sus permisos de publicación.',
          style: _mono(size: 10, color: _muted),
        ),
        const Divider(height: 32),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            onPressed: _cargando || _errorCarga != null ? null : _siguiente,
            style: FilledButton.styleFrom(
              backgroundColor: _verde,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text(
              'SIGUIENTE · TERRITORIO',
              style: _mono(color: Colors.white, bold: true),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _dato(String titulo, String? valor, IconData icono) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: valor == null ? _muted : _acento, size: 19),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: _mono(size: 9, color: _muted)),
              const SizedBox(height: 3),
              Text(
                valor ?? 'Pendiente',
                style: _mono(size: 11, bold: valor != null),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _resumen() => _tarjeta(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.assignment_outlined, color: _acento),
            const SizedBox(width: 9),
            Expanded(child: Text('Resumen', style: _serif(22))),
            Text(
              '$_camposCapturados/10',
              style: _mono(color: _acento, bold: true),
            ),
          ],
        ),
        Text(
          'Vista previa · campos requeridos de etapas 1 y 2',
          style: _mono(size: 10, color: _muted),
        ),
        const Divider(height: 24),
        _dato(
          'PRODUCTOR',
          _productor == null ? null : _nombre(_productor!),
          Icons.person_outline,
        ),
        _dato(
          'TÉCNICO RESPONSABLE',
          _tecnico == null ? null : _nombre(_tecnico!),
          Icons.badge_outlined,
        ),
        _dato(
          'FECHA',
          _fechaEntrevista == null ? null : _fechaVisible,
          Icons.event_outlined,
        ),
        _dato(
          'CONSENTIMIENTO',
          _consentimientoInformado == null
              ? null
              : _consentimientoInformado!
              ? 'Sí, autorizo'
              : 'No autorizo',
          Icons.verified_user_outlined,
        ),
        const Divider(height: 24),
        _dato('MUNICIPIO', municipioSeleccionado?.nombre, Icons.place_outlined),
        _dato(
          'COMUNIDAD',
          nombreController.text.trim().isEmpty
              ? null
              : nombreController.text.trim(),
          Icons.groups_outlined,
        ),
        _dato('TIPO', tipoComunidadSeleccionado, Icons.category_outlined),
        _dato(
          'UBICACIÓN',
          ubicacionSeleccionada == null
              ? null
              : '${ubicacionSeleccionada!.latitude.toStringAsFixed(5)}, ${ubicacionSeleccionada!.longitude.toStringAsFixed(5)}',
          Icons.map_outlined,
        ),
        const Divider(height: 24),
        Text('Avance por etapas', style: _mono(bold: true)),
        const SizedBox(height: 8),
        for (var i = 0; i < _etapas.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Icon(_iconos[i], size: 17, color: _muted),
                const SizedBox(width: 9),
                Expanded(child: Text(_etapas[i], style: _mono())),
                Text(
                  _total(i) == 0
                      ? 'Pendiente'
                      : '${(_avance(i) * 100 / _total(i)).round()}%',
                  style: _mono(size: 10, color: _muted),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text('Sin enviar al servidor', style: _mono(size: 10, color: _muted)),
      ],
    ),
  );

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
      onChanged: (_) => setState(() {}),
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

  Future<void> _cargarTerritorio() async {
    if (_cargandoTerritorio) return;
    setState(() {
      _cargandoTerritorio = true;
      _errorTerritorio = null;
    });
    // Los catálogos locales son los mismos de ComunidadesScreen.
    try {
      final db = await AgroDatabase.instance.database;
      final locales = await db.query('municipios_offline');
      final tipos = await db.query('catalogos_tipos_comunidad');
      final m = locales
          .map(
            (e) => MunicipioModel.fromJson({
              ...e,
              if (e['activo'] is int) 'activo': e['activo'] == 1,
            }),
          )
          .toList();
      final t = tipos
          .map(
            (e) =>
                TipoComunidadModel.fromJson(Map<String, dynamic>.from(e)).tipo,
          )
          .toList();
      if (mounted) setState(() => _aplicarCatalogosTerritorio(m, t));
    } catch (e) {
      debugPrint('Catálogos locales de territorio: $e');
    }
    try {
      final m = await _api.obtenerMunicipiosComunidades().timeout(
        const Duration(seconds: 20),
      );
      final t = await _api.obtenerTiposComunidades().timeout(
        const Duration(seconds: 20),
      );
      if (mounted)
        setState(
          () => _aplicarCatalogosTerritorio(
            m.isEmpty ? municipios : m,
            t.isEmpty ? tiposComunidad : t,
          ),
        );
    } catch (e) {
      debugPrint('Catálogos remotos de territorio: $e');
    } finally {
      if (mounted)
        setState(() {
          _cargandoTerritorio = false;
          _territorioVisitado =
              municipios.isNotEmpty && tiposComunidad.isNotEmpty;
          if (!_territorioVisitado)
            _errorTerritorio =
                'No se pudieron cargar los municipios o tipos de comunidad.';
        });
    }
  }

  void _aplicarCatalogosTerritorio(List<MunicipioModel> m, List<String> t) {
    final id = municipioSeleccionado?.id;
    municipios = {for (final x in m) x.id: x}.values.toList()
      ..sort((a, b) => a.nombre.compareTo(b.nombre));
    tiposComunidad = t.where((x) => x.trim().isNotEmpty).toSet().toList()
      ..sort();
    municipioSeleccionado = null;
    for (final x in municipios) {
      if (x.id == id) municipioSeleccionado = x;
    }
    if (!tiposComunidad.contains(tipoComunidadSeleccionado))
      tipoComunidadSeleccionado = null;
  }

  // Mismo contrato de ComunidadPendienteRepo. No se ejecuta al cambiar de etapa.
  Map<String, dynamic> get _datosComunidad => {
    'nombre': nombreController.text.trim(),
    'nombre_lengua_orig': nombreLenguaController.text.trim(),
    'tipo': tipoComunidadSeleccionado,
    'municipio_id': municipioSeleccionado?.id,
    'ubicacion_id': null,
    'presencia_maiz_nativo': presenciaMaizNativo,
    'presencia_historica_maiz': presenciaHistoricaMaiz,
    'diversidad_ecologica_score': diversidadEcologicaScore,
    'riqueza_cultural_score': riquezaCulturalScore,
    'prioridad_muestreo': prioridadMuestreo,
    'poblacion_total': int.tryParse(poblacionController.text.trim()),
    'num_localidades': int.tryParse(localidadesController.text.trim()),
    'fuente': fuenteController.text.trim(),
    'activo': true,
  };
  Map<String, dynamic> get _datosUbicacion => {
    'nombre': nombreController.text.trim(),
    'descripcion':
        'Ubicación geográfica de la comunidad ${nombreController.text.trim()}',
    'latitud': ubicacionSeleccionada?.latitude,
    'longitud': ubicacionSeleccionada?.longitude,
    'municipio_id': municipioSeleccionado?.id,
  };
  // Estructura interna, no es todavía el JSON del endpoint sociocultural.
  Map<String, dynamic> get _datosRegistroParcial => {
    ..._datosEtapaProductor,
    'comunidad': _datosComunidad,
    'ubicacion': _datosUbicacion,
  };

  // Invocar únicamente desde el guardado FINAL, con el syncId del usuario
  // autenticado (no el ID del productor ni el técnico seleccionado).
  // El envío sociocultural deberá coordinarse con la sincronización de comunidad.
  Future<String> _guardarComunidadAlFinal({required String usuarioId}) async {
    if (!_puedeTerritorio || !_completa(1) || usuarioId.trim().isEmpty) {
      throw StateError('Registro incompleto o sin autorización.');
    }
    if (_comunidadEncolada) return _idComunidadLocal!;
    if (_guardandoComunidadFinal) throw StateError('Guardado en curso.');
    _guardandoComunidadFinal = true;
    try {
      final id = _idComunidadLocal ??=
          'local_${DateTime.now().microsecondsSinceEpoch}_$usuarioId';
      await _comunidadRepo.guardar(
        idLocal: id,
        usuarioId: usuarioId,
        comunidad: {'id': id, ..._datosComunidad},
        ubicacion: _datosUbicacion,
      );
      _comunidadEncolada = true;
      return id;
    } finally {
      _guardandoComunidadFinal = false;
    }
  }

  void _siguienteTerritorio() {
    if (!_puedeTerritorio) {
      _irEtapa(0);
      return;
    }
    if (!_completa(1)) {
      _mensaje(
        'Completa nombre, tipo, municipio, población, número de localidades y ubicación en el mapa.',
        error: true,
      );
      return;
    }
    _irEtapa(2);
    _mensaje('Territorio completado. La comunidad se registrará al finalizar.');
  }

  Widget _selectorTerritorio(
    String titulo,
    String? valor,
    List<OpcionSelector> opciones,
    IconData icono,
    ValueChanged<String?> cambio,
  ) => SelectorGeneral(
    key: ValueKey(titulo),
    titulo: titulo,
    valor: valor,
    opciones: opciones,
    icono: icono,
    obligatorio: true,
    onChanged: cambio,
  );
  Widget _scoreTerritorio(String titulo, int valor, ValueChanged<int> cambio) =>
      _selectorTerritorio(
        titulo,
        '$valor',
        List.generate(5, (i) => OpcionSelector('${i + 1}', '${i + 1} / 5')),
        Icons.star_outline,
        (v) {
          if (v != null) setState(() => cambio(int.parse(v)));
        },
      );

  Widget _formularioTerritorio() => _tarjeta(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.place_outlined, color: _acento),
            const SizedBox(width: 9),
            Expanded(child: Text('Territorio', style: _serif(23))),
            Text('2 DE 5', style: _mono(color: _muted)),
          ],
        ),
        const Divider(height: 30),
        _etiqueta('TERRITORIO Y COMUNIDAD'),
        Text(
          'Productor: ${_productor == null ? "—" : _nombre(_productor!)}\nTécnico: ${_tecnico == null ? "—" : _nombre(_tecnico!)}\nEntrevista: $_fechaVisible',
          style: _mono(color: _muted),
        ),
        const SizedBox(height: 18),
        if (_cargandoTerritorio) const LinearProgressIndicator(),
        if (_errorTerritorio != null) ...[
          Text(_errorTerritorio!, style: _mono(color: _colores.error)),
          TextButton.icon(
            onPressed: _cargarTerritorio,
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
          ),
        ],
        _selectorTerritorio(
          'Municipio',
          municipioSeleccionado?.id.toString(),
          municipios
              .map((m) => OpcionSelector(m.id.toString(), m.nombre))
              .toList(),
          Icons.place_outlined,
          (v) => setState(() {
            municipioSeleccionado = null;
            for (final m in municipios) {
              if (m.id.toString() == v) municipioSeleccionado = m;
            }
          }),
        ),
        const SizedBox(height: 12),
        campoTexto(nombreController, 'Nombre de la comunidad'),
        const SizedBox(height: 12),
        campoTexto(
          nombreLenguaController,
          'Nombre en lengua originaria',
          hint: 'Opcional',
        ),
        const SizedBox(height: 12),
        _selectorTerritorio(
          'Tipo de comunidad',
          tipoComunidadSeleccionado,
          tiposComunidad.map((t) => OpcionSelector(t, t)).toList(),
          Icons.groups_outlined,
          (v) => setState(() => tipoComunidadSeleccionado = v),
        ),
        const SizedBox(height: 12),
        campoTexto(
          poblacionController,
          'Población total',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        campoTexto(
          localidadesController,
          'Número de localidades',
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 12),
        _scoreTerritorio(
          'Diversidad ecológica',
          diversidadEcologicaScore,
          (v) => diversidadEcologicaScore = v,
        ),
        const SizedBox(height: 12),
        _scoreTerritorio(
          'Riqueza cultural',
          riquezaCulturalScore,
          (v) => riquezaCulturalScore = v,
        ),
        const SizedBox(height: 12),
        _selectorTerritorio(
          'Prioridad de muestreo',
          prioridadMuestreo,
          const [
            OpcionSelector('baja', 'Baja'),
            OpcionSelector('media', 'Media'),
            OpcionSelector('alta', 'Alta'),
          ],
          Icons.flag_outlined,
          (v) {
            if (v != null) setState(() => prioridadMuestreo = v);
          },
        ),
        const SizedBox(height: 12),
        campoTexto(fuenteController, 'Fuente'),
        const SizedBox(height: 16),
        interruptor(
          titulo: 'Presencia de maíz nativo',
          subtitulo: 'Presencia actual de maíz nativo.',
          valor: presenciaMaizNativo,
          onChanged: (v) => setState(() => presenciaMaizNativo = v),
        ),
        interruptor(
          titulo: 'Presencia histórica de maíz',
          subtitulo: 'Antecedente histórico de maíz.',
          valor: presenciaHistoricaMaiz,
          onChanged: (v) => setState(() => presenciaHistoricaMaiz = v),
        ),
        const Divider(height: 30),
        _etiqueta('UBICACIÓN GEOGRÁFICA'),
        mapaUbicacion(),
        const SizedBox(height: 16),
        Text(
          'La comunidad no se guarda ni se envía todavía. Los datos permanecen en este formulario.',
          style: _mono(color: _muted),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _irEtapa(0),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Anterior · Productor'),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            onPressed: _cargandoTerritorio ? null : _siguienteTerritorio,
            style: FilledButton.styleFrom(
              backgroundColor: _verde,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.arrow_forward),
            label: Text(
              'SIGUIENTE · PRÁCTICAS',
              style: _mono(color: Colors.white, bold: true),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _practicasPendiente() => _tarjeta(
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Prácticas · 3 de 5', style: _serif(23)),
        const Divider(height: 30),
        Text(
          'Etapa pendiente de incorporar. Los datos de Productor y Territorio se conservan.',
          style: _mono(),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _irEtapa(1),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Volver a Territorio'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1250),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _encabezado(),
                  const SizedBox(height: 24),
                  _pasos(),
                  const SizedBox(height: 22),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final contenido = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_etapa == 0) ...[
                            _progreso(),
                            const SizedBox(height: 18),
                            _formulario(),
                          ] else if (_etapa == 1) ...[
                            _progreso(),
                            const SizedBox(height: 18),
                            _formularioTerritorio(),
                          ] else
                            _practicasPendiente(),
                        ],
                      );
                      if (constraints.maxWidth >= 850)
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: contenido),
                            const SizedBox(width: 18),
                            Expanded(flex: 3, child: _resumen()),
                          ],
                        );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          contenido,
                          const SizedBox(height: 18),
                          _resumen(),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}