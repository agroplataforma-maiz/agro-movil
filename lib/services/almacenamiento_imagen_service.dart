import 'dart:io';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class AlmacenamientoImagenService {
  Future<Directory> _obtenerDirectorioImagenes() async {
    final directorioBase = await getApplicationDocumentsDirectory();

    final directorioImagenes = Directory(
      path.join(directorioBase.path, 'agromaiz', 'imagenes'),
    );

    if (!await directorioImagenes.exists()) {
      await directorioImagenes.create(recursive: true);
    }

    return directorioImagenes;
  }

  Future<File> guardarImagen(File imagen) async {
    print('==========================GUARDAR IMAGEN=======================');
    final directorio = await _obtenerDirectorioImagenes();

    final nombreArchivo = 'imagen_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final destino = path.join(directorio.path, nombreArchivo);

    print(
      '====================================0INICIANDO COMPRESION=========================00',
    );
    final archivoComprimido = await FlutterImageCompress.compressAndGetFile(
      imagen.path,
      destino,
      minWidth: 1920,
      minHeight: 1920,
      quality: 80,
      format: CompressFormat.jpeg,
    );

    if (archivoComprimido == null) {
      throw Exception('No se pudo comprimir la imagen.');
    }

    print(
      'Imagen original: '
      '${(await imagen.length() / 1024 / 1024).toStringAsFixed(2)} MB',
    );

    print(
      'Imagen optimizada: '
      '${(await File(archivoComprimido.path).length() / 1024 / 1024).toStringAsFixed(2)} MB',
    );

    return File(archivoComprimido.path);
  }

  Future<void> eliminarImagen(String rutaArchivo) async {
    final archivo = File(rutaArchivo);

    if (await archivo.exists()) {
      await archivo.delete();
      print('==================IMAGEN ELIMINADA LOCALMENTE=================');
    }
  }

  Future<bool> existeImagen(String rutaArchivo) async {
    final archivo = File(rutaArchivo);

    return await archivo.exists();
  }
}