import 'dart:io';
import '../services/almacenamiento_imagen_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class CamaraScreen extends StatefulWidget {
  const CamaraScreen({super.key});

  @override
  State<CamaraScreen> createState() => _CamaraScreenState();
}

class _CamaraScreenState extends State<CamaraScreen> {
  final ImagePicker _picker = ImagePicker();
  final AlmacenamientoImagenService _almacenamientoImagen =
      AlmacenamientoImagenService();

  File? imagen;

  Future<void> abrirCamara() async {
    try {
      final XFile? foto = await _picker.pickImage(source: ImageSource.camera);

      if (foto == null) {
        return;
      }

      final archivoOriginal = File(foto.path);

      final archivoOptimizado = await _almacenamientoImagen.guardarImagen(
        archivoOriginal,
      );

      setState(() {
        imagen = archivoOptimizado;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error no se pudo procesar la camara: $e')),
      );
    }
  }

  void confirmarFotografia() {
    if (imagen == null) return;

    Navigator.pop(context, imagen);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Camara')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: imagen == null
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt, size: 100),
                            SizedBox(height: 16),
                            Text(
                              'No hay fotografias disponibles aun',
                              style: TextStyle(fontSize: 18),
                            ),
                          ],
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          imagen!,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),

              const SizedBox(height: 20),

              if (imagen == null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: abrirCamara,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Tomar una fotografia'),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: abrirCamara,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tomar otra'),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: confirmarFotografia,
                        icon: const Icon(Icons.check),
                        label: const Text('Confirmar'),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
