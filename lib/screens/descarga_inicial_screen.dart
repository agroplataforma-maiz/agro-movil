import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/database/offline_data_store.dart';

class DescargaInicialScreen extends StatefulWidget {
  const DescargaInicialScreen({
    super.key,
    required this.database,
    required this.descargarTiposComunidad,
    required this.descargarColoresGrano,
    required this.descargarEstadosConservacion,
    required this.descargarProductores,
    required this.descargarComunidades,
    required this.descargarMunicipios,
    required this.descargarUbicaciones,
    required this.descargarParcelas,
    required this.descargarGermoplasmas,
    required this.descargarEtapasFenologicas,
    required this.descargarRazasMaiz,
    required this.onContinuar,
  });

  final Future<Database> database;
  final Future<List<Map<String, dynamic>>> Function() descargarTiposComunidad;
  final Future<List<Map<String, dynamic>>> Function() descargarColoresGrano;
  final Future<List<Map<String, dynamic>>> Function()
  descargarEstadosConservacion;
  final Future<List<Map<String, dynamic>>> Function() descargarProductores;
  final Future<List<Map<String, dynamic>>> Function() descargarComunidades;
  final Future<List<Map<String, dynamic>>> Function() descargarMunicipios;
  final Future<List<Map<String, dynamic>>> Function() descargarUbicaciones;
  final Future<List<Map<String, dynamic>>> Function() descargarParcelas;
  final Future<List<Map<String, dynamic>>> Function() descargarGermoplasmas;
  final Future<List<Map<String, dynamic>>> Function()
  descargarEtapasFenologicas;
  final Future<List<Map<String, dynamic>>> Function() descargarRazasMaiz;
  final VoidCallback onContinuar;

  @override
  State<DescargaInicialScreen> createState() => _DescargaInicialScreenState();
}

class _GrupoDescarga {
  const _GrupoDescarga(this.nombre, this.icono, this.tablas);
  final String nombre;
  final IconData icono;
  final List<String> tablas;
}

class _EstadoTabla {
  int local = 0;
  int? remoto;
  int nuevos = 0;
  int modificados = 0;
  bool? coincide;
  bool error = false;
  bool procesando = false;
  String? detalleError;
}

class _DescargaInicialScreenState extends State<DescargaInicialScreen> {
  static const _verde = Color(0xFF285D40);
  static const _texto = Color(0xFF26332C);
  static const _naranja = Color(0xFFE58A2B);
  static const _tablasCatalogos = [
    'catalogos_tipos_comunidad',
    'catalogos_color_grano',
    'catalogos_estado_conservacion',
    'catalogos_etapas_fenologicas',
    'catalogos_raza_maiz',
  ];
  static const _grupos = [
    _GrupoDescarga('Catálogos', Icons.menu_book_rounded, _tablasCatalogos),
    _GrupoDescarga('Productores', Icons.people_alt_rounded, [
      'productores_offline',
    ]),
    _GrupoDescarga('Comunidades', Icons.holiday_village_rounded, [
      'comunidades_offline',
    ]),
    _GrupoDescarga('Municipios', Icons.map_rounded, ['municipios_offline']),
    _GrupoDescarga('Ubicaciones', Icons.place_rounded, ['ubicaciones_offline']),
    _GrupoDescarga('Parcelas', Icons.grass_rounded, ['parcelas_offline']),
    _GrupoDescarga('Germoplasma', Icons.spa_rounded, ['germoplasmas_offline']),
  ];

  final Map<String, _EstadoTabla> _estados = {};
  bool _ocupado = false;
  bool _comprobado = false;
  String _mensaje = 'Tus datos descargados están disponibles sin conexión.';
  String _accionActual = '';
  int _procesadas = 0;
  int _total = 11;

  @override
  void initState() {
    super.initState();
    for (final grupo in _grupos) {
      for (final tabla in grupo.tablas) {
        _estados[tabla] = _EstadoTabla();
      }
    }
    _leerLocal();
  }

  Future<void> _leerLocal() async {
    try {
      final db = await widget.database;
      final store = OfflineDataStore(db);
      await store.ensureTables();
      for (final tabla in _estados.keys) {
        _estados[tabla]!.local = await store.cantidad(tabla);
      }
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('[Descargas] Error leyendo SQLite: $e');
      if (mounted)
        _aviso('No se pudieron consultar los datos locales.', error: true);
    }
  }

  Future<List<Map<String, dynamic>>> Function() _obtener(String tabla) {
    switch (tabla) {
      case 'catalogos_tipos_comunidad':
        return widget.descargarTiposComunidad;
      case 'catalogos_color_grano':
        return widget.descargarColoresGrano;
      case 'catalogos_estado_conservacion':
        return widget.descargarEstadosConservacion;
      case 'catalogos_etapas_fenologicas':
        return widget.descargarEtapasFenologicas;
      case 'catalogos_raza_maiz':
        return widget.descargarRazasMaiz;
      case 'productores_offline':
        return widget.descargarProductores;
      case 'comunidades_offline':
        return widget.descargarComunidades;
      case 'municipios_offline':
        return widget.descargarMunicipios;
      case 'ubicaciones_offline':
        return widget.descargarUbicaciones;
      case 'parcelas_offline':
        return widget.descargarParcelas;
      case 'germoplasmas_offline':
        return widget.descargarGermoplasmas;
      default:
        throw ArgumentError('Tabla desconocida: $tabla');
    }
  }

  String _nombreTabla(String tabla) {
    const nombres = {
      'catalogos_tipos_comunidad': 'Tipos de comunidad',
      'catalogos_color_grano': 'Colores de grano',
      'catalogos_estado_conservacion': 'Estados de conservación',
      'catalogos_etapas_fenologicas': 'Etapas fenológicas',
      'catalogos_raza_maiz': 'Razas de maíz',
      'productores_offline': 'Productores',
      'comunidades_offline': 'Comunidades',
      'municipios_offline': 'Municipios',
      'ubicaciones_offline': 'Ubicaciones',
      'parcelas_offline': 'Parcelas',
      'germoplasmas_offline': 'Germoplasma',
    };
    return nombres[tabla] ?? tabla;
  }

  String _clave(String tabla) =>
      tabla == 'catalogos_tipos_comunidad' ? 'tipo' : 'id';

  String _normalizar(dynamic valor) {
    if (valor == null) return '<null>';
    if (valor is bool) return valor ? '1' : '0';
    if (valor is num) return valor.toString();
    return valor.toString();
  }

  bool _igual(Map<String, dynamic> local, Map<String, dynamic> remoto) {
    for (final campo in remoto.keys) {
      if (!local.containsKey(campo)) return false;
      if (_normalizar(local[campo]) != _normalizar(remoto[campo])) return false;
    }
    return true;
  }

  Future<({int nuevos, int modificados, bool igual})> _comparar(
    Database db,
    String tabla,
    List<Map<String, dynamic>> remotos,
  ) async {
    final locales = await db.query(tabla);
    final clave = _clave(tabla);
    final porClave = <String, Map<String, dynamic>>{};
    for (final fila in locales) {
      final id = fila[clave];
      if (id != null) porClave[id.toString()] = fila;
    }
    var nuevos = 0;
    var modificados = 0;
    final idsRemotos = <String>{};
    for (final fila in remotos) {
      final id = fila[clave];
      if (id == null) throw FormatException('Falta "$clave" en $tabla');
      final key = id.toString();
      idsRemotos.add(key);
      final local = porClave[key];
      if (local == null) {
        nuevos++;
      } else if (!_igual(local, fila)) {
        modificados++;
      }
    }
    final removidos = porClave.keys
        .where((id) => !idsRemotos.contains(id))
        .length;
    return (
      nuevos: nuevos,
      modificados: modificados,
      igual: nuevos == 0 && modificados == 0 && removidos == 0,
    );
  }

  Future<void> _ejecutar({required bool actualizar}) async {
    if (_ocupado) return;
    setState(() {
      _ocupado = true;
      _procesadas = 0;
      _total = _estados.length;
      _accionActual = actualizar ? 'Actualizando datos' : 'Buscando novedades';
      _mensaje = actualizar
          ? 'Revisando y actualizando información…'
          : 'Comparando SQLite con el servidor…';
      if (!actualizar) _comprobado = false;
      for (final estado in _estados.values) {
        estado.error = false;
        estado.detalleError = null;
        estado.procesando = false;
      }
    });
    var actualizados = 0;
    var sinCambios = 0;
    var errores = 0;
    var protegidos = 0;
    try {
      final db = await widget.database;
      final store = OfflineDataStore(db);
      await store.ensureTables();
      for (final tabla in _estados.keys) {
        final estado = _estados[tabla]!;
        if (mounted)
          setState(() {
            estado.procesando = true;
            _accionActual = _nombreTabla(tabla);
          });
        try {
          final remotos = await _obtener(tabla)();
          estado.local = await store.cantidad(tabla);
          estado.remoto = remotos.length;
          if (remotos.isEmpty && estado.local > 0) {
            estado.coincide = null;
            estado.detalleError =
                'El servidor devolvió una lista vacía; se conservaron los datos locales.';
            estado.error = true;
            protegidos++;
          } else {
            final resultado = await _comparar(db, tabla, remotos);
            estado.nuevos = resultado.nuevos;
            estado.modificados = resultado.modificados;
            estado.coincide = resultado.igual;
            if (actualizar && !resultado.igual) {
              await store.guardarLista(tabla: tabla, filas: remotos);
              estado.local = await store.cantidad(tabla);
              estado.coincide = true;
              estado.nuevos = 0;
              estado.modificados = 0;
              actualizados++;
            } else if (resultado.igual) {
              sinCambios++;
            }
          }
        } catch (e) {
          estado.error = true;
          estado.coincide = null;
          estado.detalleError = e.toString();
          errores++;
          debugPrint('[Descargas] ${_nombreTabla(tabla)}: $e');
        } finally {
          estado.procesando = false;
          _procesadas++;
          if (mounted) setState(() {});
        }
      }
      if (!mounted) return;
      _comprobado = true;
      if (errores == 0 && protegidos == 0) {
        _mensaje = actualizar
            ? (actualizados == 0
                  ? 'Todo está actualizado. No se encontraron cambios.'
                  : 'Se actualizaron $actualizados conjuntos de datos.')
            : 'Comparación completada. Revisa las barras para ver las novedades.';
        _aviso(_mensaje, exito: true);
      } else {
        _mensaje =
            'Revisión parcial: ${errores + protegidos} conjuntos no pudieron verificarse. Los datos locales se conservaron.';
        _aviso(_mensaje, advertencia: true);
      }
    } catch (e) {
      debugPrint('[Descargas] Error general: $e');
      if (mounted) {
        _mensaje =
            'No se pudo abrir la base de datos. Tus datos anteriores no se borraron.';
        _aviso(_mensaje, error: true);
      }
    } finally {
      if (mounted)
        setState(() {
          _ocupado = false;
          _accionActual = '';
        });
    }
  }

  void _aviso(
    String mensaje, {
    bool exito = false,
    bool advertencia = false,
    bool error = false,
  }) {
    if (!mounted) return;
    final color = error
        ? const Color(0xFFB74842)
        : advertencia
        ? _naranja
        : _verde;
    final fondo = error
        ? const Color(0xFFFFF1EF)
        : advertencia
        ? const Color(0xFFFFF8F0)
        : const Color(0xFFF5FAF1);
    final icono = error
        ? Icons.error_outline_rounded
        : advertencia
        ? Icons.warning_amber_rounded
        : exito
        ? Icons.check_circle_outline_rounded
        : Icons.info_outline_rounded;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: fondo,
          elevation: 8,
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 18),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: color.withOpacity(0.25)),
          ),
          content: Row(
            children: [
              Icon(icono, color: color, size: 25),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  mensaje,
                  style: const TextStyle(
                    color: _texto,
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

  int _totalLocal(_GrupoDescarga grupo) {
    return grupo.tablas.fold<int>(
      0,
      (total, tabla) => total + _estados[tabla]!.local,
    );
  }

  int? _totalRemoto(_GrupoDescarga grupo) {
    if (grupo.tablas.any((tabla) => _estados[tabla]!.remoto == null)) {
      return null;
    }

    return grupo.tablas.fold<int>(
      0,
      (total, tabla) => total + _estados[tabla]!.remoto!,
    );
  }

  Widget _fila(_GrupoDescarga grupo) {
    final local = _totalLocal(grupo);
    final remoto = _totalRemoto(grupo);
    final fallos = grupo.tablas.any((tabla) => _estados[tabla]!.error);
    final novedades = grupo.tablas.fold<int>(
      0,
      (total, tabla) => total + _estados[tabla]!.nuevos,
    );
    final cambios = grupo.tablas.fold<int>(
      0,
      (total, tabla) => total + _estados[tabla]!.modificados,
    );
    final actualizado =
        _comprobado &&
        !fallos &&
        grupo.tablas.every((tabla) => _estados[tabla]!.coincide == true);
    final progreso = remoto == null
        ? (local > 0 ? 1.0 : 0.0)
        : (remoto == 0 ? 1.0 : (local / remoto).clamp(0.0, 1.0).toDouble());
    final color = fallos
        ? _naranja
        : actualizado
        ? _verde
        : (novedades + cambios > 0 ? _naranja : _verde);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2E9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(grupo.icono, color: _verde, size: 20),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      grupo.nombre,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _texto,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      remoto == null
                          ? '$local guardados en el dispositivo'
                          : '$local locales / $remoto en servidor',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF68736C),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                fallos
                    ? Icons.warning_amber_rounded
                    : actualizado
                    ? Icons.check_circle_rounded
                    : novedades + cambios > 0
                    ? Icons.system_update_alt_rounded
                    : Icons.cloud_done_outlined,
                color: color,
                size: 21,
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value:
                  _ocupado &&
                      grupo.tablas.any((tabla) => _estados[tabla]!.procesando)
                  ? null
                  : progreso,
              minHeight: 8,
              backgroundColor: const Color(0xFFE6EBE5),
              color: color,
            ),
          ),
          if (_comprobado || _ocupado) ...[
            const SizedBox(height: 6),
            Text(
              fallos
                  ? 'Algunos datos no pudieron comprobarse'
                  : actualizado
                  ? 'Al día'
                  : novedades + cambios > 0
                  ? '$novedades nuevos · $cambios modificados'
                  : remoto == null
                  ? 'Sin comprobar'
                  : 'Sin cambios nuevos',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (grupo.nombre == 'Catálogos' && _comprobado)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                grupo.tablas
                    .map((t) {
                      final e = _estados[t]!;
                      return '${_nombreTabla(t)}: ${e.error
                          ? "sin verificar"
                          : e.coincide == true
                          ? "al día"
                          : "pendiente"}';
                    })
                    .join('  ·  '),
                style: const TextStyle(fontSize: 10, color: Color(0xFF68736C)),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendientes = _estados.values
        .where((e) => e.coincide == false && !e.error)
        .length;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      appBar: AppBar(
        title: const Text('Preparando el trabajo'),
        centerTitle: true,
        backgroundColor: _verde,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                const SizedBox(height: 8),
                const Icon(Icons.cloud_sync_rounded, size: 54, color: _verde),
                const SizedBox(height: 10),
                Text(
                  'Datos para trabajar sin conexión',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: _texto,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Compara tus datos con el servidor y descarga únicamente los conjuntos que hayan cambiado.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF68736C)),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE5EBE5)),
                  ),
                  child: Column(
                    children: [
                      if (_ocupado) ...[
                        Row(
                          children: [
                            const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _verde,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '$_accionActual · $_procesadas/$_total',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: _texto,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      for (var i = 0; i < _grupos.length; i++) ...[
                        if (i != 0)
                          const Divider(height: 12, color: Color(0xFFEEF1ED)),
                        _fila(_grupos[i]),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        _mensaje,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF68736C),
                          fontSize: 12,
                        ),
                      ),
                      if (_comprobado && pendientes > 0) ...[
                        const SizedBox(height: 7),
                        Text(
                          '$pendientes conjuntos con novedades disponibles',
                          style: const TextStyle(
                            color: _naranja,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 15),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _ocupado
                              ? null
                              : () => _ejecutar(actualizar: false),
                          icon: const Icon(Icons.fact_check_outlined),
                          label: const Text('Comprobar novedades'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _ocupado
                              ? null
                              : () => _ejecutar(actualizar: true),
                          icon: const Icon(Icons.download_rounded),
                          label: const Text('Descargar / actualizar'),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          onPressed: _ocupado ? null : widget.onContinuar,
                          child: const Text('Continuar a Agromaiz'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'La descarga es opcional. Si un catálogo no responde, se conservan sus datos locales. La comparación requiere conexión y permisos de acceso a los endpoints.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Color(0xFF68736C)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}