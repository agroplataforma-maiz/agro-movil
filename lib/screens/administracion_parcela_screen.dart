import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/screens/crear_parcela_screen.dart';

class AdministracionParcelaScreen extends StatefulWidget {
  final String rol;
  final String usuarioId;

  const AdministracionParcelaScreen({
    super.key,
    required this.rol,
    required this.usuarioId,
  });

  @override
  State<AdministracionParcelaScreen> createState() =>
      _AdministracionParcelaScreenState();
}

class _AdministracionParcelaScreenState
    extends State<AdministracionParcelaScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _busqueda = TextEditingController();
  List<Map<String, dynamic>> _parcelas = [];
  bool _cargando = true;
  bool _operando = false;
  String? _error;
  String? _expandida;

  bool get _autorizado =>
      widget.rol == 'administrador' || widget.rol == 'tecnico_campo';
  bool get _esTecnico => widget.rol == 'tecnico_campo';
  ColorScheme get c => Theme.of(context).colorScheme;
  Color get fondo => Theme.of(context).scaffoldBackgroundColor;
  Color get tinta => c.onSurface;
  Color get secundario => c.onSurfaceVariant;
  Color get borde => Theme.of(context).dividerColor;

  @override
  void initState() {
    super.initState();
    if (_autorizado) _cargar();
    _busqueda.addListener(_refrescarBusqueda);
  }

  void _refrescarBusqueda() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _busqueda.removeListener(_refrescarBusqueda);
    _busqueda.dispose();
    super.dispose();
  }

  static String _valor(dynamic valor) {
    if (valor == null) return 'Sin registrar';
    if (valor is Map || valor is List) {
      return valor.toString();
    }
    final texto = valor.toString().trim();
    return texto.isEmpty ? 'Sin registrar' : texto;
  }

  static String _id(Map<String, dynamic> p) =>
      (p['id'] ?? p['parcela_id'] ?? '').toString();

  static String _nombre(Map<String, dynamic> p) =>
      _valor(p['nombre'] ?? p['nombre_parcela']);

  static double? _numero(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString().replaceAll(',', '.') ?? '');
  }

  Future<void> _cargar() async {
    if (!_autorizado) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await _api.obtenerParcelasAdministracion(rol: widget.rol);
      if (!mounted) return;
      setState(() => _parcelas = lista);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = _textoError(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  String _textoError(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _mensaje(String mensaje, {bool error = false}) {
    if (!mounted) return;
    final color = error ? const Color(0xFFE58A2B) : const Color(0xFF285D40);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surface,
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withOpacity(.45)),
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
              child: Text(mensaje, style: TextStyle(color: tinta)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editar(Map<String, dynamic> parcela) async {
    if (_operando) return;
    if (_id(parcela).isEmpty) {
      _mensaje('No se pudo identificar la parcela.', error: true);
      return;
    }
    final actualizado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CrearParcelaScreen(
          rol: widget.rol,
          usuarioId: widget.usuarioId,
          parcelaEditar: parcela,
        ),
      ),
    );
    if (!mounted || actualizado != true) return;
    _mensaje('Los datos de la parcela se actualizaron.');
    await _cargar();
  }

  Future<void> _eliminar(Map<String, dynamic> parcela) async {
    if (_operando) return;
    final id = _id(parcela);
    if (id.isEmpty) {
      _mensaje(
        'Esta parcela no contiene un ID valido para eliminar.',
        error: true,
      );
      return;
    }
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Eliminar parcela',
          style: GoogleFonts.dmSerifDisplay(color: tinta),
        ),
        content: Text(
          '¿Deseas eliminar "${_nombre(parcela)}"? Esta accion se enviara al servidor y no se puede deshacer. Puede afectar registros relacionados.',
          style: TextStyle(color: secundario),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: c.error,
              foregroundColor: c.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmado != true) return;
    setState(() => _operando = true);
    try {
      await _api.eliminarParcela(id);
      if (!mounted) return;
      _mensaje('Parcela eliminada correctamente.');
      if (_expandida == id) _expandida = null;
      await _cargar();
    } catch (e) {
      _mensaje(
        'No se pudo eliminar la parcela: ${_textoError(e)}',
        error: true,
      );
    } finally {
      if (mounted) setState(() => _operando = false);
    }
  }

  Widget _tarjeta(
    Widget child, {
    EdgeInsets padding = const EdgeInsets.all(16),
  }) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: borde),
    ),
    child: child,
  );

  Widget _dato(String titulo, String valor, {IconData? icono}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icono != null) ...[
          Icon(icono, color: c.primary, size: 18),
          const SizedBox(width: 9),
        ],
        Expanded(
          flex: 4,
          child: Text(
            titulo,
            style: TextStyle(color: secundario, fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 6,
          child: SelectableText(
            valor,
            style: TextStyle(
              color: tinta,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );

  String _tituloCampo(String key) {
    const nombres = <String, String>{
      'id': 'Identificador',
      'parcela_id': 'ID de parcela',
      'nombre': 'Nombre',
      'superficie_ha': 'Superficie (ha)',
      'sistema_manejo_id': 'Sistema de manejo',
      'tenencia': 'Tenencia',
      'topografia': 'Topografia',
      'productor_id': 'Productor (ID)',
      'ubicacion_id': 'Ubicacion (ID)',
      'poligono': 'Poligono WKT',
      'densidad_plantas_ha': 'Densidad (plantas/ha)',
      'observaciones_sitio': 'Observaciones del sitio',
      'creado_en': 'Fecha de registro',
      'actualizado_en': 'Ultima actualizacion',
      'municipio_id': 'Municipio (ID)',
      'comunidad_id': 'Comunidad (ID)',
    };
    return nombres[key] ?? key.replaceAll('_', ' ');
  }

  bool _campoInterno(String clave) {
    final k = clave.toLowerCase();
    return k == 'id' ||
        k == 'uuid' ||
        k.endsWith('_id') ||
        k.endsWith('_uuid') ||
        k == 'poligono' ||
        k == 'wkt' ||
        k == 'sync_id' ||
        k == 'mongo_id';
  }

  bool _esUuid(dynamic valor) =>
      valor is String &&
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        caseSensitive: false,
      ).hasMatch(valor.trim());

  String _nombreManejo(dynamic valor) {
    switch (valor?.toString()) {
      case '1':
        return 'Convencional';
      case '2':
        return 'Orgánico';
      default:
        return 'Sin especificar';
    }
  }

  Widget _detalleValor(String clave, dynamic valor, {int nivel = 0}) {
    if (_campoInterno(clave) || _esUuid(valor)) return const SizedBox.shrink();
    if (valor is Map) {
      final visibles = valor.entries
          .where((e) => !_campoInterno(e.key.toString()) && !_esUuid(e.value))
          .toList();
      if (visibles.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 9, bottom: 3),
            child: Text(
              _tituloCampo(clave),
              style: TextStyle(color: c.primary, fontWeight: FontWeight.w800),
            ),
          ),
          ...visibles.map(
            (e) => Padding(
              padding: const EdgeInsets.only(left: 12),
              child: _detalleValor(e.key.toString(), e.value, nivel: nivel + 1),
            ),
          ),
        ],
      );
    }
    if (valor is List) {
      final visibles = valor.where((e) => !_esUuid(e)).toList();
      if (visibles.isEmpty) return const SizedBox.shrink();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _dato(_tituloCampo(clave), '${visibles.length} elementos'),
          for (var i = 0; i < visibles.length; i++)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: _detalleValor(
                'Elemento ${i + 1}',
                visibles[i],
                nivel: nivel + 1,
              ),
            ),
        ],
      );
    }
    return _dato(_tituloCampo(clave), _valor(valor));
  }

  Widget _detalle(Map<String, dynamic> p) {
    final puntos = _puntosPoligono(p['poligono']?.toString());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Divider(color: borde),
        const SizedBox(height: 9),
        Text(
          'Ficha completa',
          style: GoogleFonts.dmSerifDisplay(fontSize: 20, color: tinta),
        ),
        const SizedBox(height: 5),
        ...p.entries
            .where((e) => !_campoInterno(e.key) && !_esUuid(e.value))
            .map((e) => _detalleValor(e.key, e.value)),
        if (puntos.length >= 3) ...[
          const SizedBox(height: 14),
          Text(
            'Delimitacion de la parcela',
            style: TextStyle(color: tinta, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 9),
          _MapaParcela(puntos: puntos),
          const SizedBox(height: 5),
          Text(
            'Vista cartográfica de consulta. Para modificar las esquinas, usa Editar parcela.',
            style: TextStyle(color: secundario, fontSize: 11),
          ),
        ],
        const SizedBox(height: 14),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            OutlinedButton.icon(
              onPressed: _operando ? null : () => _editar(p),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Editar parcela'),
            ),
            OutlinedButton.icon(
              onPressed: _operando ? null : () => _eliminar(p),
              style: OutlinedButton.styleFrom(
                foregroundColor: c.error,
                side: BorderSide(color: c.error.withOpacity(.4)),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              label: const Text('Eliminar parcela'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _itemParcela(Map<String, dynamic> p) {
    final id = _id(p);
    final abierto = _expandida == id;
    final superficie = _numero(p['superficie_ha']);
    return _tarjeta(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _expandida = abierto ? null : id),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: c.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.grass_rounded, color: c.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nombre(p),
                        style: TextStyle(
                          color: tinta,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        superficie == null
                            ? 'Superficie no registrada'
                            : '${superficie.toStringAsFixed(3)} ha',
                        style: GoogleFonts.spaceMono(
                          color: secundario,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  abierto
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: c.primary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _etiqueta(Icons.landscape_outlined, _valor(p['topografia'])),
              _etiqueta(Icons.home_work_outlined, _valor(p['tenencia'])),
              if (p['sistema_manejo_id'] != null)
                _etiqueta(
                  Icons.eco_outlined,
                  _nombreManejo(p['sistema_manejo_id']),
                ),
            ],
          ),
          if (abierto) _detalle(p),
        ],
      ),
    );
  }

  Widget _etiqueta(IconData icono, String texto) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: c.primaryContainer.withOpacity(.65),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 13, color: c.onPrimaryContainer),
        const SizedBox(width: 5),
        Text(
          texto,
          style: TextStyle(color: c.onPrimaryContainer, fontSize: 11),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (!_autorizado) {
      return Scaffold(
        appBar: AppBar(title: const Text('Administracion de parcelas')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Solo administradores y tecnicos de campo pueden acceder.',
            ),
          ),
        ),
      );
    }
    final filtro = _busqueda.text.toLowerCase().trim();
    final visibles = _parcelas
        .where(
          (p) =>
              filtro.isEmpty ||
              p.entries
                  .where((e) => !_campoInterno(e.key) && !_esUuid(e.value))
                  .any(
                    (e) =>
                        e.value?.toString().toLowerCase().contains(filtro) ??
                        false,
                  ),
        )
        .toList();
    final totalHa = _parcelas.fold<double>(
      0,
      (s, p) => s + (_numero(p['superficie_ha']) ?? 0),
    );

    return Scaffold(
      backgroundColor: fondo,
      appBar: AppBar(
        backgroundColor: fondo,
        foregroundColor: tinta,
        title: Text(
          'Administracion de parcelas',
          style: GoogleFonts.dmSerifDisplay(fontSize: 22, color: tinta),
        ),
        actions: [
          IconButton(
            tooltip: 'Actualizar lista',
            onPressed: _cargando ? null : _cargar,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _cargando && _parcelas.isEmpty
          ? Center(child: CircularProgressIndicator(color: c.primary))
          : RefreshIndicator(
              onRefresh: _cargar,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  _tarjeta(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CONTROL TERRITORIAL',
                          style: GoogleFonts.spaceMono(
                            color: c.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            letterSpacing: 1.3,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _esTecnico
                              ? 'Parcelas asignadas'
                              : 'Todas las parcelas',
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 27,
                            color: tinta,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _esTecnico
                              ? 'Estas son las parcelas asignadas a tu perfil de tecnico de campo, no todas las parcelas del sistema.'
                              : 'Como administrador, puedes consultar todas las parcelas registradas en el servidor.',
                          style: TextStyle(color: secundario, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: c.primaryContainer.withOpacity(.45),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: c.primary.withOpacity(.2),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _esTecnico
                                    ? Icons.assignment_ind_outlined
                                    : Icons.public_outlined,
                                color: c.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  _esTecnico
                                      ? 'Vista de tecnico: solo parcelas asignadas'
                                      : 'Vista de administrador: todas las parcelas',
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: tinta,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 17),
                        Row(
                          children: [
                            Expanded(
                              child: _indicador(
                                _esTecnico ? 'Asignadas' : 'Total parcelas',
                                '${_parcelas.length}',
                                Icons.layers_outlined,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _indicador(
                                'Superficie',
                                '${totalHa.toStringAsFixed(2)} ha',
                                Icons.crop_square_rounded,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _busqueda,
                    decoration: InputDecoration(
                      hintText:
                          'Buscar por nombre, productor o características...',
                      prefixIcon: Icon(Icons.search_rounded, color: c.primary),
                      suffixIcon: _busqueda.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: _busqueda.clear,
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: c.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: borde),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide(color: borde),
                      ),
                    ),
                  ),
                  if (_operando || _cargando) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(color: c.primary),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _tarjeta(
                      Column(
                        children: [
                          Icon(Icons.wifi_off_rounded, color: c.error),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.error),
                          ),
                          TextButton.icon(
                            onPressed: _cargar,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    _esTecnico
                        ? '${visibles.length} parcelas asignadas'
                        : '${visibles.length} parcelas registradas',
                    style: GoogleFonts.spaceMono(
                      color: secundario,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (visibles.isEmpty && _error == null)
                    _tarjeta(
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.map_outlined,
                              size: 42,
                              color: c.primary,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _busqueda.text.isEmpty
                                  ? (_esTecnico
                                        ? 'No tienes parcelas asignadas disponibles.'
                                        : 'No hay parcelas registradas disponibles.')
                                  : 'No se encontraron coincidencias.',
                              style: TextStyle(color: secundario),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...visibles.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: _itemParcela(p),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _indicador(String etiqueta, String valor, IconData icono) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: c.primaryContainer.withOpacity(.5),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: c.primary, size: 20),
        const SizedBox(height: 7),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            valor,
            style: GoogleFonts.spaceMono(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: tinta,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(etiqueta, style: TextStyle(color: secundario, fontSize: 11)),
      ],
    ),
  );
}

List<LatLng> _puntosPoligono(String? wkt) {
  if (wkt == null || wkt.trim().isEmpty) return [];
  final match = RegExp(
    r'POLYGON\s*\(\s*\(([^)]+)\)',
    caseSensitive: false,
  ).firstMatch(wkt);
  if (match == null) return [];
  final puntos = <LatLng>[];
  for (final par in match.group(1)!.split(',')) {
    final partes = par.trim().split(RegExp(r'\s+'));
    if (partes.length < 2) continue;
    final lon = double.tryParse(partes[0]);
    final lat = double.tryParse(partes[1]);
    if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180)
      continue;
    puntos.add(LatLng(lat, lon));
  }
  if (puntos.length > 1 && puntos.first == puntos.last) puntos.removeLast();
  return puntos;
}

class _MapaParcela extends StatefulWidget {
  final List<LatLng> puntos;
  const _MapaParcela({required this.puntos});

  @override
  State<_MapaParcela> createState() => _MapaParcelaState();
}

class _MapaParcelaState extends State<_MapaParcela> {
  final MapController _controlador = MapController();
  bool _mapaListo = false;

  LatLngBounds get _limites {
    final latitudes = widget.puntos.map((p) => p.latitude);
    final longitudes = widget.puntos.map((p) => p.longitude);
    final minLat = latitudes.reduce(math.min);
    final maxLat = widget.puntos.map((p) => p.latitude).reduce(math.max);
    final minLon = longitudes.reduce(math.min);
    final maxLon = widget.puntos.map((p) => p.longitude).reduce(math.max);
    const minimo = 0.00005;
    return LatLngBounds(
      LatLng(
        minLat == maxLat ? minLat - minimo : minLat,
        minLon == maxLon ? minLon - minimo : minLon,
      ),
      LatLng(
        minLat == maxLat ? maxLat + minimo : maxLat,
        minLon == maxLon ? maxLon + minimo : maxLon,
      ),
    );
  }

  void _programarAjuste() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapaListo) return;
      _ajustarVista();
    });
  }

  void _ajustarVista() {
    if (!_mapaListo || widget.puntos.length < 3) return;
    _controlador.fitCamera(
      CameraFit.bounds(
        bounds: _limites,
        padding: const EdgeInsets.all(38),
        maxZoom: 18,
      ),
    );
  }

  @override
  void didUpdateWidget(covariant _MapaParcela oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.puntos != widget.puntos) _programarAjuste();
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    final limites = _limites;
    final centro = LatLng(
      (limites.north + limites.south) / 2,
      (limites.east + limites.west) / 2,
    );
    final ancho = MediaQuery.sizeOf(context).width;
    final altura = (ancho * 0.68).clamp(240.0, 330.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: altura,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controlador,
              options: MapOptions(
                initialCenter: centro,
                initialZoom: 12,
                onMapReady: () {
                  _mapaListo = true;
                  _programarAjuste();
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.agromaiz.app',
                ),
                PolygonLayer(
                  polygons: [
                    Polygon(
                      points: widget.puntos,
                      color: colores.secondary.withOpacity(.22),
                      borderColor: colores.secondary,
                      borderStrokeWidth: 3,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    for (var i = 0; i < widget.puntos.length; i++)
                      Marker(
                        point: widget.puntos[i],
                        width: 26,
                        height: 26,
                        child: CircleAvatar(
                          backgroundColor: colores.primary,
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Positioned(
              right: 10,
              top: 10,
              child: Material(
                color: colores.surface,
                elevation: 3,
                borderRadius: BorderRadius.circular(12),
                child: IconButton(
                  tooltip: 'Ajustar mapa a toda la parcela',
                  icon: Icon(Icons.fit_screen_rounded, color: colores.primary),
                  onPressed: _ajustarVista,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}