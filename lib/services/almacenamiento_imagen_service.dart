import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class AlmacenamientoImagenService {
  Future<Directory> _obtenerDirectorioImagenes() async {
    final directorioBase =
        await getApplicationDocumentsDirectory();

    final directorioImagenes = Directory(
      path.join(
        directorioBase.path,
        'agromaiz',
        'imagenes',
      ),
    );

    if (!await directorioImagenes.exists()) {
      await directorioImagenes.create(
        recursive: true,
      );
    }

    return directorioImagenes;
  }

  Future<File> guardarImagen(File imagen) async {
    final directorio =
        await _obtenerDirectorioImagenes();

    final extension = path.extension(imagen.path);

    final nombreArchivo =
        'imagen_${DateTime.now().millisecondsSinceEpoch}$extension';

    final destino = File(
      path.join(
        directorio.path,
        nombreArchivo,
      ),
    );

    return await imagen.copy(destino.path);
  }

  Future<void> eliminarImagen(String rutaArchivo) async {
    final archivo = File(rutaArchivo);

    if (await archivo.exists()) {
      await archivo.delete();
    }
  }

  Future<bool> existeImagen(String rutaArchivo) async {
    final archivo = File(rutaArchivo);

    return await archivo.exists();
  }
  
}