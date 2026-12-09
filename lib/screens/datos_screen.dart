import 'dart:io';
import 'package:Agromaiz/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'package:Agromaiz/models/imagen_parcela_model.dart';
import 'package:Agromaiz/models/contenedor_model.dart';
import 'package:Agromaiz/screens/camara_screen.dart';
import 'package:Agromaiz/repo/imagen_repo.dart';
import 'package:Agromaiz/repo/contenedor_repo.dart';
import 'package:Agromaiz/services/almacenamiento_imagen_service.dart';
//import 'package:agromaiz/services/sync_service.dart';
import 'package:Agromaiz/repo/parcela_local_repo.dart';
import 'package:Agromaiz/repo/parcela_pendiente_local_repo.dart';
import 'package:Agromaiz/models/parcela_local_model.dart';
import 'package:Agromaiz/services/connectivity_service.dart';

class _ParcelaSeleccionableLocal {
  final String id;
  final String nombre;
  final String? productorId;
  final bool pendiente;

  const _ParcelaSeleccionableLocal({
    required this.id,
    required this.nombre,
    required this.productorId,
    required this.pendiente,
  });
}

class DatosScreen extends StatefulWidget {
  final Usuario usuario;

  const DatosScreen({super.key, required this.usuario});

  @override
  State<DatosScreen> createState() => _DatosScreenState();
}

class _DatosScreenState extends State<DatosScreen> {
  ThemeData get theme => Theme.of(context);
  ColorScheme get colores => theme.colorScheme;

  Color get verdeCultivo => colores.primary;
  Color get tierra => theme.scaffoldBackgroundColor;
  Color get doradoMaiz => colores.secondary;
  Color get textoPrincipal => colores.onSurface;
  Color get textoSecundario => colores.onSurfaceVariant;
  Color get borde => theme.dividerColor;
  Color get verdeSuave => colores.primaryContainer;

  Color get fondoInput => colores.surfaceContainerHighest;

  final AlmacenamientoImagenService _almacenamiento =
      AlmacenamientoImagenService();

  final ImagenRepository _imagenRepository = ImagenRepository();

  final ContenedorRepository _contenedorRepository = ContenedorRepository();

  final ParcelaLocalRepository _parcelaLocalRepository =
      ParcelaLocalRepository();

  final ParcelaPendienteLocalRepository _parcelaPendienteRepository =
      ParcelaPendienteLocalRepository();

  final ApiService _apiService = ApiService();

  File? imagen;

  Position? posicionActual;

  bool obteniendoUbicacion = false;
  bool guardandoDatos = false;
  bool cargandoDatos = true;

  String? subtipoSeleccionado;

  String? contenedorActivoId;

  List<ContenedorModel> contenedores = [];

  List<ImagenParcelaModel> imagenesActuales = [];

  final Map<String, List<ImagenParcelaModel>> imagenesPorContenedor = {};

  final TextEditingController descripcionController = TextEditingController();

  final List<String> subtipos = [
    'parcela_general',
    'entorno_colindancias',
    'suelo',
    'cultivo',
    'amenaza',
    'otro',
  ];

  final Map<String, String> etiquetasSubtipo = {
    'parcela_general': 'Parcela',
    'entorno_colindancias': 'Alrededores',
    'suelo': 'Suelo',
    'cultivo': 'Cultivo',
    'amenaza': 'Amenaza',
    'otro': 'Otro',
  };

  final Map<String, IconData> iconosSubtipo = {
    'parcela_general': Icons.landscape_outlined,
    'entorno_colindancias': Icons.forest_outlined,
    'suelo': Icons.grass_outlined,
    'cultivo': Icons.eco_outlined,
    'amenaza': Icons.warning_amber_rounded,
    'otro': Icons.photo_camera_outlined,
  };

  @override
  void initState() {
    super.initState();

    cargarDatos();
  }

  @override
  void dispose() {
    descripcionController.dispose();

    super.dispose();
  }

  Future<void> cargarDatos() async {
    final agrupaciones = await _contenedorRepository.obtenerTodos(
      widget.usuario.syncId,
    );

    final entradas = await Future.wait(
      agrupaciones.map((agrupacion) async {
        final fotos = await _imagenRepository.obtenerImagenesPorContenedor(
          agrupacion.id,
          widget.usuario.syncId,
        );
        return MapEntry(agrupacion.id, fotos);
      }),
    );

    if (!mounted) return;

    setState(() {
      contenedores = agrupaciones;
      imagenesPorContenedor
        ..clear()
        ..addEntries(entradas);
      cargandoDatos = false;
    });
  }

  Future<_ParcelaSeleccionableLocal?> seleccionarParcelaParaAgrupacion() async {
    List<ParcelaLocalModel> parcelasSincronizadas =
        await _parcelaLocalRepository.obtenerParcelasUsuario(
          widget.usuario.syncId,
        );

    final parcelasPendientes = await _parcelaPendienteRepository
        .obtenerPendientes(widget.usuario.syncId);

    if (widget.usuario.rol == 'tecnico_campo' &&
        parcelasSincronizadas.isEmpty) {
      try {
        final parcelasServidor = await _apiService.obtenerParcelasTecnico();

        final parcelasLocales = parcelasServidor
            .map((parcela) => parcela.toLocal(widget.usuario.syncId))
            .toList();

        if (parcelasLocales.isNotEmpty) {
          await _parcelaLocalRepository.reemplazarParcelasUsuario(
            widget.usuario.syncId,
            parcelasLocales,
          );

          parcelasSincronizadas = await _parcelaLocalRepository
              .obtenerParcelasUsuario(widget.usuario.syncId);
        }
      } catch (_) {
        // Si no hay conexion, se conserva el flujo offline.
      }
    }

    final parcelas = <_ParcelaSeleccionableLocal>[
      ...parcelasPendientes.map(
        (parcela) => _ParcelaSeleccionableLocal(
          id: parcela.id,
          nombre: parcela.nombre,
          productorId: parcela.productorId,
          pendiente: true,
        ),
      ),
      ...parcelasSincronizadas.map(
        (parcela) => _ParcelaSeleccionableLocal(
          id: parcela.id,
          nombre: parcela.nombre,
          productorId: parcela.productorId,
          pendiente: false,
        ),
      ),
    ];

    if (!mounted) return null;

    if (parcelas.isEmpty) {
      final mensaje = widget.usuario.rol == 'tecnico_campo'
          ? 'No tienes parcelas disponibles de los productores que tienes asignados.'
          : 'No hay parcelas disponibles para este usuario.';

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensaje)));

      return null;
    }

    return showModalBottomSheet<_ParcelaSeleccionableLocal>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.65,
            child: Column(
              children: [
                const SizedBox(height: 16),
                Text(
                  'Seleccionar parcela',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 23,
                    color: textoPrincipal,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.usuario.rol == 'tecnico_campo'
                      ? 'Selecciona una parcela de alguno de tus productores asignados.'
                      : 'Puedes usar parcelas sincronizadas o guardadas sin conexion.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: textoSecundario,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: parcelas.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final parcela = parcelas[index];

                      return ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: borde),
                        ),
                        tileColor: colores.surface,
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: parcela.pendiente
                                ? doradoMaiz.withValues(alpha: 0.16)
                                : verdeSuave,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            parcela.pendiente
                                ? Icons.cloud_off_outlined
                                : Icons.landscape_outlined,
                            color: parcela.pendiente
                                ? doradoMaiz
                                : verdeCultivo,
                          ),
                        ),
                        title: Text(
                          parcela.nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceMono(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: textoPrincipal,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (parcela.productorId != null)
                              Text(
                                'Productor: ${parcela.productorId}',
                                style: GoogleFonts.spaceMono(
                                  fontSize: 10,
                                  color: textoSecundario,
                                ),
                              ),
                            const SizedBox(height: 3),
                            Text(
                              parcela.pendiente
                                  ? 'Guardada en el dispositivo · pendiente de sincronizar'
                                  : 'Disponible en el servidor',
                              style: GoogleFonts.spaceMono(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: parcela.pendiente
                                    ? doradoMaiz
                                    : verdeCultivo,
                              ),
                            ),
                          ],
                        ),
                        trailing: Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 15,
                          color: textoSecundario,
                        ),
                        onTap: () {
                          Navigator.pop(context, parcela);
                        },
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

  Future<void> mostrarDialogoUbicacionPrecisa() async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: colores.surface,
          title: Text(
            'Activa la ubicacion precisa',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 23,
              color: textoPrincipal,
            ),
          ),
          content: Text(
            'Para registrar fotografias de campo necesitas activar la ubicacion precisa. Abre los ajustes de la aplicacion y cambia el permiso de ubicacion de aproximada a precisa.',
            style: GoogleFonts.spaceMono(
              fontSize: 12,
              color: textoSecundario,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                'Cancelar',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await Geolocator.openAppSettings();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: verdeCultivo,
                foregroundColor: colores.onPrimary,
                elevation: 0,
              ),
              child: Text(
                'Abrir ajustes',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> abrirCamara() async {
    if (guardandoDatos || obteniendoUbicacion) return;

    final File? fotografia = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (context) => const CamaraScreen()),
    );

    if (fotografia == null || !mounted) return;

    setState(() {
      imagen = fotografia;
      posicionActual = null;
      obteniendoUbicacion = true;
    });

    final posicion = await _capturarUbicacion();

    if (!mounted) return;

    setState(() {
      posicionActual = posicion;
      obteniendoUbicacion = false;
    });

    if (posicion == null) {
      mostrarMensaje(
        'No se pudo capturar una ubicacion precisa. '
        'La fotografia no podra guardarse hasta obtener GPS con precision de 30 m o menos.',
      );
    }
  }

  Future<Position?> _capturarUbicacion() async {
    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();

      if (!servicioActivo) {
        if (mounted) {
          final abrirAjustes = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AlertDialog(
                backgroundColor: colores.surface,
                title: Text(
                  'Activa el GPS',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 23,
                    color: textoPrincipal,
                  ),
                ),
                content: Text(
                  'El GPS esta desactivado. Activarlo es necesario para guardar la fotografia.',
                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    color: textoSecundario,
                    height: 1.6,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: Text(
                      'Cancelar',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: textoSecundario,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: verdeCultivo,
                      foregroundColor: colores.onPrimary,
                      elevation: 0,
                    ),
                    child: Text(
                      'Abrir ajustes',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            },
          );

          if (abrirAjustes == true) {
            await Geolocator.openLocationSettings();
          }
        }
        return null;
      }

      LocationPermission permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }

      if (permiso == LocationPermission.denied) {
        mostrarMensaje(
          'Debes conceder el permiso de ubicacion para guardar la fotografia.',
        );
        return null;
      }

      if (permiso == LocationPermission.deniedForever) {
        if (mounted) {
          final abrirAjustes = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AlertDialog(
                backgroundColor: colores.surface,
                title: Text(
                  'Permiso de ubicacion requerido',
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 23,
                    color: textoPrincipal,
                  ),
                ),
                content: Text(
                  'El permiso de ubicacion esta bloqueado. Abre los ajustes de la aplicacion y habilitalo.',
                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    color: textoSecundario,
                    height: 1.6,
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: Text(
                      'Cancelar',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: textoSecundario,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: verdeCultivo,
                      foregroundColor: colores.onPrimary,
                      elevation: 0,
                    ),
                    child: Text(
                      'Abrir ajustes',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            },
          );

          if (abrirAjustes == true) {
            await Geolocator.openAppSettings();
          }
        }
        return null;
      }

      final precisionPermiso = await Geolocator.getLocationAccuracy();

      if (precisionPermiso != LocationAccuracyStatus.precise) {
        await mostrarDialogoUbicacionPrecisa();
        return null;
      }

      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: const Duration(seconds: 60),
        ),
      );

      if (posicion.accuracy > 30) {
        mostrarMensaje(
          'La senal GPS no es suficientemente precisa (${posicion.accuracy.toStringAsFixed(0)} m). '
          'Sal a un lugar con mejor senal e intenta tomar la fotografia nuevamente.',
        );
        return null;
      }

      return posicion;
    } catch (e) {
      mostrarMensaje('No se pudo capturar la ubicacion: $e');
      return null;
    }
  }

  Future<void> crearAgrupacion() async {
    final nombre = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final controller = TextEditingController();

        return AlertDialog(
          title: const Text('Nueva agrupacion'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Nombre de la agrupacion',
            ),
            onSubmitted: (value) {
              final texto = value.trim();

              if (texto.isEmpty) {
                return;
              }

              FocusScope.of(dialogContext).unfocus();

              Navigator.of(dialogContext).pop(texto);
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                FocusScope.of(dialogContext).unfocus();
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final texto = controller.text.trim();

                if (texto.isEmpty) {
                  return;
                }

                FocusScope.of(dialogContext).unfocus();

                Navigator.of(dialogContext).pop(texto);
              },
              child: const Text('Continuar'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    if (nombre == null || nombre.trim().isEmpty) {
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 250));

    if (!mounted) return;

    final parcela = await seleccionarParcelaParaAgrupacion();

    if (!mounted) return;

    if (parcela == null) {
      return;
    }

    final contenedor = ContenedorModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      nombre: nombre.trim(),
      fechaCreacion: DateTime.now().toIso8601String(),
      estado: 'abierto',
      usuarioId: widget.usuario.syncId,
      parcelaId: parcela.id,
    );

    await _contenedorRepository.guardarContenedor(
      contenedor,
      widget.usuario.syncId,
    );

    if (!mounted) return;

    setState(() {
      contenedores.insert(0, contenedor);
      contenedorActivoId = contenedor.id;
      imagenesActuales = [];
    });

    mostrarMensaje('Agrupacion creada para ${parcela.nombre}');
  }

  Future<void> finalizarAgrupacion() async {
    if (contenedorActivoId == null) {
      mostrarMensaje('Primero debes crear una agrupacion');
      return;
    }

    final agrupacion = await _contenedorRepository.obtenerPorId(
      contenedorActivoId!,
      widget.usuario.syncId,
    );

    if (agrupacion == null) {
      return;
    }

    await _contenedorRepository.actualizarEstado(
      agrupacion.id,
      'pendiente',
      widget.usuario.syncId,
    );

    if (!mounted) return;

    setState(() {
      contenedorActivoId = null;
      imagenesActuales = [];
      imagen = null;
      posicionActual = null;
      subtipoSeleccionado = null;
      descripcionController.clear();
    });

    await ConnectivityService.instance.sincronizarAhoraSiCorresponde();

    await cargarDatos();

    if (!mounted) return;

    final agrupacionActualizada = await _contenedorRepository.obtenerPorId(
      agrupacion.id,
      widget.usuario.syncId,
    );

    if (!mounted) return;

    if (agrupacionActualizada?.estado == 'sincronizado') {
      mostrarMensaje('Agrupacion sincronizada correctamente');
    } else {
      mostrarMensaje('Agrupacion guardada. Queda pendiente de sincronizacion.');
    }
  }

  void cerrarFormularioCaptura() {
    if (guardandoDatos || obteniendoUbicacion) return;

    setState(() {
      contenedorActivoId = null;
      imagen = null;
      posicionActual = null;
      subtipoSeleccionado = null;
      descripcionController.clear();
      imagenesActuales = [];
    });
  }

  Future<void> seleccionarAgrupacion(ContenedorModel agrupacion) async {
    setState(() {
      contenedorActivoId = agrupacion.id;
    });

    await cargarImagenesContenedor(agrupacion.id);
  }

  Future<void> cargarImagenesContenedor(String contenedorId) async {
    final datos = await _imagenRepository.obtenerImagenesPorContenedor(
      contenedorId,
      widget.usuario.syncId,
    );

    if (!mounted) return;

    setState(() {
      imagenesActuales = datos;
      imagenesPorContenedor[contenedorId] = datos;
    });
  }

  bool get datosCompletos {
    return contenedorActivoId != null &&
        imagen != null &&
        posicionActual != null &&
        subtipoSeleccionado != null &&
        descripcionController.text.trim().isNotEmpty;
  }

  ContenedorModel? get contenedorActivo {
    if (contenedorActivoId == null) {
      return null;
    }

    for (final contenedor in contenedores) {
      if (contenedor.id == contenedorActivoId) {
        return contenedor;
      }
    }

    return null;
  }

  Future<void> guardarDatosLocalmente() async {
    if (!datosCompletos || imagen == null) {
      mostrarMensaje('Completa todos los campos');
      return;
    }

    try {
      setState(() {
        guardandoDatos = true;
      });

      final imagenGuardada = await _almacenamiento.guardarImagen(imagen!);

      final nombreArchivo = imagenGuardada.path
          .split(Platform.pathSeparator)
          .last;

      final pesoBytes = await imagenGuardada.length();
      final pesoKb = (pesoBytes / 1024).ceil();

      final agrupacion = contenedorActivo;

      if (agrupacion == null) {
        mostrarMensaje('No hay una agrupacion activa.');
        return;
      }

      final nuevaImagen = ImagenParcelaModel(
        contenedorId: agrupacion.id,
        parcelaId: agrupacion.parcelaId,
        rutaArchivo: imagenGuardada.path,
        nombreArchivo: nombreArchivo,
        subtipo: subtipoSeleccionado,
        descripcion: descripcionController.text.trim(),
        uuidEnvio: null,
        latitud: posicionActual!.latitude,
        longitud: posicionActual!.longitude,
        altitudM: posicionActual!.altitude,
        precisionGps: posicionActual!.accuracy,
        fechaCreacion: DateTime.now().toIso8601String(),
        pesoKb: pesoKb,
        sincronizado: 0,
      );

      await _imagenRepository.guardarImagen(nuevaImagen, widget.usuario.syncId);

      await cargarImagenesContenedor(contenedorActivoId!);

      if (!mounted) return;

      setState(() {
        imagen = null;
        posicionActual = null;
        subtipoSeleccionado = null;
        descripcionController.clear();
      });

      mostrarMensaje('Fotografia guardada en la agrupacion');
    } catch (e) {
      mostrarMensaje('No se pudo guardar la fotografia: $e');
    } finally {
      if (mounted) {
        setState(() {
          guardandoDatos = false;
        });
      }
    }
  }

  Future<void> eliminarImagen(ImagenParcelaModel item) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colores.surface,
          title: Text(
            'Eliminar fotografia',
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 23,
              color: textoPrincipal,
            ),
          ),
          content: Text(
            'La fotografia se eliminara del registro local',
            style: GoogleFonts.spaceMono(fontSize: 12, color: textoSecundario),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancelar',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: textoSecundario,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: colores.error,
                foregroundColor: colores.onError,
                elevation: 0,
              ),
              child: Text(
                'Eliminar',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmar != true) {
      return;
    }

    try {
      final archivo = File(item.rutaArchivo);

      if (await archivo.exists()) {
        await archivo.delete();
      }

      if (item.id != null) {
        await _imagenRepository.eliminarImagen(item.id!, widget.usuario.syncId);
      }

      if (contenedorActivoId != null) {
        await cargarImagenesContenedor(contenedorActivoId!);
      }

      mostrarMensaje('Fotografia eliminada');
    } catch (e) {
      mostrarMensaje('No se pudo eliminar la fotografia: $e');
    }
  }

  void mostrarMensaje(String mensaje) {
    if (!mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Widget numeroSeccion(String numero) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: verdeCultivo,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        numero,
        style: GoogleFonts.spaceMono(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: colores.onPrimary,
        ),
      ),
    );
  }

  Widget encabezadoSeccion({
    required String numero,
    required String titulo,
    String? subtitulo,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        numeroSeccion(numero),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 23,
                  color: textoPrincipal,
                ),
              ),
              if (subtitulo != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: textoSecundario,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget tituloSeccion(String titulo, IconData icono) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: verdeSuave,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icono, color: verdeCultivo, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            titulo,
            style: GoogleFonts.spaceMono(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: textoPrincipal,
            ),
          ),
        ),
      ],
    );
  }

  Widget contenedorSeccion({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
      ),
      child: child,
    );
  }

  Widget botonPrincipal({
    required String texto,
    required IconData icono,
    required VoidCallback? onPressed,
    bool cargando = false,
  }) {
    return SizedBox(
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
          texto,
          style: GoogleFonts.spaceMono(
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: verdeCultivo,
          foregroundColor: colores.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }

  Widget tarjetaImagen(ImagenParcelaModel item) {
    final indice = imagenesActuales.indexOf(item) + 1;
    final subtipo = item.subtipo ?? 'otro';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borde),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(item.rutaArchivo),
              width: 68,
              height: 68,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 68,
                  height: 68,
                  color: verdeSuave,
                  child: Icon(
                    Icons.image_not_supported_outlined,
                    color: verdeCultivo,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'FOTO ${indice.toString().padLeft(2, '0')}',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: verdeCultivo,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: verdeSuave,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          etiquetasSubtipo[subtipo] ?? 'Otro',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceMono(
                            fontSize: 12,
                            color: verdeCultivo,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  item.nombreArchivo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: textoPrincipal,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.descripcion ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: textoSecundario,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 3),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: guardandoDatos ? null : () => eliminarImagen(item),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.delete_outline, color: colores.error, size: 17),
                  const SizedBox(width: 3),
                  Text(
                    'Quitar',
                    style: GoogleFonts.spaceMono(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: colores.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget seccionFotografias() {
    if (contenedorActivoId == null) return const SizedBox.shrink();

    final nombreAgrupacion = contenedorActivo?.nombre ?? 'Agrupacion actual';

    return contenedorSeccion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: verdeSuave,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${imagenesActuales.length}',
                  style: GoogleFonts.spaceMono(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: verdeCultivo,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fotos guardadas',
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 22,
                        color: textoPrincipal,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Aqui apareceran las fotos que vayas guardando.',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        color: textoSecundario,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (imagenesActuales.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colores.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                'Todavia no hay fotografias guardadas en $nombreAgrupacion.',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: textoSecundario,
                  height: 1.5,
                ),
              ),
            )
          else
            Column(children: imagenesActuales.map(tarjetaImagen).toList()),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            decoration: BoxDecoration(
              color: verdeSuave,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_outlined,
                  color: verdeCultivo,
                  size: 18,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Puedes guardar varias fotos en este grupo, una por una.',
                    style: GoogleFonts.spaceMono(
                      fontSize: 11,
                      color: textoSecundario,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(color: borde, height: 1),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.cloud_queue_outlined, color: verdeCultivo, size: 20),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Guarda y continua despues. Podras volver a este grupo desde Mis agrupaciones.',
                  style: GoogleFonts.spaceMono(
                    fontSize: 11,
                    color: textoSecundario,
                    height: 1.55,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: OutlinedButton(
              onPressed: guardandoDatos || obteniendoUbicacion
                  ? null
                  : cerrarFormularioCaptura,
              style: OutlinedButton.styleFrom(
                foregroundColor: textoPrincipal,
                side: BorderSide(color: borde),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Guardar y continuar despues',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),
          botonPrincipal(
            texto: 'Finalizar y subir',
            icono: Icons.arrow_forward_rounded,
            onPressed: guardandoDatos || obteniendoUbicacion
                ? null
                : finalizarAgrupacion,
          ),
        ],
      ),
    );
  }

  Widget _miniaturaAgrupacion(ImagenParcelaModel? foto, {bool ultima = false}) {
    if (foto == null) {
      return Container(
        decoration: BoxDecoration(
          color: colores.surfaceContainerHighest,
          border: Border(
            right: ultima
                ? BorderSide.none
                : BorderSide(color: colores.surface),
          ),
        ),
        child: Icon(Icons.image_outlined, color: textoSecundario, size: 25),
      );
    }

    return Container(
      decoration: BoxDecoration(
        border: Border(
          right: ultima ? BorderSide.none : BorderSide(color: colores.surface),
        ),
      ),
      child: Image.file(
        File(foto.rutaArchivo),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: colores.surfaceContainerHighest,
            child: Icon(
              Icons.image_not_supported_outlined,
              color: textoSecundario,
              size: 25,
            ),
          );
        },
      ),
    );
  }

  Widget tarjetaAgrupacion(ContenedorModel agrupacion) {
    final activa = agrupacion.id == contenedorActivoId;
    final sincronizada = agrupacion.estado == 'sincronizado';
    final pendiente = agrupacion.estado == 'pendiente';
    final fotos = imagenesPorContenedor[agrupacion.id] ?? [];

    final fotosVisibles = fotos.take(3).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: colores.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: activa ? verdeCultivo : borde,
          width: activa ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 142,
            width: double.infinity,
            child: fotosVisibles.isEmpty
                ? _miniaturaAgrupacion(null, ultima: true)
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: List.generate(
                      3,
                      (index) => Expanded(
                        child: _miniaturaAgrupacion(
                          index < fotosVisibles.length
                              ? fotosVisibles[index]
                              : null,
                          ultima: index == 2,
                        ),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${agrupacion.nombre} · ${fotos.length.toString().padLeft(2, '0')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.dmSerifDisplay(
                    fontSize: 21,
                    color: textoPrincipal,
                  ),
                ),
                const SizedBox(height: 9),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: sincronizada
                        ? verdeSuave
                        : pendiente
                        ? doradoMaiz.withValues(alpha: 0.18)
                        : colores.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: sincronizada
                              ? verdeCultivo
                              : pendiente
                              ? doradoMaiz
                              : textoSecundario,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        sincronizada
                            ? 'Sincronizado'
                            : pendiente
                            ? 'Pendiente de sincronizar'
                            : 'En proceso',
                        style: GoogleFonts.spaceMono(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: sincronizada ? verdeCultivo : textoPrincipal,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 13),
                Divider(color: borde, height: 1),
                const SizedBox(height: 5),
                InkWell(
                  onTap: () => seleccionarAgrupacion(agrupacion),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        Icon(Icons.add, size: 18, color: verdeCultivo),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Agregar fotografias',
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: verdeCultivo,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 18,
                          color: verdeCultivo,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget seccionAgrupaciones() {
    return contenedorSeccion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          encabezadoSeccion(
            numero: '03',
            titulo: 'Tus grupos de fotos',
            subtitulo:
                'Aqui puedes retomar una agrupacion o agregar fotografias.',
          ),
          const SizedBox(height: 16),
          if (cargandoDatos)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CircularProgressIndicator(color: verdeCultivo),
              ),
            )
          else if (contenedores.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: verdeSuave,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                'Todavia no tienes agrupaciones creadas.',
                style: GoogleFonts.spaceMono(
                  fontSize: 11,
                  color: textoPrincipal,
                  height: 1.5,
                ),
              ),
            )
          else
            Column(children: contenedores.map(tarjetaAgrupacion).toList()),
        ],
      ),
    );
  }

  Widget seccionFormularioVacio() {
    return contenedorSeccion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          encabezadoSeccion(
            numero: '02',
            titulo: 'Añade las fotos',
            subtitulo: 'Abre un grupo para comenzar a guardar fotografias.',
          ),
          const SizedBox(height: 18),
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: verdeSuave,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, color: verdeCultivo, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            'No hay un grupo abierto',
            textAlign: TextAlign.center,
            style: GoogleFonts.dmSerifDisplay(
              fontSize: 19,
              color: textoPrincipal,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Crea un grupo arriba o toca «Agregar fotografias» en uno de los grupos de abajo.',
            textAlign: TextAlign.center,
            style: GoogleFonts.spaceMono(
              fontSize: 11,
              color: textoSecundario,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final agrupacionActiva = contenedorActivoId != null;
    final agrupacion = contenedorActivo;

    return Scaffold(
      backgroundColor: tierra,
      appBar: AppBar(
        backgroundColor: tierra,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Datos de campo',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 24,
            color: textoPrincipal,
          ),
        ),
        iconTheme: IconThemeData(color: textoPrincipal),
      ),
      body: SafeArea(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
          children: [
            Text(
              'Registro de datos',
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 30,
                color: textoPrincipal,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Organiza las fotografias de campo en grupos asociados a tus parcelas.',
              style: GoogleFonts.spaceMono(
                fontSize: 11,
                color: textoSecundario,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),

            contenedorSeccion(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  encabezadoSeccion(
                    numero: '01',
                    titulo: 'Parcelas',
                    subtitulo:
                        'Crea un grupo de fotos y asocialo a una de tus parcelas.',
                  ),
                  const SizedBox(height: 15),
                  botonPrincipal(
                    texto: 'Crear nueva agrupacion de fotos',
                    icono: Icons.create_new_folder_outlined,
                    onPressed: guardandoDatos ? null : crearAgrupacion,
                  ),
                  if (agrupacionActiva && agrupacion != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: verdeSuave,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.folder_open_outlined,
                            color: verdeCultivo,
                            size: 20,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Grupo actual',
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 12,
                                    color: textoSecundario,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  agrupacion.nombre,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: textoPrincipal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.check_circle_outline,
                            color: verdeCultivo,
                            size: 19,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 18),

            if (!agrupacionActiva || agrupacion == null)
              seccionFormularioVacio()
            else ...[
              contenedorSeccion(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    encabezadoSeccion(
                      numero: '02',
                      titulo: 'Añade las fotos',
                      subtitulo:
                          'Guarda una fotografia y completa sus datos antes de continuar.',
                    ),
                    const SizedBox(height: 14),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
                      decoration: BoxDecoration(
                        color: colores.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borde),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.photo_library_outlined,
                            color: verdeCultivo,
                            size: 19,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              agrupacion.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.spaceMono(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: textoPrincipal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    tituloSeccion('Guarda una foto', Icons.camera_alt_outlined),
                    const SizedBox(height: 4),
                    Text(
                      'Elige la foto y completa sus datos.',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        color: textoSecundario,
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (imagen == null)
                      InkWell(
                        onTap: guardandoDatos || obteniendoUbicacion
                            ? null
                            : abrirCamara,
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 22,
                          ),
                          decoration: BoxDecoration(
                            color: colores.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: borde, width: 1.2),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: verdeSuave,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  color: verdeCultivo,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Tomar una foto',
                                style: GoogleFonts.spaceMono(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: textoPrincipal,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'La ubicacion GPS se capturara automaticamente.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.spaceMono(
                                  fontSize: 12,
                                  color: textoSecundario,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Image.file(
                          imagen!,
                          width: double.infinity,
                          height: 225,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (obteniendoUbicacion)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colores.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: verdeCultivo,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Capturando ubicacion...',
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: textoPrincipal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (posicionActual != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: verdeSuave,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.check_circle_outline,
                                color: verdeCultivo,
                                size: 20,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'Ubicacion capturada · ${posicionActual!.accuracy.toStringAsFixed(0)} m',
                                  style: GoogleFonts.spaceMono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: textoPrincipal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colores.errorContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'No se pudo capturar una ubicacion precisa. Toma otra fotografia.',
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              color: colores.onErrorContainer,
                              height: 1.5,
                            ),
                          ),
                        ),
                      const SizedBox(height: 9),
                      SizedBox(
                        width: double.infinity,
                        height: 45,
                        child: OutlinedButton.icon(
                          onPressed: guardandoDatos || obteniendoUbicacion
                              ? null
                              : abrirCamara,
                          icon: const Icon(Icons.camera_alt_outlined, size: 17),
                          label: Text(
                            'Tomar otra fotografia',
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: verdeCultivo,
                            side: BorderSide(color: verdeCultivo),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 17),

                    // Tipo
                    tituloSeccion(
                      'Tipo de fotografia',
                      Icons.category_outlined,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Selecciona una opcion',
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        color: textoSecundario,
                      ),
                    ),
                    const SizedBox(height: 11),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: subtipos.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 9,
                            mainAxisSpacing: 9,
                            childAspectRatio: 2.1,
                          ),
                      itemBuilder: (context, index) {
                        final subtipo = subtipos[index];
                        final seleccionado = subtipoSeleccionado == subtipo;

                        return InkWell(
                          borderRadius: BorderRadius.circular(11),
                          onTap: guardandoDatos || obteniendoUbicacion
                              ? null
                              : () {
                                  setState(() {
                                    subtipoSeleccionado = subtipo;
                                  });
                                },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: seleccionado
                                  ? verdeSuave
                                  : colores.surface,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: seleccionado ? verdeCultivo : borde,
                                width: seleccionado ? 1.6 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  iconosSubtipo[subtipo],
                                  size: 21,
                                  color: seleccionado
                                      ? verdeCultivo
                                      : textoSecundario,
                                ),
                                const SizedBox(width: 7),
                                Flexible(
                                  child: Text(
                                    etiquetasSubtipo[subtipo]!,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.spaceMono(
                                      fontSize: 11,
                                      fontWeight: seleccionado
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: textoPrincipal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 17),

                    tituloSeccion(
                      '¿Que se ve en la foto?',
                      Icons.notes_outlined,
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descripcionController,
                      enabled: !guardandoDatos && !obteniendoUbicacion,
                      maxLines: 3,
                      textInputAction: TextInputAction.newline,
                      style: GoogleFonts.spaceMono(
                        fontSize: 11,
                        color: textoPrincipal,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Ej. Arbol grande junto al rio',
                        hintStyle: GoogleFonts.spaceMono(
                          fontSize: 11,
                          color: textoSecundario,
                        ),
                        filled: true,
                        fillColor: colores.surface,
                        border: OutlineInputBorder(
                          borderSide: BorderSide(color: borde),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: borde),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: verdeCultivo,
                            width: 1.5,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),

                    const SizedBox(height: 14),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed:
                            datosCompletos &&
                                !guardandoDatos &&
                                !obteniendoUbicacion
                            ? guardarDatosLocalmente
                            : null,
                        icon: guardandoDatos
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colores.onSecondary,
                                ),
                              )
                            : const Icon(Icons.add, size: 20),
                        label: Text(
                          guardandoDatos ? 'Guardando...' : 'Guardar esta foto',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: doradoMaiz,
                          foregroundColor: colores.onSecondary,
                          disabledBackgroundColor:
                              colores.surfaceContainerHighest,
                          disabledForegroundColor: textoSecundario,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              seccionFotografias(),
            ],

            const SizedBox(height: 20),

            seccionAgrupaciones(),
          ],
        ),
      ),
    );
  }
}