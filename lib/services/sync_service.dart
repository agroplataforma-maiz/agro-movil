import '../repo/usuario_repo.dart';
import 'api_service.dart';

class SyncService {
  static final SyncService instance =
      SyncService._internal();

  final UsuarioRepo _usuarioRepo = UsuarioRepo();
  final ApiService _apiService = ApiService();

  bool _sincronizando = false;

  SyncService._internal();

Future<void> sincronizarUsuarios() async {
  if (_sincronizando) {
    return;
  }

  _sincronizando = true;

  try {
    final pendientes =
        await _usuarioRepo.obtenerPendientes();

    for (final usuario in pendientes) {
      try {
        await _apiService.enviarUsuario(usuario);

        await _usuarioRepo.marcarComoSincronizado(
          usuario.syncId,
        );

        print(
          'Usuario sincronizado correctamente: ${usuario.username}',
        );
      } catch (e) {
        final error = e.toString();

        if (error.contains(
          'Username o email ya registrado',
        )) {
          await _usuarioRepo.marcarComoSincronizado(
            usuario.syncId,
          );

          print(
            'Usuario ya existia en el servidor, '
            'marcado como sincronizado: ${usuario.username}',
          );
        } else {
          print(
            'Error sincronizando ${usuario.username}: $e',
          );
        }
      }
    }
  } finally {
    _sincronizando = false;
  }
} 
}