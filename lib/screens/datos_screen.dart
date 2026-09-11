import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:agromaiz/models/usuario_model.dart';
import 'package:agromaiz/models/imagen_parcela_model.dart';
import 'package:agromaiz/screens/camara_screen.dart';
import 'package:agromaiz/repo/imagen_repo.dart';
import 'package:agromaiz/services/almacenamiento_imagen_service.dart';
import 'package:agromaiz/services/sync_service.dart';

class DatosScreen extends StatefulWidget {
  final Usuario usuario;

  const DatosScreen({super.key, required this.usuario});

  @override
  State<DatosScreen> createState() => _DatosScreenState();
}

class _DatosScreenState extends State<DatosScreen> {
  final AlmacenamientoImagenService _almacenamiento =
      AlmacenamientoImagenService();

  final ImagenRepository _imagenRepository = ImagenRepository();

  File? imagen;

  Position? posicionActual;

  bool obteniendoUbicacion = false;
  bool guardandoDatos = false;

  String? subtipoSeleccionado;

  final TextEditingController descripcionController = TextEditingController();

  final List<String> subtipos = [
    'parcela_general',
    'entorno_colindancias',
    'suelo',
    'cultivo',
    'amenaza',
    'otro',
  ];

  Future<void> abrirCamara() async {
    final File? fotografia = await Navigator.push<File>(
      context,
      MaterialPageRoute(builder: (context) => const CamaraScreen()),
    );

    if (fotografia != null && mounted) {
      setState(() {
        imagen = fotografia;
      });
    }
  }

  Future<void> obtenerUbicacion() async {
    setState(() {
      obteniendoUbicacion = true;
    });

    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();

      if (!servicioActivo) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Activa la ubicacion GPS de tu dispositivo.'),
          ),
        );

        return;
      }

      LocationPermission permiso = await Geolocator.checkPermission();

      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();

        if (permiso == LocationPermission.denied) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permiso de ubicacion denegado.')),
          );

          return;
        }
      }

      if (permiso == LocationPermission.deniedForever) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'El permiso de ubicacion fue denegado permanentemente.',
            ),
          ),
        );

        return;
      }

      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: const Duration(seconds: 60),
        ),
      );

      print('LATITUD: ${posicion.latitude}');
      print('LONGITUD: ${posicion.longitude}');
      print('PRECISION: ${posicion.accuracy}');
      print('ALTITUD: ${posicion.altitude}');
      print('TIMESTAMP: ${posicion.timestamp}');

      if (posicion.accuracy > 30) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'La ubicacion GPS no es suficientemente precisa. '
              'Precision actual: '
              '${posicion.accuracy.toStringAsFixed(0)} m. '
              'Espera unos segundos y vuelve a intentarlo.',
            ),
          ),
        );

        return;
      }

      if (!mounted) return;

      setState(() {
        posicionActual = posicion;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ubicacion obtenida. Precision: '
            '${posicion.accuracy.toStringAsFixed(2)} m',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo obtener la ubicacion GPS: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          obteniendoUbicacion = false;
        });
      }
    }
  }

  bool get datosCompletos {
    return imagen != null &&
        posicionActual != null &&
        subtipoSeleccionado != null &&
        descripcionController.text.trim().isNotEmpty;
  }

  Future<void> guardarDatosLocalmente() async {
    if (!datosCompletos || imagen == null) {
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

      final nuevaImagen = ImagenParcelaModel(
        parcelaId: 'adb07ce9-4b6e-4657-be3e-32defedebb00',
        rutaArchivo: imagenGuardada.path,
        nombreArchivo: nombreArchivo,
        subtipo: subtipoSeleccionado!,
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

      await _imagenRepository.guardarImagen(nuevaImagen);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Datos guardados localmente.')),
      );

      setState(() {
        imagen = null;
        posicionActual = null;
        subtipoSeleccionado = null;
        descripcionController.clear();
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudieron guardar los datos: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          guardandoDatos = false;
        });
      }
    }
  }

  @override
  void dispose() {
    descripcionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Datos')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fotografia',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              if (imagen == null)
                SizedBox(
                  height: 50,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: guardandoDatos ? null : abrirCamara,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Usar camara'),
                  ),
                )
              else
                Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        imagen!,
                        width: double.infinity,
                        height: 250,
                        fit: BoxFit.cover,
                      ),
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      height: 45,
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: guardandoDatos ? null : abrirCamara,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Cambiar fotografia'),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 24),

              const Text(
                'Tipo de fotografia',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: subtipoSeleccionado,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Subtipo',
                ),
                items: subtipos.map((subtipo) {
                  return DropdownMenuItem<String>(
                    value: subtipo,
                    child: Text(subtipo),
                  );
                }).toList(),
                onChanged: guardandoDatos
                    ? null
                    : (valor) {
                        setState(() {
                          subtipoSeleccionado = valor;
                        });
                      },
              ),

              const SizedBox(height: 24),

              const Text(
                'Descripcion',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: descripcionController,
                enabled: !guardandoDatos,
                maxLines: 3,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Descripcion de la fotografia',
                ),
                onChanged: (_) {
                  setState(() {});
                },
              ),

              const SizedBox(height: 24),

              const Text(
                'Ubicacion',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: obteniendoUbicacion || guardandoDatos
                      ? null
                      : obtenerUbicacion,
                  icon: const Icon(Icons.location_on),
                  label: Text(
                    obteniendoUbicacion
                        ? 'Obteniendo ubicacion...'
                        : 'Ubicacion actual',
                  ),
                ),
              ),

              const SizedBox(height: 16),

              if (posicionActual != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Ubicacion obtenida',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          'Latitud: '
                          '${posicionActual!.latitude}',
                        ),

                        Text(
                          'Longitud: '
                          '${posicionActual!.longitude}',
                        ),

                        const SizedBox(height: 8),

                        Text(
                          'Precision: '
                          '${posicionActual!.accuracy.toStringAsFixed(2)} m',
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 32),

              SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: datosCompletos && !guardandoDatos
                      ? guardarDatosLocalmente
                      : null,
                  icon: guardandoDatos
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    guardandoDatos ? 'Guardando...' : 'Guardar datos',
                  ),
                ),
              ),

              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: () async {
                  await SyncService.instance.sincronizarTodo();
                },
                icon: const Icon(Icons.sync),
                label: const Text('Sincronizar datos'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
