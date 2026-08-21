import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class CamaraScreen extends StatefulWidget {
  const CamaraScreen({super.key});

  @override
  State<CamaraScreen> createState() => _CamaraScreenState();
}

class _CamaraScreenState extends State<CamaraScreen> {
  final ImagePicker _picker = ImagePicker();

  File? imagen;

  Future<void> abrirCamara() async {
    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (foto == null) {
        return;
      }

      setState(() {
        imagen = File(foto.path);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No se pudo abrir la camara: $e',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Camara'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Expanded(
                child: imagen == null
                    ? const Center(
                        child: Column(
                          mainAxisAlignment:
                              MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt,
                              size: 100,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No hay fotografias',
                              style: TextStyle(
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ClipRRect(
                        borderRadius:
                            BorderRadius.circular(12),
                        child: Image.file(
                          imagen!,
                          width: double.infinity,
                          fit: BoxFit.contain,
                        ),
                      ),
              ),
        
              const SizedBox(height: 20),
        
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: abrirCamara,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text(
                    'Tomar fotografia',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}