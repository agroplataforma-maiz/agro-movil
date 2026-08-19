import 'package:uuid/uuid.dart';
import '../models/usuario_model.dart';
import '../repo/usuario_repo.dart';

class UsuarioService {
  final UsuarioRepo _usuarioRepo = UsuarioRepo();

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
      throw Exception(
        'El nombre de usuario es obligatorio.',
      );
    }

    if (emailLimpio.isEmpty) {
      throw Exception(
        'El correo electrónico es obligatorio.',
      );
    }

    if (password.isEmpty) {
      throw Exception(
        'La contraseña es obligatoria.',
      );
    }

    if (nombreLimpio.isEmpty) {
      throw Exception(
        'El nombre completo es obligatorio.',
      );
    }

    if (rolLimpio.isEmpty) {
      throw Exception(
        'El rol es obligatorio.',
      );
    }

    final existe = await _usuarioRepo.existeUsername(
      usernameLimpio,
    );

    if (existe) {
      throw Exception(
        'El nombre de usuario ya esta registrado.',
      );
    }

    final usuario = Usuario(
      syncId: const Uuid().v4(),
      username: usernameLimpio,
      email: emailLimpio,
      password: password,
      nombreCompleto: nombreLimpio,
      rol: rolLimpio,
      updatedAt: DateTime.now().toIso8601String(),
      sincronizado: false,
    );

    return await _usuarioRepo.insertarUsuario(
      usuario,
    );
  }

  Future<List<Usuario>> obtenerUsuarios() async {
    return await _usuarioRepo.obtenerUsuarios();
  }

}