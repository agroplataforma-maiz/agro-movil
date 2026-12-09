import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'dart:convert';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:Agromaiz/models/imagen_parcela_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/services/prioridad_conexion_service.dart';
import 'package:Agromaiz/models/parcela_model.dart';
import 'package:Agromaiz/models/ubicacion_model.dart';
import 'dart:io';
import 'package:Agromaiz/repo/imagen_repo.dart';
import 'package:Agromaiz/models/parcela_pendiente_local_model.dart';
import 'package:Agromaiz/repo/parcela_pendiente_local_repo.dart';
import 'package:Agromaiz/models/comunidad_model.dart';
import 'package:Agromaiz/models/germoplasma_model.dart';
import 'package:Agromaiz/models/caracterizacion_maiz_model.dart';
import 'package:Agromaiz/widgets/minificha_germoplasma_widget.dart';

enum _ElementoMapaTipo {
  parcela,
  parcelaPendiente,
  imagen,
  pendiente,
  ubicacion,
  marca,
  germoplasma,
  caracterizacion,
}

class _ElementoMapa {
  final _ElementoMapaTipo tipo;
  final LatLng posicion;
  final ParcelaModel? parcela;
  final ParcelaPendienteLocalModel? parcelaPendiente;
  final ImagenParcelaModel? imagen;
  final UbicacionModel? ubicacion;
  final GermoplasmaModel? germoplasma;
  final CaracterizacionMaizModel? caracterizacion;
  final LatLng? marca;
  final int? indiceMarca;

  const _ElementoMapa({
    required this.tipo,
    required this.posicion,
    this.parcela,
    this.parcelaPendiente,
    this.imagen,
    this.ubicacion,
    this.germoplasma,
    this.caracterizacion,
    this.marca,
    this.indiceMarca,
  });
}

class MapaScreen extends StatefulWidget {
  final String rol;
  final String usuarioId;

  const MapaScreen({super.key, required this.rol, required this.usuarioId});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final MapController _mapController = MapController();

  String _mapaBase = 'basico';
  bool _mostrarFiltroCapas = false;
  bool _cintaInferiorAbierta = false;
  double _alturaCinta = 360;
  int _apartadoCinta = 0;
  bool _mostrarParcelasYMedios = true;
  bool _mostrarPoligonos = true;
  bool _mostrarUbicaciones = false;
  final Map<String, bool> _capasUbicacionesPorTipo = {};
  bool _mostrarCarreteras = false;
  bool _mostrarTerreno3D = false;
  bool _obteniendoUbicacion = false;
  double _zoomActual = 12;
  List<MunicipioModel> _municipios = [];
  MunicipioModel? _municipioSeleccionado;
  MunicipioModel? municipioSeleccionadoDialog;

  LatLng _ubicacionInicial = const LatLng(21.98, -99.05);
  LatLng? _puntoSeleccionado;
  ImagenParcelaModel? _imagenSeleccionada;

  final ApiService _apiService = ApiService();
  List<ImagenParcelaModel> _imagenesPendientes = [];
  final ImagenRepository _imagenRepository = ImagenRepository();
  List<ImagenParcelaModel> _imagenes = [];
  List<ParcelaModel> _parcelas = [];
  List<ParcelaPendienteLocalModel> _parcelasPendientesLocales = [];
  final ParcelaPendienteLocalRepository _parcelaPendienteRepository =
      ParcelaPendienteLocalRepository();
  List<LatLng> _marcaManual = [];
  List<Map<String, dynamic>> _productores = [];
  List<UbicacionModel> _ubicaciones = [];
  bool _cargandoProductores = false;
  bool _cargandoParcelas = false;
  bool _cargandoMedios = false;
  TipoConexion? _tipoConexion;
  ParcelaModel? _parcelaSeleccionada;
  ParcelaPendienteLocalModel? _parcelaPendienteSeleccionada;
  List<GermoplasmaModel> _germoplasmas = [];
  bool _mostrarGermoplasmas = false;
  bool _mostrarCaracterizaciones = false;
  List<CaracterizacionMaizModel> _caracterizaciones = [];

  bool _datosDesdeCache = false;

  Future<List<Map<String, dynamic>>> _leerCache(String tabla) async {
    final ruta = p.join(await getDatabasesPath(), 'Agromaiz.db');
    if (!await databaseExists(ruta)) return [];
    final db = await openDatabase(ruta, singleInstance: false);
    try {
      final existe = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [tabla],
      );
      if (existe.isEmpty) return [];
      return await db.query(tabla);
    } finally {
      await db.close();
    }
  }

  Map<String, dynamic> _filaModelo(Map<String, dynamic> fila) {
    final m = Map<String, dynamic>.from(fila);
    for (final key in [
      'activo',
      'presencia_maiz_nativo',
      'presencia_historica_maiz',
    ]) {
      if (m[key] is int) m[key] = m[key] == 1;
    }
    if (m.containsKey('tags_json')) {
      final raw = m.remove('tags_json');
      try {
        m['tags'] = raw == null ? <String>[] : jsonDecode(raw.toString());
      } catch (_) {
        m['tags'] = <String>[];
      }
    }
    return m;
  }

  Future<void> _cargarCacheMapa() async {
    try {
      final datos = await Future.wait([
        _leerCache('parcelas_offline'),
        _leerCache('ubicaciones_offline'),
        _leerCache('municipios_offline'),
        _leerCache('comunidades_offline'),
        _leerCache('germoplasmas_offline'),
      ]);
      final parcelas = <ParcelaModel>[];
      final ubicaciones = <UbicacionModel>[];
      final municipios = <MunicipioModel>[];
      for (final fila in datos[0]) {
        try {
          parcelas.add(ParcelaModel.fromJson(_filaModelo(fila)));
        } catch (e) {
          debugPrint('Parcela offline no legible: $e');
        }
      }
      for (final fila in datos[1]) {
        try {
          ubicaciones.add(UbicacionModel.fromJson(_filaModelo(fila)));
        } catch (e) {
          debugPrint('Ubicación offline no legible: $e');
        }
      }
      for (final fila in datos[2]) {
        try {
          municipios.add(MunicipioModel.fromJson(_filaModelo(fila)));
        } catch (e) {
          debugPrint('Municipio offline no legible: $e');
        }
      }
      if (!mounted) return;
      setState(() {
        if (parcelas.isNotEmpty) _parcelas = parcelas;
        if (ubicaciones.isNotEmpty) _ubicaciones = ubicaciones;
        if (municipios.isNotEmpty) _municipios = _municipiosUnicos(municipios);
        _datosDesdeCache =
            parcelas.isNotEmpty ||
            ubicaciones.isNotEmpty ||
            municipios.isNotEmpty;
      });
      debugPrint(
        'Mapa offline: ${parcelas.length} parcelas, ${ubicaciones.length} ubicaciones, '
        '${municipios.length} municipios, ${datos[3].length} comunidades, '
        '${datos[4].length} germoplasmas en SQLite.',
      );
    } catch (e) {
      debugPrint('Error leyendo datos offline del mapa: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _inicializarMapa();
  }

  void _mostrarAviso(SnackBar aviso) {
    String mensaje = 'No fue posible completar la operación.';
    final contenido = aviso.content;

    if (contenido is Text && contenido.data != null) {
      mensaje = contenido.data!;
    }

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
                  color: const Color(0xFFEAF1DE),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF5B7F35),
                  size: 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  mensaje,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF26351F),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
          duration: const Duration(milliseconds: 1800),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 18),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          backgroundColor: const Color(0xFFFFFEF9),
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: const BorderSide(color: Color(0xFFDDE5D2)),
          ),
        ),
      );
  }

  bool get _puedeCrearParcela {
    return widget.rol == 'tecnico_campo' || widget.rol == 'productor';
  }

  bool get _conexionPermiteServidor {
    return _tipoConexion == TipoConexion.wifi ||
        _tipoConexion == TipoConexion.cuatroG ||
        _tipoConexion == TipoConexion.cincoG;
  }

  String _crearWktPoligono() {
    if (_marcaManual.length < 3) {
      throw Exception('Se necesitan al menos 3 marcas para crear una parcela.');
    }

    final puntos = _marcaManual.map((punto) {
      return '${punto.longitude} ${punto.latitude}';
    }).toList();

    puntos.add(puntos.first);

    return 'POLYGON((${puntos.join(',')}))';
  }

  UbicacionModel? _obtenerUbicacionParcela(ParcelaModel parcela) {
    if (parcela.ubicacionId == null) {
      return null;
    }

    for (final ubicacion in _ubicaciones) {
      if (ubicacion.id == parcela.ubicacionId) {
        return ubicacion;
      }
    }

    return null;
  }

  Future<void> _cargarImagenesPendientes() async {
    try {
      final pendientes = await _imagenRepository.obtenerImagenesPendientes(
        widget.usuarioId,
      );

      if (!mounted) return;

      setState(() {
        _imagenesPendientes = pendientes;
      });

      print('Imagenes pendientes locales: ${_imagenesPendientes.length}');
    } catch (e) {
      print('Error cargando imagenes pendientes: $e');
    }
  }

  Future<void> _cargarParcelasPendientesLocales() async {
    try {
      final pendientes = await _parcelaPendienteRepository.obtenerPendientes(
        widget.usuarioId,
      );

      if (!mounted) return;

      setState(() {
        _parcelasPendientesLocales = pendientes;
      });

      print(
        'Parcelas pendientes locales: ${_parcelasPendientesLocales.length}',
      );
    } catch (e) {
      print('Error cargando parcelas pendientes locales: $e');
    }
  }

  Future<void> _cargarUbicaciones() async {
    if (!_conexionPermiteServidor) {
      return;
    }

    try {
      print('===== CARGANDO UBICACIONES =====');

      final ubicaciones = await _apiService.obtenerUbicaciones();

      if (!mounted) return;

      setState(() {
        _ubicaciones = ubicaciones;
        _datosDesdeCache = false;
      });

      print('Ubicaciones recibidas: ${ubicaciones.length}');

      for (final ubicacion in ubicaciones) {
        print(
          '${ubicacion.id} - '
          '${ubicacion.nombre} - '
          '${ubicacion.tipoUbicacion} - '
          '${ubicacion.latitud}, '
          '${ubicacion.longitud}',
        );
      }
    } catch (e) {
      print('===== ERROR CARGANDO UBICACIONES =====');
      print(e);

      if (!mounted) return;

      _mostrarAviso(
        SnackBar(content: Text('No se pudieron cargar las ubicaciones: $e')),
      );
    }
  }

  Future<void> _registrarParcela() async {
    if (!_puedeCrearParcela) {
      return;
    }

    if (_marcaManual.length != 4) {
      _mostrarAviso(
        const SnackBar(
          content: Text(
            'Debes colocar exactamente 4 marcas para crear una parcela.',
          ),
        ),
      );
      return;
    }

    String? productorId;
    MunicipioModel? municipioSeleccionadoDialog = _municipioSeleccionado;

    if (widget.rol == 'tecnico_campo' && _productores.isEmpty) {
      _mostrarAviso(
        const SnackBar(
          content: Text(
            'No tienes productores disponibles. Para registrar una parcela debes tener al menos un productor asignado.',
          ),
        ),
      );
      return;
    }

    final datos = await _mostrarFormularioParcela();

    if (datos == null) {
      return;
    }

    if (widget.rol == 'tecnico_campo') {
      productorId = datos['productor_id'];
      if (productorId == null || productorId!.isEmpty) {
        _mostrarAviso(
          const SnackBar(
            content: Text('No se pudo determinar el productor de la parcela.'),
          ),
        );
        return;
      }
    }

    final municipioId = datos['municipio_id'];

    if (municipioId == null) {
      _mostrarAviso(
        const SnackBar(content: Text('El municipio es obligatorio.')),
      );
      return;
    }

    try {
      final poligono = _crearWktPoligono();
      final centro = _obtenerCentroParcela(poligono);

      if (centro == null) {
        _mostrarAviso(
          const SnackBar(
            content: Text('No se pudo calcular el centro de la parcela.'),
          ),
        );
        return;
      }

      final conexionActual = await PrioridadConexionService.instance
          .obtenerTipoConexion();

      if (!mounted) return;

      setState(() {
        _tipoConexion = conexionActual;
        _cargandoParcelas = true;
      });

      if (conexionActual != TipoConexion.wifi &&
          conexionActual != TipoConexion.cuatroG &&
          conexionActual != TipoConexion.cincoG) {
        final ahora = DateTime.now().toIso8601String();
        final parcelaLocal = ParcelaPendienteLocalModel(
          id: 'local_${DateTime.now().microsecondsSinceEpoch}',
          usuarioId: widget.usuarioId,
          rol: widget.rol,
          nombre: datos['nombre'],
          superficieHa: (datos['superficie_ha'] as num?)?.toDouble(),
          sistemaManejoId: datos['sistema_manejo_id'],
          tenencia: datos['tenencia'],
          topografia: datos['topografia'],
          productorId: productorId,
          municipioId: municipioId,
          poligono: poligono,
          densidadPlantasHa: (datos['densidad_plantas_ha'] as num?)?.toDouble(),
          observacionesSitio: datos['observaciones_sitio'],
          descripcionUbicacion: datos['descripcion_ubicacion'],
          latitudCentro: centro.latitude,
          longitudCentro: centro.longitude,
          creadoEn: ahora,
        );

        await _parcelaPendienteRepository.guardar(parcelaLocal);

        if (!mounted) return;

        setState(() {
          _marcaManual.clear();
          _puntoSeleccionado = null;
          _parcelaSeleccionada = null;
          _parcelaPendienteSeleccionada = null;
        });

        await _cargarParcelasPendientesLocales();

        if (!mounted) return;

        _mostrarAviso(
          const SnackBar(
            content: Text(
              'Parcela guardada en el dispositivo. Queda pendiente de sincronizar.',
            ),
          ),
        );
        return;
      }

      final ubicacion = await _apiService.crearUbicacion(
        nombre: datos['nombre'],
        descripcion: datos['descripcion_ubicacion'] ?? '',
        latitud: centro.latitude,
        longitud: centro.longitude,
        municipioId: municipioId,
      );

      final parcela = await _apiService.crearParcela(
        nombre: datos['nombre'],
        superficieHa: datos['superficie_ha'],
        sistemaManejoId: datos['sistema_manejo_id'],
        tenencia: datos['tenencia'],
        topografia: datos['topografia'],
        productorId: productorId,
        ubicacionId: ubicacion.id,
        poligono: poligono,
        densidadPlantasHa: datos['densidad_plantas_ha'],
        observacionesSitio: datos['observaciones_sitio'],
      );

      final parcelaId = parcela['id']?.toString();

      if (parcelaId == null || parcelaId.isEmpty) {
        throw ErrorServidorException(
          'El servidor creo la parcela pero no devolvio su ID.',
        );
      }

      await _apiService.asignarUbicacionParcela(
        parcelaId: parcelaId,
        ubicacionId: ubicacion.id,
      );

      if (!mounted) return;

      setState(() {
        _marcaManual.clear();
        _puntoSeleccionado = null;
        _parcelaSeleccionada = null;
        _parcelaPendienteSeleccionada = null;
      });

      await Future.wait([_cargarParcelas(), _cargarUbicaciones()]);

      if (!mounted) return;

      _mostrarAviso(
        const SnackBar(
          content: Text('Parcela y ubicacion registradas correctamente.'),
        ),
      );
    } catch (e) {
      print('========== ERROR REGISTRANDO PARCELA ==========');
      print(e);
      print('==============================================');

      if (!mounted) return;

      _mostrarAviso(
        SnackBar(content: Text('No se pudo registrar la parcela: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargandoParcelas = false;
        });
      }
    }
  }

  Future<void> _cargarProductores() async {
    if (_cargandoProductores || widget.rol != 'tecnico_campo') return;

    setState(() {
      _cargandoProductores = true;
    });

    try {
      if (!_conexionPermiteServidor) {
        final productoresLocales = await _parcelaPendienteRepository
            .obtenerProductoresDisponibles(widget.usuarioId);

        if (!mounted) return;

        setState(() {
          _productores = productoresLocales;
        });

        return;
      }

      final respuestaProductores = await _apiService.obtenerProductores();

      final List<Map<String, dynamic>> todosLosProductores = [];

      if (respuestaProductores is List) {
        for (final productor in respuestaProductores) {
          if (productor is Map<String, dynamic>) {
            todosLosProductores.add(productor);
          }
        }
      }

      final tecnicos = await _apiService.obtenerTecnicos();

      Map<String, dynamic>? tecnicoActual;

      for (final tecnico in tecnicos) {
        if (tecnico['user_id']?.toString() == widget.usuarioId) {
          tecnicoActual = tecnico;
          break;
        }
      }

      if (tecnicoActual == null) {
        throw Exception(
          'No se encontro el registro de tecnico de campo asociado al usuario.',
        );
      }

      final tecnicoCampoId = tecnicoActual['id']?.toString();

      if (tecnicoCampoId == null || tecnicoCampoId.isEmpty) {
        throw Exception('El tecnico de campo no tiene un ID valido.');
      }

      final productoresAsignadosIds = await _apiService
          .obtenerProductoresAsignadosATecnico(tecnicoCampoId);

      final productoresFiltrados = todosLosProductores.where((productor) {
        final productorId = productor['id']?.toString();
        return productorId != null &&
            productoresAsignadosIds.contains(productorId);
      }).toList();

      await _parcelaPendienteRepository.guardarProductoresDisponibles(
        widget.usuarioId,
        productoresFiltrados,
      );

      if (!mounted) return;

      setState(() {
        _productores = productoresFiltrados;
      });
    } catch (e) {
      print('Error cargando productores asignados: $e');

      if (!mounted) return;

      final productoresLocales = await _parcelaPendienteRepository
          .obtenerProductoresDisponibles(widget.usuarioId);

      if (!mounted) return;

      setState(() {
        _productores = productoresLocales;
      });

      if (productoresLocales.isEmpty) {
        _mostrarAviso(
          const SnackBar(
            content: Text(
              'No se pudieron cargar los productores asignados y no hay productores guardados en el dispositivo.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _cargandoProductores = false;
        });
      }
    }
  }

  String _nombreProductor(String? productorId) {
    if (productorId == null || productorId.isEmpty) {
      return widget.rol == 'productor'
          ? 'Productor autenticado'
          : 'Productor no disponible';
    }

    for (final productor in _productores) {
      if (productor['id']?.toString() == productorId) {
        final nombre =
            [
                  productor['nombres'],
                  productor['apellido_paterno'],
                  productor['apellido_materno'],
                ]
                .where(
                  (dato) => dato != null && dato.toString().trim().isNotEmpty,
                )
                .join(' ')
                .trim();

        if (nombre.isNotEmpty) {
          return nombre;
        }
      }
    }

    return 'Productor $productorId';
  }

  Future<Map<String, dynamic>?> _mostrarFormularioParcela() async {
    final nombreController = TextEditingController();
    final superficieController = TextEditingController();
    final densidadController = TextEditingController();
    final observacionesController = TextEditingController();
    final descripcionController = TextEditingController();

    int sistemaManejoId = 0;
    String tenencia = 'desconocida';
    String topografia = 'plana';
    String? productorId;

    InputDecoration campo(String label, {String? hint, IconData? icon}) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: icon == null
            ? null
            : Icon(icon, color: const Color(0xFF5B7F35)),
        filled: true,
        fillColor: const Color(0xFFF7F8F1),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFDDE5D2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF5B7F35), width: 1.5),
        ),
      );
    }

    bool recargandoListas = false;

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            Future<void> recargarListas() async {
              if (recargandoListas) return;

              setDialogState(() {
                recargandoListas = true;
              });

              try {
                await _cargarMunicipios();

                if (widget.rol == 'tecnico_campo') {
                  await _cargarProductores();
                }

                if (!mounted) return;

                setDialogState(() {});
                _mostrarAviso(
                  const SnackBar(
                    content: Text(
                      'Listas actualizadas. Tus datos escritos se conservaron.',
                    ),
                  ),
                );
              } finally {
                if (mounted) {
                  setDialogState(() {
                    recargandoListas = false;
                  });
                }
              }
            }

            return AlertDialog(
              backgroundColor: const Color(0xFFFFFEF9),
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              titlePadding: const EdgeInsets.fromLTRB(24, 22, 18, 8),
              contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              actionsPadding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              title: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1DE),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.agriculture,
                      color: Color(0xFF5B7F35),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Registrar parcela',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF25351E),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Recargar listas',
                    onPressed: recargandoListas ? null : recargarListas,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFEAF1DE),
                      foregroundColor: const Color(0xFF5B7F35),
                    ),
                    icon: recargandoListas
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF5B7F35),
                            ),
                          )
                        : const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.rol == 'tecnico_campo') ...[
                        DropdownButtonFormField<String>(
                          value: productorId,
                          decoration: campo(
                            'Productor dueno',
                            icon: Icons.person_outline,
                          ),
                          isExpanded: true,
                          items: _productores.map((productor) {
                            final id = productor['id']?.toString();
                            final nombre =
                                [
                                      productor['nombres'],
                                      productor['apellido_paterno'],
                                      productor['apellido_materno'],
                                    ]
                                    .where(
                                      (dato) =>
                                          dato != null &&
                                          dato.toString().trim().isNotEmpty,
                                    )
                                    .join(' ')
                                    .trim();
                            return DropdownMenuItem<String>(
                              value: id,
                              child: Text(
                                nombre.isEmpty ? _nombreProductor(id) : nombre,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) =>
                              setDialogState(() => productorId = value),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: nombreController,
                        decoration: campo(
                          'Nombre de la parcela',
                          icon: Icons.grass,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: municipioSeleccionadoDialog?.id,
                        isExpanded: true,
                        decoration: campo(
                          'Municipio',
                          icon: Icons.location_city_outlined,
                        ),
                        items: _municipiosUnicos(_municipios)
                            .map(
                              (municipio) => DropdownMenuItem<int>(
                                value: municipio.id,
                                child: Text(
                                  municipio.nombre,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          setDialogState(() {
                            if (value == null) {
                              municipioSeleccionadoDialog = null;
                            } else {
                              for (final municipio in _municipios) {
                                if (municipio.id == value) {
                                  municipioSeleccionadoDialog = municipio;
                                  break;
                                }
                              }
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: descripcionController,
                        maxLines: 3,
                        decoration: campo(
                          'Descripcion de la ubicacion',
                          hint: 'Descripcion de la ubicacion de la parcela',
                          icon: Icons.notes_outlined,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: superficieController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: campo(
                          'Superficie (ha)',
                          icon: Icons.square_foot,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: sistemaManejoId,
                        decoration: campo(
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
                          DropdownMenuItem(value: 2, child: Text('Organico')),
                        ],
                        onChanged: (value) {
                          if (value != null)
                            setDialogState(() => sistemaManejoId = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: tenencia,
                        decoration: campo(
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
                        onChanged: (value) {
                          if (value != null)
                            setDialogState(() => tenencia = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: topografia,
                        decoration: campo(
                          'Topografia',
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
                        onChanged: (value) {
                          if (value != null)
                            setDialogState(() => topografia = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: densidadController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: campo(
                          'Densidad de plantas/ha',
                          icon: Icons.format_list_numbered,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: observacionesController,
                        maxLines: 3,
                        decoration: campo(
                          'Observaciones',
                          icon: Icons.chat_bubble_outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF65705E),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    if (widget.rol == 'tecnico_campo' && productorId == null) {
                      _mostrarAviso(
                        const SnackBar(
                          content: Text(
                            'Selecciona el productor dueno de la parcela.',
                          ),
                        ),
                      );
                      return;
                    }
                    if (nombreController.text.trim().isEmpty) {
                      _mostrarAviso(
                        const SnackBar(
                          content: Text('Ingresa el nombre de la parcela.'),
                        ),
                      );
                      return;
                    }
                    final municipioId = municipioSeleccionadoDialog?.id;
                    if (municipioId == null) {
                      _mostrarAviso(
                        const SnackBar(
                          content: Text('Selecciona un municipio.'),
                        ),
                      );
                      return;
                    }
                    final superficie =
                        double.tryParse(superficieController.text) ?? 0;
                    final densidad =
                        double.tryParse(densidadController.text) ?? 0;
                    Navigator.pop(context, {
                      'productor_id': productorId,
                      'nombre': nombreController.text.trim(),
                      'superficie_ha': superficie,
                      'sistema_manejo_id': sistemaManejoId,
                      'tenencia': tenencia,
                      'topografia': topografia,
                      'densidad_plantas_ha': densidad,
                      'observaciones_sitio':
                          observacionesController.text.trim().isEmpty
                          ? null
                          : observacionesController.text.trim(),
                      'municipio_id': municipioId,
                      'descripcion_ubicacion': descripcionController.text
                          .trim(),
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B7F35),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Registrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  List<LatLng> _convertirPoligono(String poligono) {
    if (!poligono.startsWith('POLYGON((') || !poligono.endsWith('))')) {
      return [];
    }

    try {
      final contenido = poligono.substring(9, poligono.length - 2);
      final coordenadas = contenido.split(',');
      final puntos = <LatLng>[];

      for (final coordenada in coordenadas) {
        final partes = coordenada.trim().split(RegExp(r'\s+'));
        if (partes.length < 2) return [];
        final longitud = double.tryParse(partes[0]);
        final latitud = double.tryParse(partes[1]);
        if (longitud == null || latitud == null) return [];
        puntos.add(LatLng(latitud, longitud));
      }

      return puntos;
    } catch (_) {
      return [];
    }
  }

  LatLng? _obtenerCentroParcela(String poligono) {
    final puntos = _convertirPoligono(poligono);

    if (puntos.length < 3) {
      return null;
    }

    double area = 0;
    double centroLat = 0;
    double centroLng = 0;

    for (int i = 0; i < puntos.length - 1; i++) {
      final actual = puntos[i];
      final siguiente = puntos[i + 1];

      final factor =
          (actual.longitude * siguiente.latitude) -
          (siguiente.longitude * actual.latitude);

      area += factor;

      centroLng += (actual.longitude + siguiente.longitude) * factor;

      centroLat += (actual.latitude + siguiente.latitude) * factor;
    }

    if (area == 0) {
      double lat = 0;
      double lng = 0;

      for (final punto in puntos) {
        lat += punto.latitude;
        lng += punto.longitude;
      }

      return LatLng(lat / puntos.length, lng / puntos.length);
    }

    area *= 0.5;

    centroLng /= (6 * area);
    centroLat /= (6 * area);

    return LatLng(centroLat, centroLng);
  }

  Future<void> _inicializarMapa() async {
    await _cargarCacheMapa();
    final conexion = await PrioridadConexionService.instance
        .obtenerTipoConexion();

    if (!mounted) return;

    setState(() {
      _tipoConexion = conexion;
    });

    final tareas = <Future<void>>[
      _cargarMediosParcela(),
      _cargarImagenesPendientes(),
      _cargarParcelas(),
      _cargarParcelasPendientesLocales(),
      _cargarUbicaciones(),
      _cargarMunicipios(),
    ];

    if (widget.rol == 'tecnico_campo') {
      tareas.add(_cargarProductores());
    }

    await Future.wait(tareas);
    await Future.wait([
      _cargarGermoplasmasMapa(),
      _cargarCaracterizacionesMapa(),
    ]);
  }

  Future<void> _cargarGermoplasmasMapa() async {
    try {
      final filas = await _leerCache('germoplasmas_offline');
      final locales = <GermoplasmaModel>[];
      for (final fila in filas) {
        try {
          locales.add(GermoplasmaModel.fromJson(_filaModelo(fila)));
        } catch (e) {
          debugPrint('Germoplasma local no legible: $e');
        }
      }
      if (mounted && locales.isNotEmpty)
        setState(() => _germoplasmas = locales);
    } catch (e) {
      debugPrint('Caché germoplasma mapa: $e');
    }
    if (!_conexionPermiteServidor) return;
    try {
      final remotos = await _apiService.obtenerGermoplasmas();
      if (mounted) setState(() => _germoplasmas = remotos);
    } catch (e) {
      debugPrint('Germoplasmas mapa sin conexión: $e');
    }
  }

  Future<void> _cargarCaracterizacionesMapa() async {
    if (!_conexionPermiteServidor) return;
    try {
      final registros = await _apiService.obtenerCaracterizacionesMaiz();
      if (mounted) setState(() => _caracterizaciones = registros);
    } catch (e) {
      debugPrint('Caracterizaciones del mapa: $e');
    }
  }

  ParcelaModel? _parcelaCaracterizacion(CaracterizacionMaizModel registro) {
    for (final parcela in _parcelas) {
      if (parcela.id == registro.parcelaId) return parcela;
    }
    return null;
  }

  LatLng? _posicionCaracterizacion(CaracterizacionMaizModel registro) {
    final parcela = _parcelaCaracterizacion(registro);
    if (parcela == null) return null;
    // Se usa exclusivamente la parcela, no la ubicación del germoplasma.
    final ubicacion = _obtenerUbicacionParcela(parcela);
    if (ubicacion != null) return LatLng(ubicacion.latitud, ubicacion.longitud);
    return _obtenerCentroParcela(parcela.poligono);
  }

  String _nombreCaracterizacion(CaracterizacionMaizModel registro) {
    final parcela = _parcelaCaracterizacion(registro);
    final nombre = parcela?.nombre?.trim() ?? '';
    return nombre.isEmpty
        ? 'Caracterización de maíz'
        : 'Caracterización · $nombre';
  }

  String _germoplasmaCaracterizacion(CaracterizacionMaizModel registro) {
    for (final g in _germoplasmas) {
      if (g.id == registro.germoplasmaId) {
        final codigo = g.codigoAccesion?.toString().trim() ?? '';
        final nombre = g.nombreLocal?.toString().trim() ?? '';
        final texto = [codigo, nombre].where((x) => x.isNotEmpty).join(' · ');
        return texto.isEmpty ? 'Germoplasma sin nombre' : texto;
      }
    }
    return 'Germoplasma no disponible';
  }

  Widget _grupoFichaCaracterizacion(
    String titulo,
    IconData icono,
    Map<String, DatoCaracterizacion> datos,
  ) {
    const nombres = <String, String>{
      'numero_hojas': 'Número de hojas',
      'diametro_tallo': 'Diámetro del tallo',
      'numero_hileras': 'Número de hileras',
      'disposicion_granos': 'Disposición de granos',
      'caracteristicas_observadas': 'Características observadas',
      'tamano': 'Tamaño',
      'coloracion': 'Coloración',
    };
    const estados = <String, String>{
      'conocido': 'Conocido',
      'no_registrado': 'No registrado',
      'no_aplica': 'No aplica',
      'pendiente_medicion': 'Pendiente de medición',
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, color: const Color(0xFF386A4D)),
                const SizedBox(width: 9),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(),
            if (datos.isEmpty) const Text('Sin datos registrados'),
            for (final entry in datos.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        nombres[entry.key] ?? entry.key.replaceAll('_', ' '),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        entry.value.estado == 'conocido'
                            ? '${entry.value.valor ?? 'Sin valor'} ${entry.value.unidad ?? ''}'
                                  .trim()
                            : (estados[entry.value.estado] ??
                                  entry.value.estado),
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _abrirFichaCaracterizacion(CaracterizacionMaizModel registro) {
    final posicion = _posicionCaracterizacion(registro);
    if (posicion != null) _mapController.move(posicion, 17);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.78),
      builder: (ctx) => Container(
        height: MediaQuery.sizeOf(ctx).height * 0.80,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(ctx).colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.fact_check_outlined,
                    color: Color(0xFF386A4D),
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Ficha de caracterización',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
                children: [
                  ListTile(
                    leading: const Icon(Icons.landscape_outlined),
                    title: const Text('Parcela'),
                    subtitle: Text(_nombreCaracterizacion(registro)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.spa_outlined),
                    title: const Text('Germoplasma asociado'),
                    subtitle: Text(_germoplasmaCaracterizacion(registro)),
                  ),
                  if (posicion != null)
                    ListTile(
                      leading: const Icon(Icons.place_outlined),
                      title: const Text('Ubicación de la parcela'),
                      subtitle: Text(
                        '${posicion.latitude.toStringAsFixed(6)}, ${posicion.longitude.toStringAsFixed(6)}',
                      ),
                    ),
                  const SizedBox(height: 12),
                  _grupoFichaCaracterizacion(
                    'Planta',
                    Icons.park_outlined,
                    registro.planta,
                  ),
                  _grupoFichaCaracterizacion(
                    'Mazorca',
                    Icons.agriculture_outlined,
                    registro.mazorca,
                  ),
                  _grupoFichaCaracterizacion(
                    'Grano',
                    Icons.grain_outlined,
                    registro.grano,
                  ),
                  if (registro.observacionesGenerales?.trim().isNotEmpty ==
                      true)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.notes_outlined),
                        title: const Text('Observaciones generales'),
                        subtitle: Text(registro.observacionesGenerales!),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  UbicacionModel? _ubicacionDeGermoplasma(GermoplasmaModel germoplasma) {
    for (final u in _ubicaciones) {
      if (u.id?.toString() == germoplasma.ubicacionId) return u;
    }
    return null;
  }

  LatLng? _posicionGermoplasma(GermoplasmaModel germoplasma) {
    final u = _ubicacionDeGermoplasma(germoplasma);
    if (u == null) return null;
    return LatLng(u.latitud, u.longitud);
  }

  Future<Map<String, String>> _etiquetasFichaGermoplasma(
    GermoplasmaModel g,
  ) async {
    final nombres = <String, String>{};
    final consultas = <String, String>{
      'raza': 'catalogos_raza_maiz',
      'color': 'catalogos_color_grano',
      'conservacion': 'catalogos_estado_conservacion',
      'origen': 'catalogos_origen_muestra',
      'comunidad': 'comunidades_offline',
    };
    final ids = <String, String>{
      'raza': g.razaId?.toString() ?? '',
      'color': g.colorGranoId?.toString() ?? '',
      'conservacion': g.estadoConservacionId?.toString() ?? '',
      'origen': g.origenMuestraId?.toString() ?? '',
      'comunidad': g.comunidadId,
    };
    for (final entry in consultas.entries) {
      if (ids[entry.key]!.isEmpty) continue;
      try {
        final filas = await _leerCache(entry.value);
        for (final fila in filas) {
          if ((fila['id'] ?? fila['_id'])?.toString() != ids[entry.key])
            continue;
          for (final campo in [
            'nombre',
            'nombre_raza',
            'nombre_color',
            'descripcion',
            'tipo',
          ]) {
            final valor = fila[campo]?.toString().trim();
            if (valor != null && valor.isNotEmpty) {
              nombres[entry.key] = valor;
              break;
            }
          }
          break;
        }
      } catch (_) {}
    }
    try {
      final comunidades = await _apiService.obtenerComunidades();
      for (final comunidad in comunidades) {
        if (comunidad.id == g.comunidadId) {
          nombres['comunidad'] = comunidad.nombre;
          break;
        }
      }
    } catch (_) {}
    await Future.wait<void>([
      () async {
        try {
          final lista = await _apiService.obtenerRazasMaiz();
          for (final item in lista) {
            if (item.id == g.razaId) {
              nombres['raza'] = item.nombre;
              break;
            }
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final lista = await _apiService.obtenerColoresGrano();
          for (final item in lista) {
            if (item.id == g.colorGranoId) {
              nombres['color'] = item.nombre;
              break;
            }
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final lista = await _apiService.obtenerEstadosConservacion();
          for (final item in lista) {
            if (item.id == g.estadoConservacionId) {
              nombres['conservacion'] = item.nombre;
              break;
            }
          }
        } catch (_) {}
      }(),
      () async {
        try {
          final lista = await _apiService.obtenerTecnicos();
          for (final tecnico in lista) {
            final usuarioId = tecnico['user_id']?.toString();
            final tecnicoId = tecnico['id']?.toString();
            if (g.tecnicoId != usuarioId && g.tecnicoId != tecnicoId) continue;
            for (final campo in [
              'nombre_completo',
              'nombre',
              'nombre_usuario',
              'username',
            ]) {
              final valor = tecnico[campo]?.toString().trim();
              if (valor != null && valor.isNotEmpty) {
                nombres['tecnico'] = valor;
                break;
              }
            }
            break;
          }
        } catch (_) {}
      }(),
    ]);
    return nombres;
  }

  String _extraFichaGermoplasma(GermoplasmaModel g, String campo) {
    try {
      final dynamic registro = g;
      final dynamic valor;
      switch (campo) {
        case 'nombreAsignadoProductor':
          valor = registro.nombreAsignadoProductor;
          break;
        case 'identificador':
          valor = registro.identificador;
          break;
        case 'estado':
          valor = registro.estado;
          break;
        default:
          return '';
      }
      return valor?.toString().trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  void _abrirFichaGermoplasma(GermoplasmaModel g) {
    final ubicacion = _ubicacionDeGermoplasma(g);
    final posicion = _posicionGermoplasma(g);
    if (posicion != null) _mapController.move(posicion, 17);
    final etiquetasFuture = _etiquetasFichaGermoplasma(g);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.78),
      builder: (ctx) {
        final colores = Theme.of(ctx).colorScheme;
        final alto = MediaQuery.sizeOf(ctx).height * 0.80;
        return Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            height: alto,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: colores.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                  child: Row(
                    children: [
                      Container(
                        width: 35,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colores.outlineVariant,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Cerrar ficha',
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                    children: [
                      _fotoGermoplasmaMapa(g),
                      const SizedBox(height: 16),
                      Text(
                        g.nombreLocal.trim().isEmpty
                            ? 'Germoplasma'
                            : g.nombreLocal,
                        style: Theme.of(ctx).textTheme.headlineSmall,
                      ),
                      if ((g.nombreLenguaOrig?.trim().isNotEmpty == true)) ...[
                        const SizedBox(height: 4),
                        Text(
                          g.nombreLenguaOrig!,
                          style: Theme.of(ctx).textTheme.bodyMedium,
                        ),
                      ],
                      if (g.codigoAccesion.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Accesión: ${g.codigoAccesion}',
                          style: TextStyle(
                            color: colores.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FutureBuilder<Map<String, String>>(
                        future: etiquetasFuture,
                        builder: (context, snapshot) {
                          final etiquetas =
                              snapshot.data ?? const <String, String>{};
                          String catalogo(String clave) =>
                              etiquetas[clave] ?? 'No disponible';
                          final asignado = _extraFichaGermoplasma(
                            g,
                            'nombreAsignadoProductor',
                          );
                          final identificador = _extraFichaGermoplasma(
                            g,
                            'identificador',
                          );
                          final estado = _extraFichaGermoplasma(g, 'estado');
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _datoFichaGermoplasma('Datos del germoplasma', [
                                'Nombre local: ${g.nombreLocal}',
                                if (asignado.isNotEmpty)
                                  'Nombre asignado por productor: $asignado',
                                if (identificador.isNotEmpty)
                                  'Identificador: $identificador',
                                if (g.nombreLenguaOrig?.trim().isNotEmpty ==
                                    true)
                                  'Nombre en lengua originaria: ${g.nombreLenguaOrig}',
                                'Código de accesión: ${g.codigoAccesion}',
                                'Raza: ${catalogo('raza')}',
                                'Color de grano: ${catalogo('color')}',
                                'Ciclo vegetativo: ${g.cicloVegetativo.trim().isEmpty ? 'Sin registrar' : g.cicloVegetativo}',
                                'Duración: ${g.duracionDias == 0 ? 'Sin registrar' : '${g.duracionDias} días'}',
                                'Estado de conservación: ${catalogo('conservacion')}',
                                'Origen de la muestra: ${catalogo('origen')}',
                                if (estado.isNotEmpty)
                                  'Estado del registro: $estado',
                                'Fecha de registro: ${g.fechaRegistro.trim().isEmpty ? 'Sin registrar' : g.fechaRegistro}',
                              ]),
                              _datoFichaGermoplasma('Origen y territorio', [
                                'Comunidad: ${catalogo('comunidad')}',
                                if (ubicacion?.nombre.trim().isNotEmpty == true)
                                  'Ubicación: ${ubicacion!.nombre}',
                                if (posicion != null)
                                  'Coordenadas: ${posicion.latitude.toStringAsFixed(5)}, ${posicion.longitude.toStringAsFixed(5)}',
                              ]),
                              _datoFichaGermoplasma('Responsables', [
                                'Técnico responsable: ${catalogo('tecnico')}',
                                'Productor: No disponible',
                              ]),
                              if (g.notas.trim().isNotEmpty)
                                _datoFichaGermoplasma('Observaciones', [
                                  g.notas,
                                ]),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _fotoGermoplasmaMapa(GermoplasmaModel g) {
    final id = g.id;
    if (id == null || id.isEmpty) return _fotoGermoplasmaVacia();
    return FutureBuilder(
      future: _apiService.obtenerImagenesGermoplasma(id),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 190,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final fotos = snapshot.data;
        if (fotos == null || fotos.isEmpty) return _fotoGermoplasmaVacia();
        final url = fotos.first.urlTemporal;
        if (url == null || url.isEmpty) return _fotoGermoplasmaVacia();
        return ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Image.network(
            url,
            height: 225,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fotoGermoplasmaVacia(),
          ),
        );
      },
    );
  }

  Widget _fotoGermoplasmaVacia() => Container(
    height: 190,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer.withOpacity(.4),
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.spa_outlined, size: 52),
        SizedBox(height: 8),
        Text('Fotografía no disponible'),
      ],
    ),
  );

  IconData _iconoDatoGermoplasma(String etiqueta) {
    final campo = etiqueta.toLowerCase();
    if (campo.contains('raza')) return Icons.grass_rounded;
    if (campo.contains('color')) return Icons.palette_outlined;
    if (campo.contains('ciclo')) return Icons.autorenew_rounded;
    if (campo.contains('duración')) return Icons.timelapse_rounded;
    if (campo.contains('conservación')) return Icons.eco_outlined;
    if (campo.contains('muestra')) return Icons.science_outlined;
    if (campo.contains('fecha')) return Icons.event_outlined;
    if (campo.contains('accesión') || campo.contains('identificador')) {
      return Icons.qr_code_rounded;
    }
    if (campo.contains('lengua')) return Icons.translate_rounded;
    if (campo.contains('nombre')) return Icons.local_florist_outlined;
    if (campo.contains('comunidad')) return Icons.groups_outlined;
    if (campo.contains('ubicación') || campo.contains('coordenadas')) {
      return Icons.place_outlined;
    }
    if (campo.contains('técnico')) return Icons.engineering_outlined;
    if (campo.contains('productor')) return Icons.person_outline_rounded;
    if (campo.contains('estado')) return Icons.verified_outlined;
    return Icons.notes_rounded;
  }

  IconData _iconoSeccionGermoplasma(String titulo) {
    if (titulo == 'Datos del germoplasma') return Icons.spa_outlined;
    if (titulo == 'Origen y territorio') return Icons.map_outlined;
    if (titulo == 'Responsables') return Icons.people_outline_rounded;
    return Icons.notes_rounded;
  }

  Widget _datoFichaGermoplasma(String titulo, List<String> datos) {
    if (datos.isEmpty) return const SizedBox.shrink();
    const verde = Color(0xFF5B7F35);
    const oscuro = Color(0xFF25351E);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFEF9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFDDE5D2)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1DE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconoSeccionGermoplasma(titulo),
                  color: verde,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: oscuro,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE6EBDD)),
          const SizedBox(height: 6),
          for (final dato in datos) ...[
            Builder(
              builder: (context) {
                final separador = dato.indexOf(': ');
                final etiqueta = separador >= 0
                    ? dato.substring(0, separador)
                    : '';
                final valor = separador >= 0
                    ? dato.substring(separador + 2)
                    : dato;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 35,
                        height: 35,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F4E9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _iconoDatoGermoplasma(etiqueta),
                          size: 19,
                          color: verde,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (etiqueta.isNotEmpty)
                              Text(
                                etiqueta,
                                style: const TextStyle(
                                  color: Color(0xFF77816E),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              valor,
                              style: const TextStyle(
                                color: oscuro,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  List<MunicipioModel> _municipiosEstaticos() {
    return [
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
  }

  List<MunicipioModel> _municipiosUnicos(List<MunicipioModel> municipios) {
    final unicos = <int, MunicipioModel>{};

    for (final municipio in municipios) {
      unicos.putIfAbsent(municipio.id, () => municipio);
    }

    return unicos.values.toList();
  }

  Future<void> _cargarMunicipios() async {
    var puedeConsultar = _conexionPermiteServidor;

    if (!puedeConsultar) {
      try {
        final conexion = await PrioridadConexionService.instance
            .obtenerTipoConexion();

        if (mounted) {
          setState(() {
            _tipoConexion = conexion;
          });
        }

        puedeConsultar =
            conexion == TipoConexion.wifi ||
            conexion == TipoConexion.cuatroG ||
            conexion == TipoConexion.cincoG;
      } catch (e) {
        print('No se pudo determinar la conexion para municipios: $e');
      }
    }

    if (!puedeConsultar) {
      if (!mounted) return;

      setState(() {
        if (_municipios.isEmpty)
          _municipios = _municipiosUnicos(_municipiosEstaticos());
      });

      print(
        'Municipios cargados desde catalogo estatico: ${_municipios.length}',
      );
      return;
    }

    try {
      final municipios = await _apiService.obtenerMunicipiosComunidades();
      if (!mounted) return;

      setState(() {
        _municipios = _municipiosUnicos(municipios);
      });

      print('Municipios cargados para parcelas: ${municipios.length}');
    } catch (e) {
      print('Error cargando municipios para parcelas: $e');
      if (mounted && _municipios.isEmpty) {
        setState(() => _municipios = _municipiosUnicos(_municipiosEstaticos()));
      }
    }
  }

  List<_ElementoMapa> _elementosParaAgrupar() {
    final elementos = <_ElementoMapa>[];

    if (_mostrarPoligonos) {
      for (final parcela in _parcelas) {
        final centro = _obtenerCentroParcela(parcela.poligono);
        if (centro != null) {
          elementos.add(
            _ElementoMapa(
              tipo: _ElementoMapaTipo.parcela,
              posicion: centro,
              parcela: parcela,
            ),
          );
        }
      }
      for (final parcela in _parcelasPendientesLocales) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.parcelaPendiente,
            posicion: LatLng(parcela.latitudCentro, parcela.longitudCentro),
            parcelaPendiente: parcela,
          ),
        );
      }
    }

    if (_mostrarParcelasYMedios) {
      for (final imagen in _imagenes) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.imagen,
            posicion: LatLng(imagen.latitud, imagen.longitud),
            imagen: imagen,
          ),
        );
      }
      for (final imagen in _imagenesPendientes) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.pendiente,
            posicion: LatLng(imagen.latitud, imagen.longitud),
            imagen: imagen,
          ),
        );
      }
    }

    if (_mostrarUbicaciones) {
      for (final ubicacion in _ubicaciones) {
        if (!_tipoUbicacionVisible(ubicacion.tipoUbicacion)) continue;
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.ubicacion,
            posicion: LatLng(ubicacion.latitud, ubicacion.longitud),
            ubicacion: ubicacion,
          ),
        );
      }
    }

    if (_mostrarGermoplasmas) {
      for (final g in _germoplasmas) {
        final posicion = _posicionGermoplasma(g);
        if (posicion != null)
          elementos.add(
            _ElementoMapa(
              tipo: _ElementoMapaTipo.germoplasma,
              posicion: posicion,
              germoplasma: g,
            ),
          );
      }
    }
    if (_mostrarCaracterizaciones) {
      for (final registro in _caracterizaciones) {
        final posicion = _posicionCaracterizacion(registro);
        if (posicion == null) continue;
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.caracterizacion,
            posicion: posicion,
            caracterizacion: registro,
          ),
        );
      }
    }
    return elementos;
  }

  Widget _listadoElementosActivos() {
    final elementos = _elementosParaAgrupar();
    final secciones =
        <({String titulo, IconData icono, List<_ElementoMapa> items})>[
          (
            titulo: 'Fotografías',
            icono: Icons.photo_library_outlined,
            items: elementos
                .where(
                  (e) =>
                      e.tipo == _ElementoMapaTipo.imagen ||
                      e.tipo == _ElementoMapaTipo.pendiente,
                )
                .toList(),
          ),
          (
            titulo: 'Germoplasma',
            icono: Icons.grass_rounded,
            items: elementos
                .where((e) => e.tipo == _ElementoMapaTipo.germoplasma)
                .toList(),
          ),
          (
            titulo: 'Caracterizaciones',
            icono: Icons.fact_check_outlined,
            items: elementos
                .where((e) => e.tipo == _ElementoMapaTipo.caracterizacion)
                .toList(),
          ),
          (
            titulo: 'Parcelas',
            icono: Icons.crop_square_outlined,
            items: elementos
                .where(
                  (e) =>
                      e.tipo == _ElementoMapaTipo.parcela ||
                      e.tipo == _ElementoMapaTipo.parcelaPendiente,
                )
                .toList(),
          ),
          (
            titulo: 'Ubicaciones',
            icono: Icons.place_outlined,
            items: elementos
                .where((e) => e.tipo == _ElementoMapaTipo.ubicacion)
                .toList(),
          ),
        ];
    if (elementos.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text(
          'No hay elementos visibles. Activa alguna capa para verlos aquí.',
          textAlign: TextAlign.center,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Text(
            'Selecciona un elemento para centrarlo y acercar el mapa.',
            textAlign: TextAlign.center,
          ),
        ),
        for (final seccion in secciones)
          if (seccion.items.isNotEmpty)
            ExpansionTile(
              initiallyExpanded: false,
              leading: Icon(seccion.icono, color: const Color(0xFF5B7F35)),
              title: Text(
                '${seccion.titulo} (${seccion.items.length})',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              tilePadding: const EdgeInsets.symmetric(horizontal: 6),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              children: [
                for (final elemento in seccion.items)
                  ListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    leading: const Icon(Icons.my_location_rounded, size: 19),
                    title: Text(
                      _resumenElemento(elemento).trim().isEmpty
                          ? 'Sin nombre'
                          : _resumenElemento(elemento),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle:
                        elemento.tipo == _ElementoMapaTipo.pendiente ||
                            elemento.tipo == _ElementoMapaTipo.parcelaPendiente
                        ? const Text('Pendiente de sincronización')
                        : null,
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () {
                      setState(() => _cintaInferiorAbierta = false);
                      _mapController.move(elemento.posicion, 17);
                    },
                  ),
              ],
            ),
      ],
    );
  }

  double _distanciaAgrupacionMetros() {
    final distancia = 250000 / (1 << _zoomActual.floor());
    if (distancia < 35) return 35;
    if (distancia > 15000) return 15000;
    return distancia;
  }

  List<List<_ElementoMapa>> _obtenerGruposMapa() {
    final pendientes = _elementosParaAgrupar();
    final grupos = <List<_ElementoMapa>>[];
    final usados = <int>{};
    final distanciaMaxima = _distanciaAgrupacionMetros();

    for (var i = 0; i < pendientes.length; i++) {
      if (usados.contains(i)) continue;

      final grupo = <_ElementoMapa>[pendientes[i]];
      usados.add(i);
      var cambio = true;

      while (cambio) {
        cambio = false;
        for (var j = 0; j < pendientes.length; j++) {
          if (usados.contains(j)) continue;
          final cerca = grupo.any(
            (elemento) =>
                Geolocator.distanceBetween(
                  elemento.posicion.latitude,
                  elemento.posicion.longitude,
                  pendientes[j].posicion.latitude,
                  pendientes[j].posicion.longitude,
                ) <=
                distanciaMaxima,
          );
          if (cerca) {
            grupo.add(pendientes[j]);
            usados.add(j);
            cambio = true;
          }
        }
      }

      grupos.add(grupo);
    }

    return grupos;
  }

  LatLng _centroGrupo(List<_ElementoMapa> grupo) {
    var lat = 0.0;
    var lng = 0.0;
    for (final elemento in grupo) {
      lat += elemento.posicion.latitude;
      lng += elemento.posicion.longitude;
    }
    return LatLng(lat / grupo.length, lng / grupo.length);
  }

  String _resumenElemento(_ElementoMapa elemento) {
    switch (elemento.tipo) {
      case _ElementoMapaTipo.parcela:
        return elemento.parcela?.nombre ?? 'Parcela';
      case _ElementoMapaTipo.parcelaPendiente:
        return elemento.parcelaPendiente?.nombre ?? 'Parcela pendiente';
      case _ElementoMapaTipo.imagen:
        return elemento.imagen?.descripcion ?? 'Foto';
      case _ElementoMapaTipo.pendiente:
        return elemento.imagen?.descripcion ?? 'Foto pendiente';
      case _ElementoMapaTipo.ubicacion:
        return elemento.ubicacion?.nombre.isNotEmpty == true
            ? elemento.ubicacion!.nombre
            : _nombreTipoUbicacion(elemento.ubicacion?.tipoUbicacion ?? '');
      case _ElementoMapaTipo.germoplasma:
        return elemento.germoplasma?.nombreLocal ?? 'Germoplasma';
      case _ElementoMapaTipo.caracterizacion:
        return _nombreCaracterizacion(elemento.caracterizacion!);
      case _ElementoMapaTipo.marca:
        return 'Marca manual';
    }
  }

  void _mostrarListaMapa() {
    final grupos = _obtenerGruposMapa();
    if (grupos.isEmpty) {
      _mostrarAviso(
        const SnackBar(
          content: Text('No hay elementos visibles para mostrar.'),
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            constraints: const BoxConstraints(maxHeight: 600),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFEF9),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.layers_outlined,
                        color: Color(0xFF5B7F35),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          _zoomActual < 13.5
                              ? 'Elementos agrupados en el mapa'
                              : 'Elementos del mapa',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: grupos.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 7),
                    itemBuilder: (context, index) {
                      final grupo = grupos[index];
                      final centro = _centroGrupo(grupo);
                      final esGrupo = grupo.length > 1;
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.pop(context);
                            if (esGrupo) {
                              _mostrarElementosCercanos(grupo);
                            } else {
                              _seleccionarElementoMapa(grupo.first);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F6EF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE0E6D7),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: esGrupo
                                        ? const Color(0xFFEAF1DE)
                                        : const Color(0xFFF0F3EA),
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  child: Icon(
                                    esGrupo
                                        ? Icons.layers_rounded
                                        : _iconoTipoUbicacion(
                                            grupo.first.tipo ==
                                                    _ElementoMapaTipo.ubicacion
                                                ? grupo
                                                          .first
                                                          .ubicacion
                                                          ?.tipoUbicacion ??
                                                      ''
                                                : 'parcela',
                                          ),
                                    color: const Color(0xFF5B7F35),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        esGrupo
                                            ? '${grupo.length} elementos agrupados'
                                            : _resumenElemento(grupo.first),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF26351F),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        esGrupo
                                            ? grupo
                                                  .take(3)
                                                  .map(_resumenElemento)
                                                  .join(' · ')
                                            : 'Toca para seleccionar',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6A7464),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  esGrupo
                                      ? Icons.expand_more
                                      : Icons.chevron_right,
                                  color: const Color(0xFF5B7F35),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _cargarParcelas() async {
    if (_cargandoParcelas) return;

    if (!_conexionPermiteServidor) {
      await _cargarParcelasPendientesLocales();
      return;
    }

    setState(() {
      _cargandoParcelas = true;
    });

    try {
      print('===== CARGANDO PARCELAS =====');

      final parcelas = await _apiService.obtenerParcelas();

      print('Parcelas recibidas en MapaScreen: ${parcelas.length}');

      for (final parcela in parcelas) {
        print('============================================');
        print('Nombre: ${parcela.nombre}');
        print('ID: ${parcela.id}');
        print('Poligono: ${parcela.poligono}');
      }

      if (!mounted) return;

      setState(() {
        _parcelas = parcelas;
        _datosDesdeCache = false;
      });

      print('Parcelas guardadas en _parcelas: ${_parcelas.length}');
    } catch (e, stackTrace) {
      print('===== ERROR CARGANDO PARCELAS =====');
      print(e);
      print(stackTrace);

      if (!mounted) return;

      _mostrarAviso(
        SnackBar(content: Text('No se pudieron cargar las parcelas: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargandoParcelas = false;
        });
      }
    }
  }

  Future<void> _irMiUbicacion() async {
    if (_obteniendoUbicacion) return;

    setState(() {
      _obteniendoUbicacion = true;
    });

    try {
      bool servicioActivo = await Geolocator.isLocationServiceEnabled();

      if (!servicioActivo) {
        if (!mounted) return;

        _mostrarAviso(
          const SnackBar(
            content: Text('Activa la ubicacion de tu dispositivo.'),
          ),
        );

        return;
      }

      LocationPermission permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied ||
          permiso == LocationPermission.deniedForever) {
        if (!mounted) return;

        _mostrarAviso(
          const SnackBar(
            content: Text('No se tiene permiso para acceder a la ubicacion.'),
          ),
        );

        return;
      }

      final Position posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final ubicacion = LatLng(posicion.latitude, posicion.longitude);

      _mapController.move(ubicacion, 16);
    } catch (e) {
      if (!mounted) return;

      _mostrarAviso(
        SnackBar(content: Text('No se pudo obtener la ubicacion: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _obteniendoUbicacion = false;
        });
      }
    }
  }

  Future<void> _cargarMediosParcela() async {
    if (_cargandoMedios) return;
    if (!_conexionPermiteServidor) return;

    setState(() {
      _cargandoMedios = true;
    });

    try {
      final medios = await _apiService.obtenerMediosParcela();

      if (!mounted) return;

      setState(() {
        _imagenes = medios;
      });
    } catch (e) {
      if (!mounted) return;

      _mostrarAviso(
        SnackBar(content: Text('No se pudieron cargar las coordenadas: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargandoMedios = false;
        });
      }
    }
  }

  void _mostrarOpcionMarca(LatLng punto) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFEF9),
              borderRadius: BorderRadius.circular(26),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 24,
                  offset: Offset(0, 8),
                  color: Color(0x33000000),
                ),
              ],
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),
              leading: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF1DE),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.add_location_alt_outlined,
                  color: Color(0xFF5B7F35),
                ),
              ),
              title: const Text(
                'Colocar marca de parcela',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Agrega un punto al trazado de la parcela'),
              trailing: const Icon(
                Icons.chevron_right,
                color: Color(0xFF5B7F35),
              ),
              onTap: () {
                Navigator.pop(context);
                _colocarMarca(punto);
              },
            ),
          ),
        );
      },
    );
  }

  void _colocarMarca(LatLng punto) {
    setState(() {
      _marcaManual.add(punto);
    });
  }

  void _cambiarTipoMapa() {
    setState(() {
      _mostrarTerreno3D = false;
      _mapaBase = _mapaBase == 'satellite' ? 'basico' : 'satellite';
    });
  }

  String _urlMapaBase() {
    switch (_mapaBase) {
      case 'calles':
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
      case 'relieve':
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case 'topografico':
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}';
      case 'satellite':
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case 'basico':
      default:
        return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    }
  }

  void _alternarFiltroCapas() {
    setState(() {
      _mostrarFiltroCapas = !_mostrarFiltroCapas;
    });
  }

  Widget _filtroCapas() {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          color: const Color(0xF7FFFEF9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDCE5D2)),
          boxShadow: const [
            BoxShadow(
              blurRadius: 20,
              offset: Offset(0, 7),
              color: Color(0x40000000),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 3, bottom: 2),
                child: Text(
                  'Capas base',
                  style: TextStyle(
                    color: Color(0xFF356B4F),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _opcionMapa(
                titulo: 'Basico',
                icono: Icons.map_outlined,
                seleccionada: _mapaBase == 'basico',
                onTap: () {
                  setState(() {
                    _mapaBase = 'basico';
                  });
                },
              ),
              _opcionMapa(
                titulo: 'Satelite',
                icono: Icons.satellite_alt_outlined,
                seleccionada: _mapaBase == 'satellite' && !_mostrarTerreno3D,
                onTap: () {
                  setState(() {
                    _mapaBase = 'satellite';
                    _mostrarTerreno3D = false;
                  });
                },
              ),
              _opcionMapa(
                titulo: 'Calles',
                icono: Icons.directions_outlined,
                seleccionada: _mapaBase == 'calles',
                onTap: () {
                  setState(() {
                    _mapaBase = 'calles';
                  });
                },
              ),
              _opcionMapa(
                titulo: 'Relieve 3D',
                icono: Icons.terrain_outlined,
                seleccionada: false,
                habilitada: false,
                estado: 'Proximamente',
                onTap: () {},
              ),
              _opcionMapa(
                titulo: 'Topografico',
                icono: Icons.landscape_outlined,
                seleccionada: _mapaBase == 'topografico',
                onTap: () {
                  setState(() {
                    _mapaBase = 'topografico';
                  });
                },
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.only(left: 3, bottom: 2),
                child: Text(
                  'Capas SIG',
                  style: TextStyle(
                    color: Color(0xFF356B4F),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              _checkCapa(
                titulo: 'Carreteras principales',
                valor: _mostrarCarreteras,
                habilitada: true,
                icono: Icons.directions_car_filled,
                onChanged: (valor) {
                  setState(() {
                    _mostrarCarreteras = valor;
                  });
                },
              ),
              _checkCapa(
                titulo: 'Parcelas y polígonos',
                valor: _mostrarPoligonos,
                habilitada: true,
                icono: Icons.square_outlined,
                onChanged: (valor) {
                  setState(() {
                    _mostrarPoligonos = valor;
                  });
                },
              ),
              _checkCapa(
                titulo: 'Germoplasma',
                valor: _mostrarGermoplasmas,
                habilitada: true,
                icono: Icons.spa,
                onChanged: (valor) =>
                    setState(() => _mostrarGermoplasmas = valor),
              ),
              _checkCapa(
                titulo: 'Caracterizaciones',
                valor: _mostrarCaracterizaciones,
                habilitada: true,
                icono: Icons.fact_check_outlined,
                onChanged: (valor) =>
                    setState(() => _mostrarCaracterizaciones = valor),
              ),
              _checkCapa(
                titulo: 'Fotos y medios de parcela',
                valor: _mostrarParcelasYMedios,
                habilitada: true,
                icono: Icons.camera_alt,
                onChanged: (valor) {
                  setState(() {
                    _mostrarParcelasYMedios = valor;
                  });
                },
              ),
              const Padding(
                padding: EdgeInsets.only(left: 3, top: 4, bottom: 2),
                child: Text(
                  'Ubicaciones por tipo',
                  style: TextStyle(
                    color: Color(0xFF356B4F),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              if (_tiposUbicacionDisponibles.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'No hay ubicaciones disponibles.',
                    style: TextStyle(color: Color(0xFF7B8475), fontSize: 12),
                  ),
                )
              else
                ..._tiposUbicacionDisponibles.map((tipo) {
                  final color = _colorTipoUbicacion(tipo);
                  return _checkCapa(
                    titulo: _nombreTipoUbicacion(tipo),
                    valor: _capasUbicacionesPorTipo[tipo] ?? false,
                    habilitada: true,
                    icono: _iconoTipoUbicacion(tipo),
                    colorIcono: color,
                    onChanged: (valor) {
                      setState(() {
                        _capasUbicacionesPorTipo[tipo] = valor;
                        _mostrarUbicaciones = _capasUbicacionesPorTipo.values
                            .any((visible) => visible);
                      });
                    },
                  );
                }),
              _checkCapa(
                titulo: 'Terreno 3D',
                valor: false,
                habilitada: false,
                estado: 'Proximamente',
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> get _tiposUbicacionDisponibles {
    final tipos = <String>{
      for (final ubicacion in _ubicaciones)
        ubicacion.tipoUbicacion.trim().toLowerCase(),
    }..removeWhere((tipo) => tipo.isEmpty);

    final lista = tipos.toList();
    lista.sort((a, b) {
      int prioridad(String tipo) {
        if (tipo == 'parcela') return 0;
        if (tipo == 'germoplasma') return 1;
        return 2;
      }

      final porPrioridad = prioridad(a).compareTo(prioridad(b));
      if (porPrioridad != 0) return porPrioridad;
      return a.compareTo(b);
    });

    return lista;
  }

  String _nombreTipoUbicacion(String tipo) {
    if (tipo.isEmpty) return 'Sin tipo';
    return tipo[0].toUpperCase() + tipo.substring(1);
  }

  IconData _iconoTipoUbicacion(String tipo) {
    switch (tipo) {
      case 'parcela':
        return Icons.location_on_rounded;
      case 'germoplasma':
        return Icons.eco_rounded;
      case 'comunidad':
        return Icons.groups_rounded;
      default:
        return Icons.place_rounded;
    }
  }

  Color _colorTipoUbicacion(String tipo) {
    switch (tipo) {
      case 'parcela':
        return const Color(0xFF6D9A4A);
      case 'germoplasma':
        return const Color(0xFFE08A2E);
      case 'comunidad':
        return const Color(0xFF3F7F8F);
      default:
        const colores = [
          Color(0xFF7E57C2),
          Color(0xFF3F6FA8),
          Color(0xFFB05A7A),
          Color(0xFF5B8C72),
        ];
        return colores[tipo.hashCode.abs() % colores.length];
    }
  }

  bool _tipoUbicacionVisible(String tipo) {
    return _capasUbicacionesPorTipo[tipo.trim().toLowerCase()] ?? false;
  }

  Widget _opcionMapa({
    required String titulo,
    required IconData icono,
    required bool seleccionada,
    required VoidCallback onTap,
    bool habilitada = true,
    String? estado,
  }) {
    final colorPrincipal = habilitada
        ? const Color(0xFF26351F)
        : const Color(0xFF9AA397);
    final colorIcono = habilitada
        ? const Color(0xFF5B7F35)
        : const Color(0xFFB5BBB2);

    return InkWell(
      onTap: habilitada ? onTap : null,
      borderRadius: BorderRadius.circular(11),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            Icon(
              seleccionada
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: seleccionada ? const Color(0xFFD4A73A) : colorIcono,
              size: 21,
            ),
            const SizedBox(width: 9),
            Icon(icono, color: colorIcono, size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                titulo,
                style: TextStyle(
                  color: colorPrincipal,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (estado != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EDE5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Próximamente',
                  style: TextStyle(
                    color: Color(0xFF7A8278),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _checkCapa({
    required String titulo,
    required bool valor,
    required bool habilitada,
    required ValueChanged<bool> onChanged,
    String? estado,
    IconData? icono,
    Color? colorIcono,
  }) {
    return InkWell(
      onTap: habilitada ? () => onChanged(!valor) : null,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Checkbox(
                value: valor,
                onChanged: habilitada
                    ? (value) => onChanged(value ?? false)
                    : null,
                activeColor: const Color(0xFF5B7F35),
                checkColor: Colors.white,
                side: const BorderSide(color: Color(0xFF9AA397), width: 1.5),
              ),
            ),
            const SizedBox(width: 7),
            if (icono != null) ...[
              Icon(
                icono,
                color: habilitada
                    ? (colorIcono ?? const Color(0xFF5B7F35))
                    : const Color(0xFFB5BBB2),
                size: 19,
              ),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(
                titulo,
                style: TextStyle(
                  color: habilitada
                      ? const Color(0xFF26351F)
                      : const Color(0xFF9AA397),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (estado != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9EDE5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Próximamente',
                  style: TextStyle(
                    color: Color(0xFF7A8278),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _colocarMarcaEnUbicacionActual() async {
    try {
      bool servicioActivo = await Geolocator.isLocationServiceEnabled();

      if (!servicioActivo) {
        _mostrarAviso(
          const SnackBar(content: Text('Activa la ubicacion del dispositivo.')),
        );
        return;
      }

      LocationPermission permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied) {
        _mostrarAviso(
          const SnackBar(
            content: Text('No se concedio permiso para usar la ubicacion.'),
          ),
        );
        return;
      }

      if (permiso == LocationPermission.deniedForever) {
        _mostrarAviso(
          const SnackBar(
            content: Text(
              'El permiso de ubicacion esta bloqueado en la configuracion.',
            ),
          ),
        );
        return;
      }

      final posicion = await Geolocator.getCurrentPosition();

      final punto = LatLng(posicion.latitude, posicion.longitude);

      _colocarMarca(punto);
    } catch (e) {
      _mostrarAviso(
        SnackBar(content: Text('No se pudo obtener la ubicacion actual: $e')),
      );
    }
  }

  void _EliminarMarca(LatLng? punto) {
    setState(() {
      _marcaManual.remove(punto);
      _puntoSeleccionado = null;
    });
  }

  Future<void> _recargarMapaCompleto() async {
    if (_cargandoParcelas || _cargandoMedios) return;

    setState(() {
      _cargandoParcelas = true;
      _cargandoMedios = true;
      _puntoSeleccionado = null;
      _imagenSeleccionada = null;
      _parcelaSeleccionada = null;
      _parcelaPendienteSeleccionada = null;
    });

    try {
      final conexion = await PrioridadConexionService.instance
          .obtenerTipoConexion();

      if (!mounted) return;

      if (conexion == TipoConexion.wifi ||
          conexion == TipoConexion.cuatroG ||
          conexion == TipoConexion.cincoG) {
        final resultados = await Future.wait([
          _apiService.obtenerParcelas(),
          _apiService.obtenerMediosParcela(),
          _imagenRepository.obtenerImagenesPendientes(widget.usuarioId),
          _apiService.obtenerUbicaciones(),
          _apiService.obtenerMunicipiosComunidades(),
        ]);

        if (!mounted) return;

        setState(() {
          _parcelas = resultados[0] as List<ParcelaModel>;
          _imagenes = resultados[1] as List<ImagenParcelaModel>;
          _imagenesPendientes = resultados[2] as List<ImagenParcelaModel>;
          _ubicaciones = resultados[3] as List<UbicacionModel>;
          _municipios = resultados[4] as List<MunicipioModel>;
          _tipoConexion = conexion;
        });
      } else {
        await _cargarParcelasPendientesLocales();
        await _cargarImagenesPendientes();
        if (!mounted) return;
        setState(() {
          _tipoConexion = conexion;
        });
      }

      _mostrarAviso(
        const SnackBar(
          content: Text('Mapa actualizado correctamente.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _mostrarAviso(
        SnackBar(content: Text('No se pudo actualizar el mapa: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargandoParcelas = false;
          _cargandoMedios = false;
        });
      }
    }
  }

  void _mostrarInformacionParcela(ParcelaModel parcela) {
    final ubicacion = _obtenerUbicacionParcela(parcela);

    Widget dato(String label, String value, IconData icon) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8F1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE2E8DA)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFF6B8B45)),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7B8475),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF26351F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.58,
            minChildSize: 0.35,
            maxChildSize: 0.88,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFEF9),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD5DCCB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEAF1DE),
                              borderRadius: BorderRadius.circular(17),
                            ),
                            child: const Icon(
                              Icons.agriculture,
                              color: Color(0xFF5B7F35),
                              size: 27,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              parcela.nombre ?? 'Parcela',
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF26351F),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Ver en mapa',
                            onPressed: () {
                              Navigator.pop(context);
                              _mapController.move(
                                _obtenerCentroParcela(parcela.poligono) ??
                                    _ubicacionInicial,
                                17,
                              );
                            },
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFF5B7F35),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(
                              Icons.center_focus_strong,
                              size: 20,
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFFF0F3EA),
                            ),
                            icon: const Icon(Icons.close, size: 20),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Informacion de la parcela',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF33462B),
                        ),
                      ),
                      const SizedBox(height: 12),
                      dato(
                        'SUPERFICIE',
                        '${parcela.superficieHa ?? 0} ha',
                        Icons.square_foot,
                      ),
                      dato(
                        'TENENCIA',
                        parcela.tenencia ?? 'No especificada',
                        Icons.home_work_outlined,
                      ),
                      dato(
                        'TOPOGRAFIA',
                        parcela.topografia ?? 'No especificada',
                        Icons.terrain_outlined,
                      ),
                      if (parcela.densidadPlantasHa != null)
                        dato(
                          'DENSIDAD',
                          '${parcela.densidadPlantasHa} plantas/ha',
                          Icons.grass,
                        ),
                      if (parcela.observacionesSitio != null &&
                          parcela.observacionesSitio!.isNotEmpty)
                        dato(
                          'OBSERVACIONES',
                          parcela.observacionesSitio!,
                          Icons.notes_outlined,
                        ),
                      if (ubicacion != null) ...[
                        const SizedBox(height: 10),
                        const Text(
                          'Informacion de ubicacion',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF33462B),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (ubicacion.nombre.isNotEmpty)
                          dato(
                            'NOMBRE',
                            ubicacion.nombre,
                            Icons.place_outlined,
                          ),
                        if (ubicacion.descripcion != null &&
                            ubicacion.descripcion!.isNotEmpty)
                          dato(
                            'DESCRIPCION',
                            ubicacion.descripcion!,
                            Icons.description_outlined,
                          ),
                        dato(
                          'LATITUD',
                          ubicacion.latitud.toStringAsFixed(6),
                          Icons.explore_outlined,
                        ),
                        dato(
                          'LONGITUD',
                          ubicacion.longitud.toStringAsFixed(6),
                          Icons.explore_outlined,
                        ),
                        dato(
                          'PRECISION GPS',
                          '${ubicacion.precisionGps ?? 'No disponible'} m',
                          Icons.gps_fixed,
                        ),
                        dato(
                          'ALTITUD',
                          '${ubicacion.altitudM ?? 'No disponible'} m',
                          Icons.height,
                        ),
                        dato(
                          'SISTEMA DE REFERENCIA',
                          ubicacion.sistemaReferencia ?? 'No disponible',
                          Icons.public,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _mostrarInformacionUbicacion(UbicacionModel ubicacion) {
    Widget dato(String label, String value, IconData icon) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F4FA),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0xFFE2D7EF)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: const Color(0xFF7E57C2)),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7B7184),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF26351F),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.5,
            minChildSize: 0.32,
            maxChildSize: 0.82,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFEF9),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD8D0DE),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE4F5),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.location_on,
                              color: Color(0xFF7E57C2),
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Informacion de ubicacion',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF26351F),
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  ubicacion.nombre.isNotEmpty
                                      ? ubicacion.nombre
                                      : 'Ubicacion sin nombre',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF6A7464),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      dato(
                        'NOMBRE',
                        ubicacion.nombre.isNotEmpty
                            ? ubicacion.nombre
                            : 'No disponible',
                        Icons.label_outline,
                      ),
                      dato(
                        'TIPO DE UBICACION',
                        ubicacion.tipoUbicacion.isNotEmpty
                            ? ubicacion.tipoUbicacion
                            : 'No disponible',
                        Icons.category_outlined,
                      ),
                      dato(
                        'LATITUD',
                        ubicacion.latitud.toString(),
                        Icons.north,
                      ),
                      dato(
                        'LONGITUD',
                        ubicacion.longitud.toString(),
                        Icons.east,
                      ),
                      dato(
                        'PRECISION GPS',
                        ubicacion.precisionGps?.toString() ?? 'No disponible',
                        Icons.gps_fixed,
                      ),
                      dato(
                        'ALTITUD',
                        ubicacion.altitudM?.toString() ?? 'No disponible',
                        Icons.height,
                      ),
                      dato(
                        'SISTEMA DE REFERENCIA',
                        ubicacion.sistemaReferencia ?? 'No disponible',
                        Icons.public,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  List<_ElementoMapa> _obtenerElementosCercanos(LatLng punto) {
    const distanciaMaxima = 30.0;
    final elementos = <_ElementoMapa>[];

    for (final parcela in _parcelas) {
      final centro = _obtenerCentroParcela(parcela.poligono);
      if (centro == null) continue;
      if (Geolocator.distanceBetween(
            punto.latitude,
            punto.longitude,
            centro.latitude,
            centro.longitude,
          ) <=
          distanciaMaxima) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.parcela,
            posicion: centro,
            parcela: parcela,
          ),
        );
      }
    }

    for (final parcela in _parcelasPendientesLocales) {
      final posicion = LatLng(parcela.latitudCentro, parcela.longitudCentro);
      if (Geolocator.distanceBetween(
            punto.latitude,
            punto.longitude,
            posicion.latitude,
            posicion.longitude,
          ) <=
          distanciaMaxima) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.parcelaPendiente,
            posicion: posicion,
            parcelaPendiente: parcela,
          ),
        );
      }
    }

    for (final imagen in _imagenes) {
      final posicion = LatLng(imagen.latitud, imagen.longitud);
      if (Geolocator.distanceBetween(
            punto.latitude,
            punto.longitude,
            posicion.latitude,
            posicion.longitude,
          ) <=
          distanciaMaxima) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.imagen,
            posicion: posicion,
            imagen: imagen,
          ),
        );
      }
    }

    for (final imagen in _imagenesPendientes) {
      final posicion = LatLng(imagen.latitud, imagen.longitud);
      if (Geolocator.distanceBetween(
            punto.latitude,
            punto.longitude,
            posicion.latitude,
            posicion.longitude,
          ) <=
          distanciaMaxima) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.pendiente,
            posicion: posicion,
            imagen: imagen,
          ),
        );
      }
    }

    if (_mostrarUbicaciones) {
      for (final ubicacion in _ubicaciones) {
        if (!_tipoUbicacionVisible(ubicacion.tipoUbicacion)) continue;
        final posicion = LatLng(ubicacion.latitud, ubicacion.longitud);
        if (Geolocator.distanceBetween(
              punto.latitude,
              punto.longitude,
              posicion.latitude,
              posicion.longitude,
            ) <=
            distanciaMaxima) {
          elementos.add(
            _ElementoMapa(
              tipo: _ElementoMapaTipo.ubicacion,
              posicion: posicion,
              ubicacion: ubicacion,
            ),
          );
        }
      }
    }

    if (_mostrarGermoplasmas) {
      for (final g in _germoplasmas) {
        final posicion = _posicionGermoplasma(g);
        if (posicion == null) continue;
        if (Geolocator.distanceBetween(
              punto.latitude,
              punto.longitude,
              posicion.latitude,
              posicion.longitude,
            ) <=
            distanciaMaxima) {
          elementos.add(
            _ElementoMapa(
              tipo: _ElementoMapaTipo.germoplasma,
              posicion: posicion,
              germoplasma: g,
            ),
          );
        }
      }
    }

    if (_mostrarCaracterizaciones) {
      for (final registro in _caracterizaciones) {
        final posicion = _posicionCaracterizacion(registro);
        if (posicion == null) continue;
        if (Geolocator.distanceBetween(
              punto.latitude,
              punto.longitude,
              posicion.latitude,
              posicion.longitude,
            ) <=
            distanciaMaxima) {
          elementos.add(
            _ElementoMapa(
              tipo: _ElementoMapaTipo.caracterizacion,
              posicion: posicion,
              caracterizacion: registro,
            ),
          );
        }
      }
    }

    for (int i = 0; i < _marcaManual.length; i++) {
      final marca = _marcaManual[i];
      if (Geolocator.distanceBetween(
            punto.latitude,
            punto.longitude,
            marca.latitude,
            marca.longitude,
          ) <=
          distanciaMaxima) {
        elementos.add(
          _ElementoMapa(
            tipo: _ElementoMapaTipo.marca,
            posicion: marca,
            marca: marca,
            indiceMarca: i + 1,
          ),
        );
      }
    }

    return elementos;
  }

  void _seleccionarElementoMapa(_ElementoMapa elemento) {
    if (elemento.tipo == _ElementoMapaTipo.caracterizacion) {
      _abrirFichaCaracterizacion(elemento.caracterizacion!);
      return;
    }
    if (elemento.tipo == _ElementoMapaTipo.germoplasma) {
      _abrirFichaGermoplasma(elemento.germoplasma!);
      return;
    }
    if (elemento.tipo == _ElementoMapaTipo.ubicacion) {
      _mostrarInformacionUbicacion(elemento.ubicacion!);
      return;
    }

    setState(() {
      switch (elemento.tipo) {
        case _ElementoMapaTipo.parcela:
          final activa = _parcelaSeleccionada?.id == elemento.parcela!.id;
          _parcelaSeleccionada = activa ? null : elemento.parcela;
          _parcelaPendienteSeleccionada = null;
          _puntoSeleccionado = null;
          _imagenSeleccionada = null;
          break;
        case _ElementoMapaTipo.parcelaPendiente:
          final activa =
              _parcelaPendienteSeleccionada?.id ==
              elemento.parcelaPendiente!.id;
          _parcelaPendienteSeleccionada = activa
              ? null
              : elemento.parcelaPendiente;
          _parcelaSeleccionada = null;
          _puntoSeleccionado = null;
          _imagenSeleccionada = null;
          break;
        case _ElementoMapaTipo.imagen:
        case _ElementoMapaTipo.pendiente:
          _imagenSeleccionada = elemento.imagen;
          _puntoSeleccionado = null;
          _parcelaSeleccionada = null;
          _parcelaPendienteSeleccionada = null;
          break;
        case _ElementoMapaTipo.ubicacion:
          break;
        case _ElementoMapaTipo.germoplasma:
        case _ElementoMapaTipo.caracterizacion:
          break;
        case _ElementoMapaTipo.marca:
          _puntoSeleccionado = elemento.marca;
          _imagenSeleccionada = null;
          _parcelaSeleccionada = null;
          _parcelaPendienteSeleccionada = null;
          break;
      }
    });
  }

  void _manejarToqueElementoMapa(LatLng punto) {
    final elementos = _obtenerElementosCercanos(punto);

    if (elementos.length <= 1) {
      if (elementos.isNotEmpty) {
        _seleccionarElementoMapa(elementos.first);
      }
      return;
    }

    _mostrarElementosCercanos(elementos);
  }

  void _mostrarElementosCercanos(List<_ElementoMapa> elementos) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(12),
            constraints: const BoxConstraints(maxHeight: 430),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFEF9),
              borderRadius: BorderRadius.circular(26),
              boxShadow: const [
                BoxShadow(
                  blurRadius: 24,
                  offset: Offset(0, 8),
                  color: Color(0x33000000),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF1DE),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.layers_outlined,
                          color: Color(0xFF5B7F35),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Elementos en esta zona',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF26351F),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Selecciona el elemento que quieres consultar',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6A7464),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                    itemCount: elementos.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final elemento = elementos[index];
                      final esImagen =
                          elemento.tipo == _ElementoMapaTipo.imagen;
                      final esPendiente =
                          elemento.tipo == _ElementoMapaTipo.pendiente;
                      final esParcela =
                          elemento.tipo == _ElementoMapaTipo.parcela;
                      final esParcelaPendiente =
                          elemento.tipo == _ElementoMapaTipo.parcelaPendiente;
                      final esUbicacion =
                          elemento.tipo == _ElementoMapaTipo.ubicacion;

                      final titulo = esParcela
                          ? 'Parcela'
                          : esParcelaPendiente
                          ? 'Parcela pendiente'
                          : esImagen
                          ? 'Foto de parcela'
                          : esPendiente
                          ? 'Foto pendiente'
                          : esUbicacion
                          ? 'Ubicacion'
                          : 'Marca manual ${elemento.indiceMarca}';

                      final subtitulo = esParcela
                          ? (elemento.parcela!.nombre ?? 'Parcela registrada')
                          : esParcelaPendiente
                          ? '${elemento.parcelaPendiente!.nombre} · ${_nombreProductor(elemento.parcelaPendiente!.productorId)}'
                          : esImagen
                          ? 'Imagen subida'
                          : esPendiente
                          ? 'Imagen pendiente'
                          : esUbicacion
                          ? (elemento.ubicacion!.nombre.isNotEmpty
                                ? elemento.ubicacion!.nombre
                                : 'Ubicacion sin nombre')
                          : 'Punto ${elemento.indiceMarca}';

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.pop(context);
                            _seleccionarElementoMapa(elemento);
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F6EF),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE0E6D7),
                              ),
                            ),
                            child: Row(
                              children: [
                                if (esImagen || esPendiente)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: esPendiente
                                        ? Image.file(
                                            File(elemento.imagen!.rutaArchivo),
                                            width: 52,
                                            height: 52,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                _iconoElemento(elemento),
                                          )
                                        : Image.network(
                                            elemento.imagen!.rutaArchivo,
                                            width: 52,
                                            height: 52,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                _iconoElemento(elemento),
                                          ),
                                  )
                                else
                                  _iconoElemento(elemento),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        titulo,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF26351F),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        subtitulo,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF6A7464),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  color: Color(0xFF5B7F35),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _iconoElemento(_ElementoMapa elemento) {
    final esPendiente = elemento.tipo == _ElementoMapaTipo.pendiente;
    final esParcelaPendiente =
        elemento.tipo == _ElementoMapaTipo.parcelaPendiente;
    final esParcela = elemento.tipo == _ElementoMapaTipo.parcela;
    final esMarca = elemento.tipo == _ElementoMapaTipo.marca;
    final esUbicacion = elemento.tipo == _ElementoMapaTipo.ubicacion;

    final color = esPendiente
        ? const Color(0xFF3F7FBF)
        : esParcelaPendiente
        ? const Color(0xFFC58B18)
        : esParcela
        ? const Color(0xFF5B7F35)
        : esMarca
        ? const Color(0xFFD4A73A)
        : esUbicacion
        ? const Color(0xFF7E57C2)
        : const Color(0xFFB96B45);

    final icono = esPendiente || esParcelaPendiente
        ? Icons.cloud_upload_outlined
        : esParcela
        ? Icons.agriculture
        : esMarca || esUbicacion
        ? Icons.location_on_outlined
        : Icons.photo_camera_outlined;

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icono, color: color, size: 26),
    );
  }

  @override
  Widget build(BuildContext context) {
    final seleccion = _parcelaSeleccionada;
    final parcelaPendiente = _parcelaPendienteSeleccionada;

    final ubicacionSeleccionada = seleccion == null
        ? null
        : _obtenerUbicacionParcela(seleccion);

    final esHorizontal =
        MediaQuery.of(context).orientation == Orientation.landscape;

    final theme = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF5F6EF),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF5B7F35),
        primary: const Color(0xFF5B7F35),
        secondary: const Color(0xFFD4A73A),
        surface: const Color(0xFFFFFEF9),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF355326),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF26351F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),
    );

    return Theme(
      data: theme,
      child: Scaffold(
        body: SafeArea(
          top: false,
          bottom: esHorizontal,
          left: esHorizontal,
          right: esHorizontal,

          child: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  onLongPress: (tapPosition, point) =>
                      _mostrarOpcionMarca(point),
                  initialCenter: _ubicacionInicial,
                  initialZoom: 13,
                  onPositionChanged: (position, hasGesture) {
                    final zoom = position.zoom;
                    if ((zoom.floor() - _zoomActual.floor()).abs() >= 1 &&
                        mounted) {
                      setState(() => _zoomActual = zoom);
                    }
                  },
                  minZoom: 3,
                  maxZoom: 18,
                ),
                children: [
                  TileLayer(
                    key: ValueKey('mapa-online-$_mapaBase'),
                    urlTemplate: _urlMapaBase(),
                    userAgentPackageName: 'com.agromaiz.app',
                    maxZoom: 18,
                  ),
                  if (_mostrarCarreteras)
                    TileLayer(
                      urlTemplate:
                          'https://server.arcgisonline.com/ArcGIS/rest/services/Reference/World_Transportation/MapServer/tile/{z}/{y}/{x}',
                      userAgentPackageName: 'com.agromaiz.app',
                    ),
                  if (_mostrarTerreno3D || _mapaBase == 'relieve')
                    TileLayer(
                      urlTemplate:
                          'https://server.arcgisonline.com/ArcGIS/rest/services/Elevation/World_Hillshade/MapServer/tile/{z}/{y}/{x}',
                      tileBuilder: (context, tileWidget, tile) =>
                          Opacity(opacity: 0.38, child: tileWidget),
                      userAgentPackageName: 'com.agromaiz.app',
                    ),
                  if (_mostrarPoligonos)
                    PolygonLayer(
                      polygons: _parcelas
                          .map((parcela) {
                            final puntos = _convertirPoligono(parcela.poligono);
                            final activa = seleccion?.id == parcela.id;
                            if (puntos.length < 3) return null;
                            return Polygon(
                              points: puntos,
                              borderColor: activa
                                  ? const Color(0xFFD4A73A)
                                  : const Color(0xFF6D8F47),
                              borderStrokeWidth: activa ? 4 : 2,
                              color: activa
                                  ? const Color(0xFFD4A73A).withOpacity(0.20)
                                  : const Color(0xFF6D8F47).withOpacity(0.10),
                            );
                          })
                          .whereType<Polygon>()
                          .toList(),
                    ),
                  if (_mostrarPoligonos)
                    PolygonLayer(
                      polygons: _parcelasPendientesLocales
                          .map((parcela) {
                            final puntos = _convertirPoligono(parcela.poligono);
                            if (puntos.length < 3) return null;
                            return Polygon(
                              points: puntos,
                              borderColor: const Color(0xFFE0A52B),
                              borderStrokeWidth: 3,
                              color: const Color(0xFFE0A52B).withOpacity(0.14),
                            );
                          })
                          .whereType<Polygon>()
                          .toList(),
                    ),
                  if (_mostrarPoligonos)
                    PolygonLayer<Object>(
                      polygons: _marcaManual.length >= 3
                          ? <Polygon<Object>>[
                              Polygon<Object>(
                                points: _marcaManual,
                                borderColor: const Color(0xFFD4A73A),
                                borderStrokeWidth: 3,
                                color: const Color(0xFFD4A73A).withAlpha(46),
                              ),
                            ]
                          : <Polygon<Object>>[],
                    ),
                  if (_mostrarUbicaciones)
                    MarkerLayer(
                      markers: _ubicaciones
                          .where(
                            (ubicacion) =>
                                _tipoUbicacionVisible(ubicacion.tipoUbicacion),
                          )
                          .map((ubicacion) {
                            final punto = LatLng(
                              ubicacion.latitud,
                              ubicacion.longitud,
                            );
                            final tipo = ubicacion.tipoUbicacion
                                .trim()
                                .toLowerCase();
                            final color = _colorTipoUbicacion(tipo);
                            final icono = _iconoTipoUbicacion(tipo);
                            return Marker(
                              point: punto,
                              width: 50,
                              height: 58,
                              child: GestureDetector(
                                onTap: () =>
                                    _mostrarInformacionUbicacion(ubicacion),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white,
                                          width: 3,
                                        ),
                                        boxShadow: const [
                                          BoxShadow(
                                            blurRadius: 9,
                                            offset: Offset(0, 4),
                                            color: Color(0x55000000),
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        icono,
                                        color: Colors.white,
                                        size: 25,
                                      ),
                                    ),
                                    Container(
                                      width: 3,
                                      height: 9,
                                      color: color,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          })
                          .toList(),
                    ),
                  if (_mostrarPoligonos)
                    MarkerLayer(
                      markers: _parcelas
                          .map((parcela) {
                            final centro = _obtenerCentroParcela(
                              parcela.poligono,
                            );
                            if (centro == null) return null;
                            final activa = seleccion?.id == parcela.id;
                            return Marker(
                              point: centro,
                              width: activa ? 58 : 48,
                              height: activa ? 58 : 48,
                              child: GestureDetector(
                                onTap: () => _manejarToqueElementoMapa(centro),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  width: activa ? 52 : 44,
                                  height: activa ? 52 : 44,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFFFFFEF9),
                                    border: Border.all(
                                      color: activa
                                          ? const Color(0xFFD4A73A)
                                          : const Color(0xFF5B7F35),
                                      width: activa ? 3 : 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        blurRadius: 10,
                                        offset: Offset(0, 4),
                                        color: Color(0x44000000),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.agriculture,
                                    color: activa
                                        ? const Color(0xFFD4A73A)
                                        : const Color(0xFF5B7F35),
                                    size: activa ? 28 : 23,
                                  ),
                                ),
                              ),
                            );
                          })
                          .whereType<Marker>()
                          .toList(),
                    ),
                  if (_mostrarPoligonos)
                    MarkerLayer(
                      markers: _parcelasPendientesLocales.map((parcela) {
                        final centro = LatLng(
                          parcela.latitudCentro,
                          parcela.longitudCentro,
                        );
                        final activa =
                            _parcelaPendienteSeleccionada?.id == parcela.id;
                        return Marker(
                          point: centro,
                          width: activa ? 58 : 48,
                          height: activa ? 58 : 48,
                          child: GestureDetector(
                            onTap: () => _manejarToqueElementoMapa(centro),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: activa ? 52 : 44,
                              height: activa ? 52 : 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFFFFEF9),
                                border: Border.all(
                                  color: activa
                                      ? const Color(0xFFE0A52B)
                                      : const Color(0xFFC58B18),
                                  width: activa ? 3 : 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                    color: Color(0x44000000),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.cloud_upload_outlined,
                                color: const Color(0xFFC58B18),
                                size: activa ? 28 : 23,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  if (_mostrarParcelasYMedios)
                    MarkerLayer(
                      markers: _imagenes.map((imagen) {
                        final activa = _imagenSeleccionada == imagen;
                        return Marker(
                          point: LatLng(imagen.latitud, imagen.longitud),
                          width: 44,
                          height: 44,
                          child: GestureDetector(
                            onTap: () => _manejarToqueElementoMapa(
                              LatLng(imagen.latitud, imagen.longitud),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFFFFEF9),
                                border: Border.all(
                                  color: activa
                                      ? const Color(0xFFD4A73A)
                                      : const Color(0xFFB96B45),
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                    color: Color(0x44000000),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.photo_camera_outlined,
                                color: const Color(0xFFB96B45),
                                size: 23,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  if (_mostrarParcelasYMedios)
                    MarkerLayer(
                      markers: _imagenesPendientes.map((imagen) {
                        final activa = _imagenSeleccionada == imagen;

                        return Marker(
                          point: LatLng(imagen.latitud, imagen.longitud),
                          width: 48,
                          height: 48,
                          child: GestureDetector(
                            onTap: () => _manejarToqueElementoMapa(
                              LatLng(imagen.latitud, imagen.longitud),
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFFFFEF9),
                                border: Border.all(
                                  color: activa
                                      ? const Color(0xFFD4A73A)
                                      : const Color(0xFF3F7FBF),
                                  width: activa ? 3 : 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    blurRadius: 8,
                                    offset: Offset(0, 3),
                                    color: Color(0x44000000),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.cloud_upload_outlined,
                                color: activa
                                    ? const Color(0xFFD4A73A)
                                    : const Color(0xFF3F7FBF),
                                size: 24,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  if (_mostrarGermoplasmas)
                    MarkerLayer(
                      markers: _germoplasmas
                          .map((g) {
                            final posicion = _posicionGermoplasma(g);
                            if (posicion == null) return null;
                            return Marker(
                              point: posicion,
                              width: 50,
                              height: 52,
                              child: GestureDetector(
                                onTap: () => _abrirFichaGermoplasma(g),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF386A4D),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        blurRadius: 8,
                                        color: Color(0x55000000),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.spa_rounded,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                              ),
                            );
                          })
                          .whereType<Marker>()
                          .toList(),
                    ),
                  if (_mostrarCaracterizaciones)
                    MarkerLayer(
                      markers: _caracterizaciones
                          .map((registro) {
                            final posicion = _posicionCaracterizacion(registro);
                            if (posicion == null) return null;
                            return Marker(
                              point: posicion,
                              width: 48,
                              height: 48,
                              child: GestureDetector(
                                onTap: () =>
                                    _abrirFichaCaracterizacion(registro),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFB77C36),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        blurRadius: 8,
                                        color: Color(0x55000000),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.fact_check_outlined,
                                    color: Colors.white,
                                    size: 25,
                                  ),
                                ),
                              ),
                            );
                          })
                          .whereType<Marker>()
                          .toList(),
                    ),
                  MarkerLayer(
                    markers: _marcaManual.asMap().entries.map((entry) {
                      final punto = entry.value;
                      final indice = entry.key + 1;
                      final seleccionado = _puntoSeleccionado == punto;
                      return Marker(
                        point: punto,
                        width: 44,
                        height: 48,
                        child: GestureDetector(
                          onTap: () => _manejarToqueElementoMapa(punto),
                          child: Column(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: seleccionado
                                      ? const Color(0xFFD4A73A)
                                      : const Color(0xFF5B7F35),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      blurRadius: 7,
                                      offset: Offset(0, 3),
                                      color: Color(0x55000000),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Text(
                                    '$indice',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                              Container(
                                width: 2,
                                height: 8,
                                color: seleccionado
                                    ? const Color(0xFFD4A73A)
                                    : const Color(0xFF5B7F35),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              Positioned(
                right: 294,
                bottom: 92,
                child: _roundAction(
                  icon: _obteniendoUbicacion
                      ? Icons.hourglass_top
                      : Icons.my_location_rounded,
                  onPressed: _obteniendoUbicacion ? null : _irMiUbicacion,
                  loading: _obteniendoUbicacion,
                ),
              ),
              Positioned(
                left: 14,
                top: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xEFFFFEF9),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFFE0E6D7)),
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 12,
                            offset: Offset(0, 4),
                            color: Color(0x26000000),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: const BoxDecoration(
                              color: Color(0xFF6D9A4A),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_parcelas.length + _parcelasPendientesLocales.length} parcelas',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF3D5134),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xF7FFFEF9),
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: const Color(0xFFE0E6D7)),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 16,
                        offset: Offset(0, 5),
                        color: Color(0x33000000),
                      ),
                    ],
                  ),
                  child: IconButton(
                    tooltip: 'Actualizar mapa',
                    onPressed: _cargandoParcelas || _cargandoMedios
                        ? null
                        : _recargarMapaCompleto,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(50, 50),
                      padding: EdgeInsets.zero,
                      foregroundColor: const Color(0xFF3F5B32),
                      backgroundColor: const Color(0xFFFFFEF9),
                      disabledForegroundColor: const Color(0xFF9AA397),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    icon: _cargandoParcelas || _cargandoMedios
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF5B7F35),
                            ),
                          )
                        : const Icon(Icons.refresh_rounded, size: 25),
                  ),
                ),
              ),
              Positioned(
                right: 14,
                bottom: 92,
                left: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_puedeCrearParcela && _marcaManual.length == 4)
                      _extendedAction(
                        icon: Icons.crop_square_rounded,
                        label: _marcaManual.length == 4
                            ? 'Crear parcela'
                            : 'Marcas: ${_marcaManual.length}/4',
                        enabled: _marcaManual.length == 4,
                        onPressed: _marcaManual.length == 4
                            ? _registrarParcela
                            : null,
                        highlighted: _marcaManual.length == 4,
                      ),
                    if (_puedeCrearParcela && _marcaManual.length == 4)
                      const SizedBox(height: 9),
                    _extendedAction(
                      icon: Icons.add_location_alt_outlined,
                      label: 'Marcar ubicacion actual',
                      enabled: true,
                      onPressed: _colocarMarcaEnUbicacionActual,
                    ),
                  ],
                ),
              ),
              if (_puntoSeleccionado != null ||
                  _imagenSeleccionada != null ||
                  _parcelaSeleccionada != null ||
                  _parcelaPendienteSeleccionada != null)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: _puedeCrearParcela ? 126 : 72,
                  child: _selectionCard(
                    seleccion: seleccion,
                    ubicacionSeleccionada: ubicacionSeleccionada,
                  ),
                ),
              Positioned(
                left: esHorizontal ? null : 10,
                right: 10,
                bottom: 10,
                top: esHorizontal ? 10 : null,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final altoDisponible =
                        MediaQuery.sizeOf(context).height - 32;
                    final altoExpandido = _alturaCinta.clamp(
                      150.0,
                      altoDisponible,
                    );
                    final alto = _cintaInferiorAbierta
                        ? altoExpandido
                        : (esHorizontal ? 58.0 : 64.0);
                    return Align(
                      alignment: esHorizontal
                          ? Alignment.centerRight
                          : Alignment.bottomCenter,
                      child: SizedBox(
                        width: esHorizontal ? 220 : double.infinity,
                        height: alto,
                        child: ClipRect(
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xF7FFFEF9),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFFDCE5D2),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  blurRadius: 18,
                                  offset: Offset(0, 5),
                                  color: Color(0x33000000),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onVerticalDragUpdate: (details) {
                                    setState(() {
                                      _cintaInferiorAbierta = true;
                                      _alturaCinta =
                                          (_alturaCinta - details.delta.dy)
                                              .clamp(150.0, altoDisponible);
                                    });
                                  },
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Padding(
                                        padding: EdgeInsets.only(
                                          top: _cintaInferiorAbierta ? 7 : 2,
                                          bottom: _cintaInferiorAbierta ? 3 : 0,
                                        ),
                                        child: Container(
                                          width: 38,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFBEC5B7),
                                            borderRadius: BorderRadius.circular(
                                              9,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _botonCinta(
                                              'Capas',
                                              Icons.layers_outlined,
                                              0,
                                              esHorizontal,
                                              compacto: !_cintaInferiorAbierta,
                                            ),
                                          ),
                                          Expanded(
                                            child: _botonCinta(
                                              'Elementos',
                                              Icons
                                                  .format_list_bulleted_rounded,
                                              1,
                                              esHorizontal,
                                              compacto: !_cintaInferiorAbierta,
                                            ),
                                          ),
                                          IconButton(
                                            visualDensity: _cintaInferiorAbierta
                                                ? VisualDensity.standard
                                                : VisualDensity.compact,
                                            constraints: const BoxConstraints(
                                              minWidth: 34,
                                              minHeight: 34,
                                            ),
                                            padding: EdgeInsets.zero,
                                            tooltip: _cintaInferiorAbierta
                                                ? 'Contraer'
                                                : 'Expandir',
                                            onPressed: () => setState(() {
                                              if (!_cintaInferiorAbierta) {
                                                _alturaCinta =
                                                    MediaQuery.sizeOf(
                                                      context,
                                                    ).height *
                                                    0.75;
                                              }
                                              _cintaInferiorAbierta =
                                                  !_cintaInferiorAbierta;
                                            }),
                                            icon: Icon(
                                              _cintaInferiorAbierta
                                                  ? Icons
                                                        .keyboard_arrow_down_rounded
                                                  : Icons
                                                        .keyboard_arrow_up_rounded,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (_cintaInferiorAbierta)
                                  Expanded(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.fromLTRB(
                                        8,
                                        0,
                                        8,
                                        8,
                                      ),
                                      child: _apartadoCinta == 0
                                          ? _filtroCapas()
                                          : _listadoElementosActivos(),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _botonCinta(
    String texto,
    IconData icono,
    int indice,
    bool horizontal, {
    bool compacto = false,
  }) {
    final seleccionado = _apartadoCinta == indice;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => setState(() {
        _apartadoCinta = indice;
        if (!_cintaInferiorAbierta) {
          _alturaCinta = MediaQuery.sizeOf(context).height * 0.75;
        }
        _cintaInferiorAbierta = true;
      }),
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: compacto ? 1 : (horizontal ? 8 : 10),
          horizontal: 4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icono,
              size: horizontal ? 19 : 21,
              color: seleccionado
                  ? const Color(0xFF5B7F35)
                  : const Color(0xFF687261),
            ),
            const SizedBox(height: 2),
            Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: horizontal ? 10 : 11,
                fontWeight: FontWeight.w800,
                color: seleccionado
                    ? const Color(0xFF355326)
                    : const Color(0xFF687261),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _mapControl({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xF7FFFEF9),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE0E6D7)),
        boxShadow: const [
          BoxShadow(
            blurRadius: 16,
            offset: Offset(0, 5),
            color: Color(0x33000000),
          ),
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }

  Widget _mapButton({required IconData icon, required VoidCallback onPressed}) {
    return SizedBox(
      width: 48,
      height: 46,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: const Color(0xFF3F5B32)),
        splashRadius: 22,
      ),
    );
  }

  Widget _mapDivider() {
    return const SizedBox(
      width: 30,
      child: Divider(height: 1, color: Color(0xFFE1E6DC)),
    );
  }

  Widget _roundAction({
    required IconData icon,
    required VoidCallback? onPressed,
    bool loading = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: const [
          BoxShadow(
            blurRadius: 16,
            offset: Offset(0, 5),
            color: Color(0x44000000),
          ),
        ],
      ),
      child: FloatingActionButton(
        heroTag: 'my_location',
        elevation: 0,
        backgroundColor: const Color(0xFFFFFEF9),
        foregroundColor: const Color(0xFF5B7F35),
        onPressed: onPressed,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF5B7F35),
                ),
              )
            : Icon(icon),
      ),
    );
  }

  Widget _extendedAction({
    required IconData icon,
    required String label,
    required bool enabled,
    required VoidCallback? onPressed,
    bool highlighted = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            blurRadius: 16,
            offset: Offset(0, 5),
            color: Color(0x44000000),
          ),
        ],
      ),
      child: FloatingActionButton.extended(
        heroTag: '${label}_action',
        elevation: 0,
        backgroundColor: enabled
            ? (highlighted ? const Color(0xFF5B7F35) : const Color(0xFFFFFEF9))
            : const Color(0xFFE3E6DE),
        foregroundColor: enabled
            ? (highlighted ? Colors.white : const Color(0xFF3F5B32))
            : const Color(0xFF8A9184),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }

  void _mostrarImagenPantallaCompleta({
    required ImagenParcelaModel imagen,
    required bool esPendiente,
  }) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.94),
      barrierDismissible: true,
      builder: (dialogContext) {
        return Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.0,
                    child: Center(
                      child: esPendiente
                          ? Image.file(
                              File(imagen.rutaArchivo),
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white70,
                                size: 64,
                              ),
                            )
                          : Image.network(
                              imagen.rutaArchivo,
                              fit: BoxFit.contain,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;

                                    return const SizedBox(
                                      width: 42,
                                      height: 42,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    );
                                  },
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.broken_image_outlined,
                                color: Colors.white70,
                                size: 64,
                              ),
                            ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Material(
                    color: Colors.black.withOpacity(0.45),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.50),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'Desliza o pellizca para ampliar la imagen',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _selectionCard({
    required ParcelaModel? seleccion,
    required UbicacionModel? ubicacionSeleccionada,
  }) {
    final esPendiente =
        _imagenSeleccionada != null &&
        _imagenesPendientes.any(
          (imagen) => imagen.id == _imagenSeleccionada!.id,
        );

    return Container(
      constraints: const BoxConstraints(maxHeight: 270),
      decoration: BoxDecoration(
        color: const Color(0xF9FFFEF9),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE0E6D7)),
        boxShadow: const [
          BoxShadow(
            blurRadius: 22,
            offset: Offset(0, 7),
            color: Color(0x44000000),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: _parcelaPendienteSeleccionada != null
            ? Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1D6),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.cloud_upload_outlined,
                      color: Color(0xFFC58B18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'PARCELA PENDIENTE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF9A741D),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _parcelaPendienteSeleccionada!.nombre,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF26351F),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${_parcelaPendienteSeleccionada!.superficieHa ?? 0} ha · Pendiente de sincronizar',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF7B6B4A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Productor: ${_nombreProductor(_parcelaPendienteSeleccionada!.productorId)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF6A7464),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        setState(() => _parcelaPendienteSeleccionada = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              )
            : _parcelaSeleccionada != null
            ? Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF1DE),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.agriculture,
                      color: Color(0xFF5B7F35),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'PARCELA SELECCIONADA',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF7C8973),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _parcelaSeleccionada!.nombre ?? 'Parcela',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF26351F),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (ubicacionSeleccionada != null)
                          Text(
                            '${_parcelaSeleccionada!.superficieHa ?? 0} ha',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6F796A),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Ver en mapa',
                    onPressed: () {
                      final centro = _obtenerCentroParcela(
                        _parcelaSeleccionada!.poligono,
                      );
                      if (centro != null) {
                        _mapController.move(centro, 17);
                      }
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFEAF1DE),
                      foregroundColor: const Color(0xFF5B7F35),
                    ),
                    icon: const Icon(Icons.center_focus_strong, size: 20),
                  ),
                  IconButton(
                    tooltip: 'Información',
                    onPressed: () =>
                        _mostrarInformacionParcela(_parcelaSeleccionada!),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF5B7F35),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.info_outline, size: 20),
                  ),
                  IconButton(
                    onPressed: () =>
                        setState(() => _parcelaSeleccionada = null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              )
            : _imagenSeleccionada != null
            ? SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          esPendiente
                              ? Icons.cloud_upload_outlined
                              : Icons.photo_camera_outlined,
                          color: esPendiente
                              ? const Color(0xFF3F7FBF)
                              : const Color(0xFFB96B45),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            esPendiente
                                ? 'Foto pendiente de sincronizar'
                                : 'Foto de parcela',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF26351F),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _imagenSeleccionada = null;
                            });
                          },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (esPendiente)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF3FA),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFC8DDED)),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.cloud_upload_outlined,
                              size: 18,
                              color: Color(0xFF3F7FBF),
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Esta foto permanece guardada en el dispositivo y se sincronizara cuando haya conexion disponible.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF42617A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    GestureDetector(
                      onTap: () => _mostrarImagenPantallaCompleta(
                        imagen: _imagenSeleccionada!,
                        esPendiente: esPendiente,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Stack(
                          children: [
                            esPendiente
                                ? Image.file(
                                    File(_imagenSeleccionada!.rutaArchivo),
                                    width: double.infinity,
                                    height: 145,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const SizedBox(
                                        height: 145,
                                        child: Center(
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            size: 40,
                                            color: Color(0xFF8A9184),
                                          ),
                                        ),
                                      );
                                    },
                                  )
                                : Image.network(
                                    _imagenSeleccionada!.rutaArchivo,
                                    width: double.infinity,
                                    height: 145,
                                    fit: BoxFit.cover,
                                    loadingBuilder:
                                        (context, child, loadingProgress) {
                                          if (loadingProgress == null) {
                                            return child;
                                          }

                                          return const SizedBox(
                                            height: 145,
                                            child: Center(
                                              child: CircularProgressIndicator(
                                                color: Color(0xFF5B7F35),
                                              ),
                                            ),
                                          );
                                        },
                                    errorBuilder: (context, error, stackTrace) {
                                      return const SizedBox(
                                        height: 145,
                                        child: Center(
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            size: 40,
                                            color: Color(0xFF8A9184),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.55),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.fullscreen_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                    SizedBox(width: 5),
                                    Text(
                                      'Ver completa',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_imagenSeleccionada!.descripcion != null &&
                        _imagenSeleccionada!.descripcion!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Descripcion: ${_imagenSeleccionada!.descripcion}'),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'Latitud: ${_imagenSeleccionada!.latitud.toStringAsFixed(6)}',
                    ),
                    Text(
                      'Longitud: ${_imagenSeleccionada!.longitud.toStringAsFixed(6)}',
                    ),
                  ],
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF1DE),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.location_on_outlined,
                          color: Color(0xFF5B7F35),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Marca manual',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF26351F),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            setState(() => _puntoSeleccionado = null),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Latitud: ${_puntoSeleccionado!.latitude.toStringAsFixed(6)}',
                    style: const TextStyle(color: Color(0xFF626C5C)),
                  ),
                  Text(
                    'Longitud: ${_puntoSeleccionado!.longitude.toStringAsFixed(6)}',
                    style: const TextStyle(color: Color(0xFF626C5C)),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _EliminarMarca(_puntoSeleccionado),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF9A4F3D),
                        side: const BorderSide(color: Color(0xFFE2C4BC)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Eliminar marca'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}