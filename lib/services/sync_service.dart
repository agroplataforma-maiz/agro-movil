import 'dart:io';

import '../repo/usuario_repo.dart';
import '../repo/imagen_repo.dart';
import 'api_service.dart';
import 'package:path/path.dart' as path;
import 'almacenamiento_imagen_service.dart';

class SyncService {
  static final SyncService instance = SyncService._internal();

  final UsuarioRepo _usuarioRepo = UsuarioRepo();
  final ImagenRepository _imagenRepository = ImagenRepository();

  final ApiService _apiService = ApiService();

  final AlmacenamientoImagenService _almacenamientoImagen =
      AlmacenamientoImagenService();

  bool _sincronizando = false;

  SyncService._internal();

  Future<void> sincronizarUsuarios() async {
    try {
      final pendientes = await _usuarioRepo.obtenerPendientes();

      for (final usuario in pendientes) {
        try {
          await _apiService.enviarUsuario(usuario);

          await _usuarioRepo.marcarComoSincronizado(usuario.syncId);

          print(
            'Usuario sincronizado correctamente: '
            '${usuario.username}',
          );
        } catch (e) {
          final error = e.toString();

          if (error.contains('Username o email ya registrado')) {
            await _usuarioRepo.marcarComoSincronizado(usuario.syncId);

            print(
              'Usuario ya existia en el servidor, '
              'marcado como sincronizado: '
              '${usuario.username}',
            );
          } else {
            print(
              'Error sincronizando '
              '${usuario.username}: $e',
            );
          }
        }
      }
    } catch (e) {
      print('Error obteniendo usuarios pendientes: $e');
    }
  }

  Future<void> sincronizarImagenes() async {
    try {
      final pendientes = await _imagenRepository.obtenerImagenesPendientes();

      for (final imagen in pendientes) {
        try {
          final existe = await _almacenamientoImagen.existeImagen(
            imagen.rutaArchivo,
          );

          if (!existe) {
            await _imagenRepository.eliminarImagen(imagen.id!);

            print(
              'Imagen local no encontrada, '
              'se elimino de pendientes: '
              '${imagen.id}',
            );

            continue;
          }

          final archivo = File(imagen.rutaArchivo);

          print('Sincronizando imagen: ''${imagen.id}',);
          print('Ruta: ${imagen.rutaArchivo}');
          print('Nombre: ${imagen.nombreArchivo}');
          print('Parcela: ${imagen.parcelaId}');
          print('Latitud: ${imagen.latitud}');
          print('Longitud: ${imagen.longitud}');
          print('Altitud: ${imagen.altitudM}');
          print('Precision GPS: ''${imagen.precisionGps}',);
          print('Subtipo: ${imagen.subtipo}');
          print('Descripcion: ${imagen.descripcion}');
          print('UUID envio: ${imagen.uuidEnvio}');
          print('Extension: ''${path.extension(imagen.rutaArchivo)}',);

          await _apiService.enviarFotoParcela(
            parcelaId: imagen.parcelaId,
            archivo: archivo,
            nombreArchivo: imagen.nombreArchivo,
            subtipo: imagen.subtipo,
            descripcion: imagen.descripcion,
            uuidEnvio: imagen.uuidEnvio,
            latitud: imagen.latitud,
            longitud: imagen.longitud,
            altitudM: imagen.altitudM,
            precisionGps: imagen.precisionGps,
          );

          await _almacenamientoImagen.eliminarImagen(imagen.rutaArchivo);

          await _imagenRepository.eliminarImagen(imagen.id!);

          print(
            'Imagen sincronizada correctamente: '
            '${imagen.nombreArchivo}',
          );
        } catch (e) {
          print(
            'Error sincronizando imagen '
            '${imagen.id}: $e',
          );
        }
      }
    } catch (e) {
      print('Error obteniendo imagenes pendientes: $e');
    }
  }

  Future<void> sincronizarTodo() async {
    if (_sincronizando) {
      print('Ya hay una sincronizacion en proceso.');
      return;
    }

    _sincronizando = true;

    try {
      print(
        '================ INICIANDO SINCRONIZACION ================',
      );

      await sincronizarUsuarios();

      await sincronizarImagenes();

      print(
        '=============== SINCRONIZACION FINALIZADA ===============',
      );
    } finally {
      _sincronizando = false;
    }
  }
}
