import '../models/usuario_model.dart';
import '../repo/usuario_repo.dart';
import '../services/api_service.dart';

class UsuarioService {
  final UsuarioRepo _usuarioRepo = UsuarioRepo();
  final ApiService _apiService = ApiService();

  Future<int> registrarUsuario({
    required String username,
    required String email,
    required String password,
    required String nombreCompleto,
    required String rol,
  }) async {
    final usernameLimpio = username.trim();
    final emailLimpio = email.trim();
    final nombreLimpio = nombreCompleto.trim();
    final rolLimpio = rol.trim();

    if (usernameLimpio.isEmpty) {
      throw Exception('El nombre de usuario es obligatorio.');
    }

    if (emailLimpio.isEmpty) {
      throw Exception('El correo electronico es obligatorio.');
    }

    if (password.isEmpty) {
      throw Exception('La contraseña es obligatoria.');
    }

    if (nombreLimpio.isEmpty) {
      throw Exception('El nombre completo es obligatorio.');
    }

    if (rolLimpio.isEmpty) {
      throw Exception('El rol es obligatorio.');
    }

    final existe = await _usuarioRepo.existeUsername(usernameLimpio);

    if (existe) {
      throw Exception('El nombre de usuario ya esta registrado.');
    }

    final usuarioTemporal = Usuario(
      syncId: '',
      username: usernameLimpio,
      email: emailLimpio,
      password: password,
      nombreCompleto: nombreLimpio,
      rol: rolLimpio,
      updatedAt: DateTime.now().toIso8601String(),
      sincronizado: false,
    );
    print(
      '=============================0listo para enviar=====================================',
    );
    final datosServidor = await _apiService.enviarUsuario(usuarioTemporal);
    final usuario = Usuario(
      syncId: datosServidor['id'].toString(),
      username: datosServidor['username'].toString(),
      email: datosServidor['email'].toString(),
      password: datosServidor['password'].toString(),
      nombreCompleto: datosServidor['nombre_completo'].toString(),
      rol: datosServidor['rol'].toString(),
      updatedAt: DateTime.now().toIso8601String(),
      sincronizado: true,
    );

    return await _usuarioRepo.insertarUsuario(usuario);
  }

  Future<List<Usuario>> obtenerUsuarios() async {
    return await _usuarioRepo.obtenerUsuarios();
  }

}
