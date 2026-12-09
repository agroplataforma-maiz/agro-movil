import 'dart:io';
import '../services/almacenamiento_imagen_service.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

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

  final Color verdeCultivo = const Color(0xFF356B4F);
  final Color tierra = const Color(0xFFF4EFE4);
  final Color doradoMaiz = const Color(0xFFD4A73A);
  final Color textoPrincipal = const Color(0xFF26332C);
  final Color textoSecundario = const Color(0xFF68736C);
  final Color borde = const Color(0xFFD7DED8);
  final Color fondoInput = const Color(0xFFF8FAF8);
  final Color verdeSuave = const Color(0xFFE8F0EA);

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

      if (!mounted) return;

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
      backgroundColor: tierra,
      appBar: AppBar(
        backgroundColor: tierra,
        foregroundColor: textoPrincipal,
        elevation: 0,
        title: Text(
          'Camara',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 28,
            color: textoPrincipal,
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Text(
              'Fotografia',
              style: GoogleFonts.dmSerifDisplay(
                fontSize: 32,
                color: textoPrincipal,
              ),
            ),

            const SizedBox(height: 6),

            Text(
              imagen == null
                  ? 'Toma una fotografia para continuar'
                  : 'Revisa la fotografia antes de confirmarla',
              style: GoogleFonts.spaceMono(
                fontSize: 12,
                color: textoSecundario,
              ),
            ),

            const SizedBox(height: 20),

            Container(
              width: double.infinity,
              height: MediaQuery.of(context).size.height * 0.55,
              decoration: BoxDecoration(
                color: fondoInput,
                border: Border.all(color: borde),
                borderRadius: BorderRadius.circular(18),
              ),
              child: imagen == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: verdeSuave,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.camera_alt_outlined,
                            size: 56,
                            color: verdeCultivo,
                          ),
                        ),

                        const SizedBox(height: 20),

                        Text(
                          'No hay fotografia',
                          style: GoogleFonts.spaceMono(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: textoPrincipal,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 30),
                          child: Text(
                            'Toma una fotografia para agregarla a los datos de la parcela.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.spaceMono(
                              fontSize: 11,
                              color: textoSecundario,
                            ),
                          ),
                        ),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: Image.file(
                        imagen!,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Icon(
                              Icons.broken_image_outlined,
                              size: 60,
                              color: textoSecundario,
                            ),
                          );
                        },
                      ),
                    ),
            ),

            const SizedBox(height: 20),

            if (imagen == null)
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: abrirCamara,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(
                    'Tomar una fotografia',
                    style: GoogleFonts.spaceMono(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: verdeCultivo,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: abrirCamara,
                        icon: Icon(Icons.refresh, color: verdeCultivo),
                        label: Text(
                          'Tomar otra',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: verdeCultivo,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: borde),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: confirmarFotografia,
                        icon: const Icon(Icons.check),
                        label: Text(
                          'Confirmar',
                          style: GoogleFonts.spaceMono(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: verdeCultivo,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 12),

            if (imagen != null)
              Center(
                child: Text(
                  'La fotografia sera procesada y almacenada localmente.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.spaceMono(
                    fontSize: 10,
                    color: textoSecundario,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}