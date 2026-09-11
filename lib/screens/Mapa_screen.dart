import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:agromaiz/models/imagen_parcela_model.dart';
import 'package:agromaiz/services/api_service.dart';
import 'package:agromaiz/services/prioridad_conexion_service.dart';
import 'package:agromaiz/models/parcela_model.dart';

class MapaScreen extends StatefulWidget {
  final String rol;
  const MapaScreen({super.key, required this.rol});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  final MapController _mapController = MapController();
  final posicion = Geolocator.getCurrentPosition();

  bool _satellite = false;
  bool _obteniendoUbicacion = false;

  final LatLng _ubicacionInicial = const LatLng(21.98, -99.05);
  LatLng? _puntoSeleccionado;
  ImagenParcelaModel? _imagenSeleccionada;

  final ApiService _apiService = ApiService();
  List<ImagenParcelaModel> _imagenes = [];
  List<ParcelaModel> _parcelas = [];
  List<LatLng> _marcaManual = [];
  List<Map<String, dynamic>> _productores = [];
  bool _cargandoProductores = false;
  bool _cargandoParcelas = false;
  bool _cargandoMedios = false;
  TipoConexion? _tipoConexion;

  @override
  void initState() {
    super.initState();
    _inicializarMapa();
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

  Future<void> _registrarParcela() async {
    if (_marcaManual.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Debes colocar exactamente 4 marcas para crear una parcela.',
          ),
        ),
      );
      return;
    }

    if (_productores.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No hay productores disponibles para asignar la parcela.',
          ),
        ),
      );
      return;
    }

    final datos = await _mostrarFormularioParcela();

    if (datos == null) {
      return;
    }

    try {
      final poligono = _crearWktPoligono();

      print('========== POLIGONO A ENVIAR ==========');
      print(poligono);
      print('========================================');

      setState(() {
        _cargandoParcelas = true;
      });

      final respuesta = await _apiService.crearParcela(
        nombre: datos['nombre'],
        superficieHa: datos['superficie_ha'],
        sistemaManejoId: datos['sistema_manejo_id'],
        tenencia: datos['tenencia'],
        topografia: datos['topografia'],
        productorId: datos['productor_id'],
        ubicacionId: null,
        poligono: poligono,
        densidadPlantasHa: datos['densidad_plantas_ha'],
        observacionesSitio: datos['observaciones_sitio'],
      );

      if (!mounted) return;

      print('========== PARCELA CREADA ==========');
      print(respuesta);
      print('====================================');

      setState(() {
        _marcaManual.clear();
        _puntoSeleccionado = null;
      });

      await _cargarParcelas();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Parcela registrada correctamente.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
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
    if (_cargandoProductores) return;

    setState(() {
      _cargandoProductores = true;
    });

    try {
      final respuesta = await _apiService.obtenerProductores();

      if (!mounted) return;

      final List<Map<String, dynamic>> productores = [];

      if (respuesta is List) {
        for (final productor in respuesta) {
          if (productor is Map<String, dynamic>) {
            productores.add(productor);
          }
        }
      }

      setState(() {
        _productores = productores;
      });

      print('========== PRODUCTORES ==========');
      print('Total: ${_productores.length}');

      for (final productor in _productores) {
        print(
          '${productor['id']} - '
          '${productor['nombres']} '
          '${productor['apellido_paterno']} '
          '${productor['apellido_materno']}',
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudieron cargar los productores: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _cargandoProductores = false;
        });
      }
    }
  }

  Future<Map<String, dynamic>?> _mostrarFormularioParcela() async {
    final nombreController = TextEditingController();
    final superficieController = TextEditingController();
    final densidadController = TextEditingController();
    final observacionesController = TextEditingController();

    int sistemaManejoId = 0;
    String tenencia = 'desconocida';
    String topografia = 'plana';
    String? productorId;

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Registrar parcela'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      value: productorId,
                      decoration: const InputDecoration(
                        labelText: 'Productor dueño',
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
                                .join(' ');

                        return DropdownMenuItem<String>(
                          value: id,
                          child: Text(
                            nombre.isEmpty ? 'Sin nombre' : nombre,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          productorId = value;
                        });
                      },
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de la parcela',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: superficieController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Superficie (ha)',
                      ),
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<int>(
                      value: sistemaManejoId,
                      decoration: const InputDecoration(
                        labelText: 'Sistema de manejo',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 0,
                          child: Text('Sin especificar'),
                        ),
                        DropdownMenuItem(value: 1, child: Text('Convencional')),
                        DropdownMenuItem(value: 2, child: Text('Organico')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            sistemaManejoId = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      value: tenencia,
                      decoration: const InputDecoration(labelText: 'Tenencia'),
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
                        if (value != null) {
                          setDialogState(() {
                            tenencia = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      value: topografia,
                      decoration: const InputDecoration(
                        labelText: 'Topografia',
                      ),
                      items: const [
                        DropdownMenuItem(value: 'plana', child: Text('Plana')),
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
                        if (value != null) {
                          setDialogState(() {
                            topografia = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: densidadController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Densidad de plantas/ha',
                      ),
                    ),

                    const SizedBox(height: 12),

                    TextField(
                      controller: observacionesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Observaciones',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (productorId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Selecciona el productor dueño de la parcela.',
                          ),
                        ),
                      );
                      return;
                    }

                    if (nombreController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Ingresa el nombre de la parcela.'),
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
                    });
                  },
                  child: const Text('Registrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  List<LatLng> _convertirPoligono(String poligono) {
    print('===== CONVIRTIENDO POLIGONO =====');
    print('WKT recibido: $poligono');

    if (!poligono.startsWith('POLYGON((') || !poligono.endsWith('))')) {
      print('ERROR: El poligono no tiene formato POLYGON esperado');
      return [];
    }

    final contenido = poligono.substring(9, poligono.length - 2);

    print('Contenido extraído: $contenido');

    final coordenadas = contenido.split(',');

    print('Cantidad de coordenadas: ${coordenadas.length}');

    final puntos = coordenadas.map((coordenada) {
      final partes = coordenada.trim().split(RegExp(r'\s+'));

      print('Coordenada: $coordenada');
      print('Partes: $partes');

      final longitud = double.parse(partes[0]);
      final latitud = double.parse(partes[1]);

      return LatLng(latitud, longitud);
    }).toList();

    print('LatLng generados: $puntos');

    return puntos;
  }

  Future<void> _inicializarMapa() async {
    final conexion = await PrioridadConexionService.instance
        .obtenerTipoConexion();

    if (!mounted) return;

    setState(() {
      _tipoConexion = conexion;
    });

    await Future.wait([
      _cargarMediosParcela(),
      _cargarParcelas(),
      _cargarProductores(),
    ]);
  }

  Future<void> _cargarParcelas() async {
    if (_cargandoParcelas) return;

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
        print('Polígono: ${parcela.poligono}');
      }

      if (!mounted) return;

      setState(() {
        _parcelas = parcelas;
      });

      print('Parcelas guardadas en _parcelas: ${_parcelas.length}');
    } catch (e, stackTrace) {
      print('===== ERROR CARGANDO PARCELAS =====');
      print(e);
      print(stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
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

        ScaffoldMessenger.of(context).showSnackBar(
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

        ScaffoldMessenger.of(context).showSnackBar(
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

      ScaffoldMessenger.of(context).showSnackBar(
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

      ScaffoldMessenger.of(context).showSnackBar(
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
      builder: (context) {
        return SafeArea(
          child: ListTile(
            leading: const Icon(Icons.coronavirus, color: Colors.blue),
            title: const Text('Colocar marca de parcela'),
            onTap: () {
              Navigator.pop(context);
              _colocarMarca(punto);
            },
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
      _satellite = !_satellite;
    });
  }

  Future<void> _colocarMarcaEnUbicacionActual() async {
    try {
      bool servicioActivo = await Geolocator.isLocationServiceEnabled();

      if (!servicioActivo) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Activa la ubicacion del dispositivo.')),
        );
        return;
      }

      LocationPermission permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se concedio permiso para usar la ubicacion.'),
          ),
        );
        return;
      }

      if (permiso == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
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
      ScaffoldMessenger.of(context).showSnackBar(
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Mapa - ${_tipoConexion?.name ?? 'detectando...'}'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              onLongPress: (tapPosition, point) {
                _mostrarOpcionMarca(point);
              },
              initialCenter: _ubicacionInicial,
              initialZoom: 12,
              minZoom: 3,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: _satellite
                    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                    : 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Topo_Map/MapServer/tile/{z}/{y}/{x}',
                userAgentPackageName: 'com.agromaiz.app',
              ),
              PolygonLayer(
                polygons: _parcelas
                    .map((parcela) {
                      final puntos = _convertirPoligono(parcela.poligono);

                      print(
                        'POLIGONO ${parcela.nombre}: '
                        '${puntos.length} puntos',
                      );

                      if (puntos.length < 3) {
                        print('POLIGONO DESCARTADO');
                        return null;
                      }

                      return Polygon(
                        points: puntos,
                        borderColor: const Color.fromARGB(255, 17, 99, 16),
                        borderStrokeWidth: 3,
                        color: Colors.transparent.withOpacity(0.25),
                        label: parcela.nombre ?? 'Parcela',
                      );
                    })
                    .whereType<Polygon>()
                    .toList(),
              ),
              MarkerLayer(
                markers: _imagenes.map((imagen) {
                  return Marker(
                    point: LatLng(imagen.latitud, imagen.longitud),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _imagenSeleccionada = imagen;
                          _puntoSeleccionado = null;
                        });
                      },
                      child: const Icon(
                        Icons.location_on,
                        size: 40,
                        color: Colors.red,
                      ),
                    ),
                  );
                }).toList(),
              ),
              MarkerLayer(
                markers: _marcaManual.map((punto) {
                  return Marker(
                    point: punto,
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _puntoSeleccionado = punto;
                        });
                      },
                      child: const Icon(
                        Icons.flag,
                        size: 40,
                        color: Colors.blue,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),

          Positioned(
            right: 16,
            top: 3,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'zoom_in',
                  backgroundColor: Colors.white,
                  onPressed: () {
                    final zoom = _mapController.camera.zoom;

                    _mapController.move(_mapController.camera.center, zoom + 1);
                  },
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_out',
                  backgroundColor: Colors.white,
                  onPressed: () {
                    final zoom = _mapController.camera.zoom;

                    _mapController.move(_mapController.camera.center, zoom - 1);
                  },
                  child: const Icon(Icons.remove),
                ),
              ],
            ),
          ),

          Positioned(
            right: 16,
            top: 110,
            child: FloatingActionButton.small(
              heroTag: 'map_type',
              backgroundColor: Colors.white,
              onPressed: _cambiarTipoMapa,
              child: Icon(_satellite ? Icons.map : Icons.satellite_alt),
            ),
          ),

          Positioned(
            right: 16,
            bottom: 80,
            child: FloatingActionButton(
              heroTag: 'my_location',
              backgroundColor: Colors.white,
              onPressed: _obteniendoUbicacion ? null : _irMiUbicacion,
              child: _obteniendoUbicacion
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FloatingActionButton.extended(
                  heroTag: 'create_parcela',
                  backgroundColor: _marcaManual.length == 4
                      ? Colors.white
                      : Colors.grey.shade300,
                  onPressed: _marcaManual.length == 4
                      ? _registrarParcela
                      : null,
                  icon: const Icon(Icons.crop_square),
                  label: Text(
                    _marcaManual.length == 4
                        ? 'Crear parcela'
                        : 'Marcas: ${_marcaManual.length}/4',
                  ),
                ),

                const SizedBox(height: 10),

                FloatingActionButton.extended(
                  heroTag: 'add_current_location',
                  backgroundColor: Colors.white,
                  onPressed: _colocarMarcaEnUbicacionActual,
                  icon: const Icon(Icons.add_location_alt),
                  label: const Text('Colocar marca en ubicacion actual'),
                ),
              ],
            ),
          ),

          if (_puntoSeleccionado != null || _imagenSeleccionada != null)
            Positioned(
              left: 20,
              right: 20,
              bottom: 80,
              child: Card(
                elevation: 8,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: _imagenSeleccionada != null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.photo, color: Colors.red),
                                const SizedBox(width: 5),
                                const Expanded(
                                  child: Text(
                                    'Foto de parcela',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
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

                            const Divider(),

                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _imagenSeleccionada!.rutaArchivo,
                                width: double.infinity,
                                height: 180,
                                fit: BoxFit.cover,
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                      if (loadingProgress == null) {
                                        return child;
                                      }

                                      return const SizedBox(
                                        height: 200,
                                        child: Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      );
                                    },
                                errorBuilder: (context, error, stackTrace) {
                                  return const SizedBox(
                                    height: 220,
                                    child: Center(
                                      child: Icon(Icons.broken_image, size: 40),
                                    ),
                                  );
                                },
                              ),
                            ),

                            const SizedBox(height: 10),

                            Text(
                              'Archivo: ${_imagenSeleccionada!.nombreArchivo}',
                            ),

                            const SizedBox(height: 5),

                            if (_imagenSeleccionada!.descripcion != null)
                              Text(
                                'Descripcion: '
                                '${_imagenSeleccionada!.descripcion}',
                              ),

                            const SizedBox(height: 5),

                            Text(
                              'Latitud: '
                              '${_imagenSeleccionada!.latitud.toStringAsFixed(6)}',
                            ),

                            Text(
                              'Longitud: '
                              '${_imagenSeleccionada!.longitud.toStringAsFixed(6)}',
                            ),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  color: Colors.blue,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Marca manual',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () {
                                    setState(() {
                                      _puntoSeleccionado = null;
                                    });
                                  },
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            ),

                            const Divider(),

                            Text(
                              'Latitud: '
                              '${_puntoSeleccionado!.latitude.toStringAsFixed(6)}',
                            ),

                            const SizedBox(height: 5),

                            Text(
                              'Longitud: '
                              '${_puntoSeleccionado!.longitude.toStringAsFixed(6)}',
                            ),

                            const SizedBox(height: 5),

                            ElevatedButton(
                              onPressed: () {
                                _EliminarMarca(_puntoSeleccionado);
                              },
                              child: Text('Eliminar Marca'),
                            ),
                          ],
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
