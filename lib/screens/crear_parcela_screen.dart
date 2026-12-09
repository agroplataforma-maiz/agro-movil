import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:Agromaiz/models/comunidad_model.dart';
import 'package:Agromaiz/models/parcela_pendiente_local_model.dart';
import 'package:Agromaiz/repo/parcela_pendiente_local_repo.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/screens/administracion_parcela_screen.dart';
import 'package:Agromaiz/services/prioridad_conexion_service.dart';

class CrearParcelaScreen extends StatefulWidget {
  final String rol;
  final String usuarioId;
  final Map<String, dynamic>? parcelaEditar;

  const CrearParcelaScreen({
    super.key,
    required this.rol,
    required this.usuarioId,
    this.parcelaEditar,
  });

  @override
  State<CrearParcelaScreen> createState() => _CrearParcelaScreenState();
}

class _CrearParcelaScreenState extends State<CrearParcelaScreen> {
  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;

  bool get _oscuro => theme.brightness == Brightness.dark;
  Color get verde => colores.primary;
  Color get tierra => theme.scaffoldBackgroundColor;
  Color get dorado => colores.secondary;
  Color get tinta => colores.onSurface;
  Color get secundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;
  Color get fondoTarjeta => colores.surface;
  Color get fondoCampo => colores.surfaceContainerHighest;
  Color get fondoSuave => colores.primaryContainer;
  Color get fondoPendiente => colores.secondaryContainer;
  Color get bordePendiente => colores.outlineVariant;
  Color get marron => colores.tertiary;
  Color get ambar => colores.secondary;

  final _api = ApiService();
  final _pendientesRepo = ParcelaPendienteLocalRepository();
  final _mapController = MapController();
  final _nombre = TextEditingController();
  final _superficie = TextEditingController();
  final _densidad = TextEditingController();
  final _descripcion = TextEditingController();
  final _observaciones = TextEditingController();

  List<Map<String, dynamic>> _productores = [];
  List<MunicipioModel> _municipios = [];
  List<ParcelaPendienteLocalModel> _pendientes = [];
  final List<LatLng> _marcas = [];
  String? _productorId;
  MunicipioModel? _municipio;
  int _sistemaManejo = 0;
  String _tenencia = 'desconocida';
  String _topografia = 'plana';
  bool _manejoModificado = false;
  bool _tenenciaModificada = false;
  bool _topografiaModificada = false;
  TipoConexion? _conexion;
  Position? _posicionGps;
  bool _cargando = true;
  bool _guardando = false;
  bool _minimapa = false;
  bool _mapaListo = false;
  bool _centrandoGps = false;
  String? _errorCarga;

  bool get _esTecnico => widget.rol == 'tecnico_campo';
  bool get _editando => widget.parcelaEditar != null;
  bool get _puedeAdministrar => _esTecnico || widget.rol == 'administrador';
  bool get _puedeCrear => _esTecnico || widget.rol == 'productor';
  bool get _puedeUsarFormulario => _editando ? _puedeAdministrar : _puedeCrear;

  String _valorOriginal(String campo) =>
      widget.parcelaEditar?[campo]?.toString().trim() ?? '';

  static List<LatLng> _leerPoligono(dynamic valor) {
    if (valor is! String) return [];
    final match = RegExp(
      r'POLYGON\s*\(\s*\(([^)]+)\)',
      caseSensitive: false,
    ).firstMatch(valor);
    if (match == null) return [];
    final puntos = <LatLng>[];
    for (final coordenada in match.group(1)!.split(',')) {
      final partes = coordenada.trim().split(RegExp(r'\s+'));
      if (partes.length < 2) continue;
      final lon = double.tryParse(partes[0]);
      final lat = double.tryParse(partes[1]);
      if (lat != null && lon != null && lat.abs() <= 90 && lon.abs() <= 180) {
        puntos.add(LatLng(lat, lon));
      }
    }
    if (puntos.length > 1 && puntos.first == puntos.last) puntos.removeLast();
    return puntos;
  }

  void _precargarEdicion() {
    final p = widget.parcelaEditar;
    if (p == null) return;
    _nombre.text = p['nombre']?.toString() ?? '';
    _superficie.text = p['superficie_ha']?.toString() ?? '';
    _densidad.text = p['densidad_plantas_ha']?.toString() ?? '';
    _observaciones.text = p['observaciones_sitio']?.toString() ?? '';
    final ubicacion = p['ubicacion'];
    if (ubicacion is Map) {
      _descripcion.text = ubicacion['descripcion']?.toString() ?? '';
    }
    _productorId = p['productor_id']?.toString();
    final manejo = int.tryParse(p['sistema_manejo_id']?.toString() ?? '') ?? 0;
    _sistemaManejo = [0, 1, 2].contains(manejo) ? manejo : 0;
    final tenencia = p['tenencia']?.toString() ?? 'desconocida';
    _tenencia =
        [
          'ejidal',
          'privada',
          'comunal',
          'rentada',
          'prestada',
          'desconocida',
        ].contains(tenencia)
        ? tenencia
        : 'desconocida';
    final topografia = p['topografia']?.toString() ?? 'plana';
    _topografia =
        [
          'plana',
          'ondulada',
          'ladera',
          'terraza',
          'barranco',
        ].contains(topografia)
        ? topografia
        : 'plana';
    _marcas.addAll(_leerPoligono(p['poligono']));
    _minimapa = true;
  }

  int? get _municipioIdOriginal {
    final p = widget.parcelaEditar;
    if (p == null) return null;
    final ubicacion = p['ubicacion'];
    final valor =
        p['municipio_id'] ??
        (ubicacion is Map ? ubicacion['municipio_id'] : null);
    return int.tryParse(valor?.toString() ?? '');
  }

  bool get _enLinea =>
      _conexion == TipoConexion.wifi ||
      _conexion == TipoConexion.cuatroG ||
      _conexion == TipoConexion.cincoG;

  @override
  void initState() {
    super.initState();
    _precargarEdicion();
    _inicializar();
    _escucharGps();
  }

  @override
  void dispose() {
    _nombre.dispose();
    _superficie.dispose();
    _densidad.dispose();
    _descripcion.dispose();
    _observaciones.dispose();
    super.dispose();
  }

  Future<void> _inicializar() async {
    try {
      final conexion = await PrioridadConexionService.instance
          .obtenerTipoConexion();
      if (!mounted) return;
      setState(() => _conexion = conexion);
      await Future.wait([
        _cargarMunicipios(),
        if (!_editando) _cargarPendientes(),
        if (_esTecnico || (_editando && widget.rol == 'administrador'))
          _cargarProductores(),
      ]);
    } catch (e) {
      if (mounted) setState(() => _errorCarga = e.toString());
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cargarMunicipios() async {
    try {
      List<MunicipioModel> lista;
      if (_enLinea) {
        lista = await _api.obtenerMunicipiosComunidades();
      } else {
        lista = _municipiosLocales();
      }
      if (mounted) {
        setState(() {
          final unicos = <int, MunicipioModel>{};
          for (final m in lista) {
            unicos.putIfAbsent(m.id, () => m);
          }
          _municipios = unicos.values.toList();
          final id = _municipio?.id ?? _municipioIdOriginal;
          if (id != null) _municipio = _buscarMunicipio(id);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _municipios = _municipiosLocales());
    }
  }

  MunicipioModel? _buscarMunicipio(int id) {
    for (final municipio in _municipios) {
      if (municipio.id == id) return municipio;
    }
    return null;
  }

  List<MunicipioModel> _municipiosLocales() => [
    MunicipioModel(id: 1, nombre: 'Aquismón'),
    MunicipioModel(id: 2, nombre: 'Axtla de Terrazas'),
    MunicipioModel(id: 3, nombre: 'Ciudad Valles'),
    MunicipioModel(id: 4, nombre: 'Coxcatlán'),
    MunicipioModel(id: 5, nombre: 'Ébano'),
    MunicipioModel(id: 6, nombre: 'El Naranjo'),
    MunicipioModel(id: 7, nombre: 'Huehuetlán'),
    MunicipioModel(id: 8, nombre: 'Matlapa'),
    MunicipioModel(id: 9, nombre: 'San Antonio'),
    MunicipioModel(id: 10, nombre: 'San Martín Chalchicuautla'),
    MunicipioModel(id: 11, nombre: 'San Vicente Tancuayalab'),
    MunicipioModel(id: 12, nombre: 'Tamasopo'),
    MunicipioModel(id: 13, nombre: 'Tamazunchale'),
    MunicipioModel(id: 14, nombre: 'Tampacán'),
    MunicipioModel(id: 15, nombre: 'Tampamolón Corona'),
    MunicipioModel(id: 16, nombre: 'Tamuín'),
    MunicipioModel(id: 17, nombre: 'Tancanhuitz de Santos'),
    MunicipioModel(id: 18, nombre: 'Tanlajás'),
    MunicipioModel(id: 19, nombre: 'Tanquián de Escobedo'),
    MunicipioModel(id: 20, nombre: 'Xilitla'),
  ];

  Future<void> _cargarProductores() async {
    try {
      if (!_enLinea) {
        final locales = await _pendientesRepo.obtenerProductoresDisponibles(
          widget.usuarioId,
        );
        if (mounted) setState(() => _productores = locales);
        return;
      }
      final respuesta = await _api.obtenerProductores();
      final todos = <Map<String, dynamic>>[];
      if (respuesta is List) {
        for (final p in respuesta) {
          if (p is Map<String, dynamic>) todos.add(p);
        }
      }
      if (_editando && widget.rol == 'administrador') {
        if (mounted) setState(() => _productores = todos);
        return;
      }
      final tecnicos = await _api.obtenerTecnicos();
      Map<String, dynamic>? tecnico;
      for (final t in tecnicos) {
        if (t['user_id']?.toString() == widget.usuarioId) {
          tecnico = t;
          break;
        }
      }
      final tecnicoId = tecnico?['id']?.toString();
      if (tecnicoId == null || tecnicoId.isEmpty) {
        throw Exception(
          'No se encontró el técnico de campo asociado al usuario.',
        );
      }
      final asignados = await _api.obtenerProductoresAsignadosATecnico(
        tecnicoId,
      );
      final filtrados = todos
          .where((p) => asignados.contains(p['id']?.toString()))
          .toList();
      await _pendientesRepo.guardarProductoresDisponibles(
        widget.usuarioId,
        filtrados,
      );
      if (mounted) setState(() => _productores = filtrados);
    } catch (_) {
      final locales = await _pendientesRepo.obtenerProductoresDisponibles(
        widget.usuarioId,
      );
      if (mounted) setState(() => _productores = locales);
    }
  }

  Future<void> _cargarPendientes() async {
    final lista = await _pendientesRepo.obtenerPendientes(widget.usuarioId);
    if (mounted) setState(() => _pendientes = lista);
  }

  void _escucharGps() async {
    try {
      final activo = await Geolocator.isLocationServiceEnabled();
      if (!activo) return;
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied)
        permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever)
        return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (mounted) setState(() => _posicionGps = pos);
      Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 2,
        ),
      ).listen((posicion) {
        if (mounted) setState(() => _posicionGps = posicion);
      });
    } catch (_) {}
  }

  String _wkt() {
    if (_marcas.length < 3) {
      throw Exception(
        'Debes colocar al menos 3 puntos para formar el polígono.',
      );
    }
    final puntos = _marcas.map((p) => '${p.longitude} ${p.latitude}').toList();
    puntos.add(puntos.first);
    return 'POLYGON((${puntos.join(',')}))';
  }

  LatLng _centro() {
    return LatLng(
      _marcas.map((p) => p.latitude).reduce((a, b) => a + b) / _marcas.length,
      _marcas.map((p) => p.longitude).reduce((a, b) => a + b) / _marcas.length,
    );
  }

  double _areaM2() {
    if (_marcas.length < 3) return 0;
    final lat0 = _centro().latitude * math.pi / 180;
    final xy = _marcas
        .map(
          (p) => (
            x: p.longitude * 111320 * math.cos(lat0),
            y: p.latitude * 110540,
          ),
        )
        .toList();
    var area = 0.0;
    for (var i = 0; i < xy.length; i++) {
      final j = (i + 1) % xy.length;
      area += xy[i].x * xy[j].y - xy[j].x * xy[i].y;
    }
    return area.abs() / 2;
  }

  double _perimetro() {
    if (_marcas.length < 2) return 0;
    var total = 0.0;
    for (var i = 0; i < _marcas.length; i++) {
      final a = _marcas[i];
      final b = _marcas[(i + 1) % _marcas.length];
      total += Geolocator.distanceBetween(
        a.latitude,
        a.longitude,
        b.latitude,
        b.longitude,
      );
    }
    return total;
  }

  void _agregarMarca(LatLng punto) {
    setState(() => _marcas.add(punto));
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto),
          behavior: SnackBarBehavior.floating,
          backgroundColor: verde,
        ),
      );
  }

  Future<void> _usarGps() async {
    if (_centrandoGps) return;
    setState(() => _centrandoGps = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _aviso('Activa la ubicación del dispositivo.');
        return;
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied)
        permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        _aviso('No hay permiso para acceder a la ubicación.');
        return;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      if (!mounted) return;
      final puntoGps = LatLng(p.latitude, p.longitude);
      setState(() {
        _posicionGps = p;
        _marcas.add(puntoGps);
      });
      if (_minimapa && _mapaListo) {
        _mapController.move(puntoGps, 17);
      }
    } catch (e) {
      _aviso('No se pudo obtener la ubicación: $e');
    } finally {
      if (mounted) setState(() => _centrandoGps = false);
    }
  }

  Future<void> _abrirAdministracion() async {
    if (!_puedeAdministrar) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AdministracionParcelaScreen(
          rol: widget.rol,
          usuarioId: widget.usuarioId,
        ),
      ),
    );
  }

  Widget _botonAdministracion() => _tarjeta(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bloqueTitulo(
          'Administracion de parcelas',
          'Consulta, edita y elimina parcelas registradas',
          Icons.manage_search_outlined,
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _abrirAdministracion,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Ver y administrar parcelas'),
            style: OutlinedButton.styleFrom(
              foregroundColor: verde,
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: verde),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _guardarEdicion() async {
    if (!_puedeAdministrar || _guardando) return;
    final parcela = widget.parcelaEditar!;
    final id = (parcela['id'] ?? parcela['parcela_id'] ?? '').toString();
    if (id.isEmpty) {
      _aviso('No se pudo identificar la parcela para actualizar.');
      return;
    }
    if (_nombre.text.trim().isEmpty) {
      _aviso('Ingresa el nombre de la parcela.');
      return;
    }
    if (_marcas.length < 3) {
      _aviso('El polígono debe tener al menos 3 puntos.');
      return;
    }
    final superficie = double.tryParse(
      _superficie.text.trim().replaceAll(',', '.'),
    );
    final densidad = double.tryParse(
      _densidad.text.trim().replaceAll(',', '.'),
    );
    if (_superficie.text.trim().isNotEmpty &&
        (superficie == null || superficie < 0)) {
      _aviso('Introduce una superficie válida.');
      return;
    }
    if (_densidad.text.trim().isNotEmpty &&
        (densidad == null || densidad < 0)) {
      _aviso('Introduce una densidad válida.');
      return;
    }
    final cambios = <String, dynamic>{};
    void texto(String clave, String nuevo) {
      final anterior = _valorOriginal(clave);
      if (nuevo != anterior) cambios[clave] = nuevo.isEmpty ? null : nuevo;
    }

    void numero(String clave, double? nuevo) {
      final anterior = double.tryParse(
        _valorOriginal(clave).replaceAll(',', '.'),
      );
      if (nuevo != anterior &&
          (nuevo != null || _valorOriginal(clave).isNotEmpty)) {
        cambios[clave] = nuevo;
      }
    }

    texto('nombre', _nombre.text.trim());
    numero('superficie_ha', superficie);
    numero('densidad_plantas_ha', densidad);
    texto('observaciones_sitio', _observaciones.text.trim());
    if (_manejoModificado &&
        _sistemaManejo !=
            (int.tryParse(_valorOriginal('sistema_manejo_id')) ?? 0)) {
      cambios['sistema_manejo_id'] = _sistemaManejo;
    }
    if (_tenenciaModificada) texto('tenencia', _tenencia);
    if (_topografiaModificada) texto('topografia', _topografia);
    if (_productorId != null &&
        _productorId != _valorOriginal('productor_id')) {
      cambios['productor_id'] = _productorId;
    }
    final anteriorPoligono = _leerPoligono(parcela['poligono']);
    final mismoPoligono =
        anteriorPoligono.length == _marcas.length &&
        List.generate(_marcas.length, (i) => i).every(
          (i) =>
              anteriorPoligono[i].latitude == _marcas[i].latitude &&
              anteriorPoligono[i].longitude == _marcas[i].longitude,
        );
    if (!mismoPoligono) cambios['poligono'] = _wkt();
    if (cambios.isEmpty) {
      _aviso('No hay cambios por guardar.');
      return;
    }
    setState(() => _guardando = true);
    try {
      await _api.actualizarParcela(id, cambios);
      if (!mounted) return;
      _aviso('Parcela actualizada correctamente.');
      Navigator.of(context).pop(true);
    } catch (e) {
      _aviso('No se pudo actualizar la parcela: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _guardarParcela() async {
    if (_editando) {
      await _guardarEdicion();
      return;
    }
    if (!_puedeCrear) {
      _aviso('Tu rol no tiene permiso para crear parcelas.');
      return;
    }
    if (_marcas.length < 3) {
      _aviso('Coloca al menos 3 puntos para formar el polígono de la parcela.');
      return;
    }
    if (_esTecnico && _productores.isEmpty) {
      _aviso('No tienes productores disponibles o asignados.');
      return;
    }
    if (_esTecnico && (_productorId == null || _productorId!.isEmpty)) {
      _aviso('Selecciona el productor dueño de la parcela.');
      return;
    }
    if (_nombre.text.trim().isEmpty) {
      _aviso('Ingresa el nombre de la parcela.');
      return;
    }
    if (_municipio == null) {
      _aviso('Selecciona un municipio.');
      return;
    }
    setState(() => _guardando = true);
    try {
      final poligono = _wkt();
      final centro = _centro();
      final conexion = await PrioridadConexionService.instance
          .obtenerTipoConexion();
      if (!mounted) return;
      setState(() => _conexion = conexion);
      final superficieIngresada = double.tryParse(
        _superficie.text.trim().replaceAll(',', '.'),
      );
      final densidadIngresada = double.tryParse(
        _densidad.text.trim().replaceAll(',', '.'),
      );
      if (conexion != TipoConexion.wifi &&
          conexion != TipoConexion.cuatroG &&
          conexion != TipoConexion.cincoG) {
        final ahora = DateTime.now().toIso8601String();
        final local = ParcelaPendienteLocalModel(
          id: 'local_${DateTime.now().microsecondsSinceEpoch}',
          usuarioId: widget.usuarioId,
          rol: widget.rol,
          nombre: _nombre.text.trim(),
          superficieHa: superficieIngresada ?? _areaM2() / 10000,
          sistemaManejoId: _sistemaManejo,
          tenencia: _tenencia,
          topografia: _topografia,
          productorId: _esTecnico ? _productorId : null,
          municipioId: _municipio!.id,
          poligono: poligono,
          densidadPlantasHa: densidadIngresada ?? 0,
          observacionesSitio: _observaciones.text.trim().isEmpty
              ? null
              : _observaciones.text.trim(),
          descripcionUbicacion: _descripcion.text.trim(),
          latitudCentro: centro.latitude,
          longitudCentro: centro.longitude,
          creadoEn: ahora,
        );
        await _pendientesRepo.guardar(local);
        _limpiarFormulario();
        await _cargarPendientes();
        _aviso(
          'Parcela guardada en el dispositivo. Queda pendiente de sincronizar.',
        );
        return;
      }
      final ubicacion = await _api.crearUbicacion(
        nombre: _nombre.text.trim(),
        descripcion: _descripcion.text.trim(),
        latitud: centro.latitude,
        longitud: centro.longitude,
        municipioId: _municipio!.id,
      );
      final parcela = await _api.crearParcela(
        nombre: _nombre.text.trim(),
        superficieHa: superficieIngresada ?? _areaM2() / 10000,
        sistemaManejoId: _sistemaManejo,
        tenencia: _tenencia,
        topografia: _topografia,
        productorId: _esTecnico ? _productorId : null,
        ubicacionId: ubicacion.id,
        poligono: poligono,
        densidadPlantasHa: densidadIngresada ?? 0,
        observacionesSitio: _observaciones.text.trim().isEmpty
            ? null
            : _observaciones.text.trim(),
      );
      final parcelaId = parcela['id']?.toString();
      if (parcelaId == null || parcelaId.isEmpty) {
        throw Exception('El servidor no devolvió el ID de la parcela.');
      }
      await _api.asignarUbicacionParcela(
        parcelaId: parcelaId,
        ubicacionId: ubicacion.id,
      );
      _limpiarFormulario();
      _aviso('Parcela y ubicación registradas correctamente.');
    } catch (e) {
      _aviso('No se pudo registrar la parcela: $e');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _limpiarFormulario() {
    _nombre.clear();
    _superficie.clear();
    _densidad.clear();
    _descripcion.clear();
    _observaciones.clear();
    setState(() {
      _marcas.clear();
      _productorId = null;
      _municipio = null;
      _sistemaManejo = 0;
      _tenencia = 'desconocida';
      _topografia = 'plana';
    });
  }

  String _nombreProductor(Map<String, dynamic> p) {
    return [p['nombres'], p['apellido_paterno'], p['apellido_materno']]
        .where((v) => v != null && v.toString().trim().isNotEmpty)
        .join(' ')
        .trim();
  }

  InputDecoration _decoracion(String label, {IconData? icon, String? hint}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon, color: verde),
        filled: true,
        labelStyle: TextStyle(color: secundario),
        hintStyle: TextStyle(color: secundario),
        fillColor: fondoCampo,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: verde, width: 1.5),
        ),
      );

  Widget _tarjeta({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
  }) => Container(
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: fondoTarjeta,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: borde),
    ),
    child: child,
  );

  Widget _mapaCuadricula() {
    final base = _marcas.isNotEmpty
        ? _marcas.first
        : const LatLng(21.98, -99.05);
    const delta = 0.0015;
    final bounds = LatLngBounds(
      LatLng(base.latitude - delta, base.longitude - delta),
      LatLng(base.latitude + delta, base.longitude + delta),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: LayoutBuilder(
        builder: (context, c) {
          return GestureDetector(
            onTapUp: (details) {
              final x = (details.localPosition.dx / c.maxWidth)
                  .clamp(0.0, 1.0)
                  .toDouble();
              final y = (details.localPosition.dy / c.maxHeight)
                  .clamp(0.0, 1.0)
                  .toDouble();
              _agregarMarca(
                LatLng(
                  bounds.north - y * (bounds.north - bounds.south),
                  bounds.west + x * (bounds.east - bounds.west),
                ),
              );
            },
            child: CustomPaint(
              painter: _CuadriculaParcelaPainter(
                _marcas,
                oscuro: _oscuro,
                colorBorde: dorado,
                colorPunto: marron,
              ),
              child: const SizedBox.expand(),
            ),
          );
        },
      ),
    );
  }

  void _ajustarMapaEdicion() {
    if (!_minimapa || _marcas.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_mapaListo || _marcas.isEmpty) return;
      if (_marcas.length == 1) {
        _mapController.move(_marcas.first, 17);
      } else {
        final latitudes = _marcas.map((p) => p.latitude);
        final longitudes = _marcas.map((p) => p.longitude);
        final minLat = latitudes.reduce(math.min);
        final maxLat = _marcas.map((p) => p.latitude).reduce(math.max);
        final minLon = longitudes.reduce(math.min);
        final maxLon = _marcas.map((p) => p.longitude).reduce(math.max);
        const margen = 0.00005;
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds(
              LatLng(
                minLat == maxLat ? minLat - margen : minLat,
                minLon == maxLon ? minLon - margen : minLon,
              ),
              LatLng(
                minLat == maxLat ? maxLat + margen : maxLat,
                minLon == maxLon ? maxLon + margen : maxLon,
              ),
            ),
            padding: const EdgeInsets.all(38),
            maxZoom: 18,
          ),
        );
      }
    });
  }

  Widget _mapaInteractivo() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _marcas.isNotEmpty
                  ? _marcas.first
                  : const LatLng(21.98, -99.05),
              initialZoom: 16,
              onMapReady: () {
                _mapaListo = true;
                _ajustarMapaEdicion();
              },
              onTap: (_, punto) => _agregarMarca(punto),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.agromaiz.app',
              ),
              if (_marcas.length >= 3)
                PolygonLayer(
                  polygons: [
                    Polygon(
                      points: _marcas,
                      borderColor: dorado,
                      borderStrokeWidth: 3,
                      color: dorado.withAlpha(60),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  for (var i = 0; i < _marcas.length; i++)
                    Marker(
                      point: _marcas[i],
                      width: 36,
                      height: 42,
                      child: GestureDetector(
                        onLongPress: () => setState(() => _marcas.removeAt(i)),
                        child: Column(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: marron,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (_editando)
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: fondoTarjeta,
                borderRadius: BorderRadius.circular(10),
                child: IconButton(
                  tooltip: 'Ajustar vista al polígono',
                  onPressed: _ajustarMapaEdicion,
                  icon: Icon(Icons.fit_screen_rounded, color: verde),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bloqueTitulo(String titulo, String subtitulo, IconData icono) => Row(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: fondoSuave,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Icon(icono, color: verde),
      ),
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: tinta,
              ),
            ),
            const SizedBox(height: 2),
            Text(subtitulo, style: TextStyle(fontSize: 12, color: secundario)),
          ],
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final precision = _posicionGps?.accuracy;
    final areaM2 = _areaM2();
    final areaHa = areaM2 / 10000;
    return Scaffold(
      backgroundColor: tierra,
      body: _cargando
          ? Center(child: CircularProgressIndicator(color: verde))
          : !_puedeUsarFormulario
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _puedeAdministrar
                    ? _botonAdministracion()
                    : const Text(
                        'Tu rol no tiene permiso para crear parcelas.',
                      ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                if (_editando) ...[
                  _tarjeta(
                    child: Row(
                      children: [
                        Icon(Icons.edit_location_alt_outlined, color: verde),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Edición de ${_nombre.text}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: tinta,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Cancelar'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                _tarjeta(
                  child: Row(
                    children: [
                      Icon(Icons.gps_fixed, color: ambar, size: 27),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'GPS',
                              style: TextStyle(
                                color: ambar,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1,
                              ),
                            ),
                            Text(
                              precision == null
                                  ? 'Esperando precisión GPS'
                                  : precision <= 5
                                  ? 'Buena precisión'
                                  : precision <= 15
                                  ? 'Precisión aceptable'
                                  : 'Precisión baja',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: tinta,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            precision == null
                                ? '— m'
                                : '±${precision.toStringAsFixed(0)} m',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: tinta,
                            ),
                          ),
                          Text(
                            'precisión',
                            style: TextStyle(fontSize: 11, color: secundario),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _tarjeta(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 240,
                        child: _minimapa
                            ? _mapaInteractivo()
                            : _mapaCuadricula(),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _minimapa
                                    ? _editando
                                          ? 'Toca para añadir una esquina · mantén pulsado un punto para quitarlo'
                                          : 'Minimapa · toca para colocar esquinas'
                                    : 'Cuadrícula manual · toca para colocar esquinas',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: secundario,
                                ),
                              ),
                            ),
                            if (!_editando)
                              TextButton.icon(
                                onPressed: () => setState(() {
                                  _minimapa = !_minimapa;
                                  if (!_minimapa) _mapaListo = false;
                                }),
                                icon: Icon(
                                  _minimapa
                                      ? Icons.grid_4x4
                                      : Icons.map_outlined,
                                  size: 17,
                                ),
                                label: Text(
                                  _minimapa ? 'Cuadrícula' : 'Minimapa',
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: verde,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _tarjeta(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 14,
                        runSpacing: 8,
                        children: [
                          _datoMedida(
                            'Área',
                            '${areaHa.toStringAsFixed(3)} ha',
                          ),
                          _datoMedida(
                            'Superficie',
                            '${areaM2.toStringAsFixed(0)} m²',
                          ),
                          _datoMedida(
                            'Perímetro',
                            '${_perimetro().toStringAsFixed(0)} m',
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Puntos del polígono: ${_marcas.length}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: tinta,
                        ),
                      ),
                      if (_marcas.isNotEmpty) ...[
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: [
                            for (var i = 0; i < _marcas.length; i++)
                              Chip(
                                avatar: CircleAvatar(
                                  backgroundColor: marron,
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                                label: Text(
                                  '${_marcas[i].latitude.toStringAsFixed(5)}, ${_marcas[i].longitude.toStringAsFixed(5)}',
                                ),
                                onDeleted: () =>
                                    setState(() => _marcas.removeAt(i)),
                                backgroundColor: fondoSuave,
                                side: BorderSide.none,
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _marcas.isEmpty
                                  ? null
                                  : () => setState(() => _marcas.removeLast()),
                              icon: Icon(Icons.undo_rounded),
                              label: Text('Deshacer'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _marcas.isEmpty
                                  ? null
                                  : () => setState(() => _marcas.clear()),
                              icon: Icon(Icons.delete_outline),
                              label: Text('Borrar todo'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _usarGps,
                          icon: _centrandoGps
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(Icons.my_location),
                          label: Text('Tomar esquina con GPS'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ambar,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _tarjeta(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bloqueTitulo(
                        _editando ? 'Editar parcela' : 'Datos de la parcela',
                        _editando
                            ? 'Modifica los datos y las esquinas sobre el mapa'
                            : 'Completa los datos de registro',
                        Icons.agriculture_outlined,
                      ),
                      const SizedBox(height: 16),
                      if (_editando) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: fondoSuave,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Puedes modificar las esquinas tocando el mapa para agregar puntos '
                            'o manteniendo pulsada una esquina para quitarla. '
                            'El municipio y la descripción de la ubicación son datos de la '
                            'ubicación asociada y no se modifican con PATCH /parcelas.',
                            style: TextStyle(color: tinta, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Municipio: ${_municipio?.nombre ?? 'Sin información'}',
                          style: TextStyle(color: secundario, fontSize: 12),
                        ),
                        if (_descripcion.text.trim().isNotEmpty)
                          Text(
                            'Ubicación: ${_descripcion.text.trim()}',
                            style: TextStyle(color: secundario, fontSize: 12),
                          ),
                        const SizedBox(height: 12),
                      ],
                      if (_esTecnico ||
                          (_editando && widget.rol == 'administrador')) ...[
                        DropdownButtonFormField<String>(
                          value:
                              _productorId != null &&
                                  (_productores.any(
                                        (p) =>
                                            p['id']?.toString() == _productorId,
                                      ) ||
                                      _editando)
                              ? _productorId
                              : null,
                          isExpanded: true,
                          decoration: _decoracion(
                            'Productor dueño',
                            icon: Icons.person_outline,
                          ),
                          items: [
                            ..._productores.map((p) {
                              final id = p['id']?.toString();
                              final nombre = _nombreProductor(p);
                              return DropdownMenuItem<String>(
                                value: id,
                                child: Text(
                                  nombre.isEmpty
                                      ? 'Productor registrado'
                                      : nombre,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }),
                            if (_editando &&
                                _productorId != null &&
                                !_productores.any(
                                  (p) => p['id']?.toString() == _productorId,
                                ))
                              DropdownMenuItem<String>(
                                value: _productorId,
                                child: const Text('Productor actual'),
                              ),
                          ],
                          onChanged: (v) => setState(() => _productorId = v),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: _nombre,
                        decoration: _decoracion(
                          'Nombre de la parcela',
                          icon: Icons.grass_outlined,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (!_editando)
                        DropdownButtonFormField<int>(
                          value: _municipios.any((m) => m.id == _municipio?.id)
                              ? _municipio?.id
                              : null,
                          isExpanded: true,
                          decoration: _decoracion(
                            'Municipio',
                            icon: Icons.location_city_outlined,
                          ),
                          items: _municipios
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m.id,
                                  child: Text(m.nombre),
                                ),
                              )
                              .toList(),
                          onChanged: (id) => setState(
                            () => _municipio = id == null
                                ? null
                                : _buscarMunicipio(id),
                          ),
                        ),
                      const SizedBox(height: 12),
                      if (!_editando)
                        TextField(
                          controller: _descripcion,
                          maxLines: 2,
                          decoration: _decoracion(
                            'Descripción de la ubicación',
                            icon: Icons.notes_outlined,
                          ),
                        ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _superficie,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: _decoracion(
                          'Superficie (ha)',
                          icon: Icons.square_foot,
                          hint: _editando
                              ? 'Superficie registrada'
                              : 'Automática si lo dejas vacío',
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: _sistemaManejo,
                        decoration: _decoracion(
                          'Sistema de manejo',
                          icon: Icons.eco_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 0,
                            child: Text('Sin especificar'),
                          ),
                          DropdownMenuItem(
                            value: 1,
                            child: Text('Convencional'),
                          ),
                          DropdownMenuItem(value: 2, child: Text('Orgánico')),
                        ],
                        onChanged: (v) => setState(() {
                          _sistemaManejo = v ?? 0;
                          _manejoModificado = true;
                        }),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _tenencia,
                        decoration: _decoracion(
                          'Tenencia',
                          icon: Icons.home_work_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'ejidal',
                            child: Text('Ejidal'),
                          ),
                          DropdownMenuItem(
                            value: 'privada',
                            child: Text('Privada'),
                          ),
                          DropdownMenuItem(
                            value: 'comunal',
                            child: Text('Comunal'),
                          ),
                          DropdownMenuItem(
                            value: 'rentada',
                            child: Text('Rentada'),
                          ),
                          DropdownMenuItem(
                            value: 'prestada',
                            child: Text('Prestada'),
                          ),
                          DropdownMenuItem(
                            value: 'desconocida',
                            child: Text('Desconocida'),
                          ),
                        ],
                        onChanged: (v) => setState(() {
                          _tenencia = v ?? 'desconocida';
                          _tenenciaModificada = true;
                        }),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _topografia,
                        decoration: _decoracion(
                          'Topografía',
                          icon: Icons.terrain_outlined,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'plana',
                            child: Text('Plana'),
                          ),
                          DropdownMenuItem(
                            value: 'ondulada',
                            child: Text('Ondulada'),
                          ),
                          DropdownMenuItem(
                            value: 'ladera',
                            child: Text('Ladera'),
                          ),
                          DropdownMenuItem(
                            value: 'terraza',
                            child: Text('Terraza'),
                          ),
                          DropdownMenuItem(
                            value: 'barranco',
                            child: Text('Barranco'),
                          ),
                        ],
                        onChanged: (v) => setState(() {
                          _topografia = v ?? 'plana';
                          _topografiaModificada = true;
                        }),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _densidad,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: _decoracion(
                          'Densidad de plantas/ha',
                          icon: Icons.format_list_numbered,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _observaciones,
                        maxLines: 3,
                        decoration: _decoracion(
                          'Observaciones',
                          icon: Icons.chat_bubble_outline,
                        ),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _guardando || _marcas.length < 3
                              ? null
                              : _guardarParcela,
                          icon: _guardando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(Icons.save_outlined),
                          label: Text(
                            _guardando
                                ? (_editando
                                      ? 'Actualizando parcela...'
                                      : 'Guardando parcela...')
                                : _marcas.length >= 3
                                ? (_editando
                                      ? 'Guardar cambios'
                                      : 'Guardar parcela')
                                : 'Coloca al menos 3 puntos para continuar',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: verde,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFF9BAA9F),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_editando) ...[
                  const SizedBox(height: 18),
                  _tarjeta(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.sync_problem_outlined, color: ambar),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                'Parcelas pendientes de sincronizar (${_pendientes.length})',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: tinta,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _cargarPendientes,
                              icon: Icon(Icons.refresh_rounded, color: verde),
                              tooltip: 'Actualizar pendientes',
                            ),
                          ],
                        ),
                        if (_pendientes.isEmpty)
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'No tienes parcelas pendientes en este dispositivo.',
                              style: TextStyle(color: secundario),
                            ),
                          )
                        else
                          ..._pendientes.map(
                            (p) => Container(
                              margin: const EdgeInsets.only(top: 9),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: fondoPendiente,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: bordePendiente),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.grass, color: Color(0xFFAD750C)),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.nombre,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: tinta,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${(p.superficieHa ?? 0).toStringAsFixed(3)} ha · ${p.creadoEn}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: secundario,
                                          ),
                                        ),
                                        Text(
                                          'Centro: ${p.latitudCentro.toStringAsFixed(5)}, ${p.longitudCentro.toStringAsFixed(5)}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: secundario,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.cloud_upload_outlined,
                                    color: ambar,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (_puedeAdministrar) ...[
                    const SizedBox(height: 18),
                    _botonAdministracion(),
                  ],
                ],
              ],
            ),
    );
  }

  Widget _datoMedida(String titulo, String valor) => RichText(
    text: TextSpan(
      style: TextStyle(color: tinta, fontSize: 13),
      children: [
        TextSpan(text: '$titulo  '),
        TextSpan(
          text: valor,
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
        ),
      ],
    ),
  );
}

class _CuadriculaParcelaPainter extends CustomPainter {
  final List<LatLng> marcas;
  final bool oscuro;
  final Color colorBorde;
  final Color colorPunto;

  _CuadriculaParcelaPainter(
    this.marcas, {
    required this.oscuro,
    required this.colorBorde,
    required this.colorPunto,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fondo = Paint()
      ..color = oscuro ? const Color(0xFF28382C) : const Color(0xFFE5ECD5);
    canvas.drawRect(Offset.zero & size, fondo);
    final rejilla = Paint()
      ..color = oscuro ? const Color(0xFF415545) : const Color(0xFFCAD5B8)
      ..strokeWidth = 0.8;
    for (double x = 0; x <= size.width; x += 29) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), rejilla);
    }
    for (double y = 0; y <= size.height; y += 29) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rejilla);
    }
    if (marcas.isEmpty) return;
    final latitudes = marcas.map((p) => p.latitude);
    final longitudes = marcas.map((p) => p.longitude);
    final minLat = latitudes.reduce(math.min);
    final maxLat = latitudes.reduce(math.max);
    final minLng = longitudes.reduce(math.min);
    final maxLng = longitudes.reduce(math.max);
    final pad = 30.0;
    final rangoLat = math.max(maxLat - minLat, 0.00001);
    final rangoLng = math.max(maxLng - minLng, 0.00001);
    final puntos = marcas
        .map(
          (p) => Offset(
            pad + (p.longitude - minLng) / rangoLng * (size.width - 2 * pad),
            size.height -
                pad -
                (p.latitude - minLat) / rangoLat * (size.height - 2 * pad),
          ),
        )
        .toList();
    if (puntos.length >= 3) {
      final ui.Path path = ui.Path();
      path.moveTo(puntos.first.dx, puntos.first.dy);

      for (final punto in puntos.skip(1)) {
        path.lineTo(punto.dx, punto.dy);
      }

      path.close();

      final relleno = Paint()
        ..color = const Color(0xFFD4A73A).withAlpha(75)
        ..style = PaintingStyle.fill;

      final trazoBorde = Paint()
        ..color = colorBorde
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;

      canvas.drawPath(path, relleno);
      canvas.drawPath(path, trazoBorde);
    }
    for (var i = 0; i < puntos.length; i++) {
      final p = puntos[i];
      canvas.drawCircle(p, 20, Paint()..color = const Color(0x553D6B7A));
      canvas.drawCircle(p, 12, Paint()..color = colorPunto);
      final text = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(p.dx - text.width / 2, p.dy - text.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _CuadriculaParcelaPainter oldDelegate) =>
      oldDelegate.marcas != marcas ||
      oldDelegate.oscuro != oscuro ||
      oldDelegate.colorBorde != colorBorde ||
      oldDelegate.colorPunto != colorPunto;
}