import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/usuarios_service.dart';
import '../services/sync_service.dart';

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key});

  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _formKey = GlobalKey<FormState>();

  final nombreController = TextEditingController();
  final usuarioController = TextEditingController();
  final emailController = TextEditingController();
  final contraController = TextEditingController();
  final confirmController = TextEditingController();

  final UsuarioService _usuarioService = UsuarioService();
  final SyncService _syncService = SyncService.instance;

  bool mostrarContrasena = false;
  bool mostrarConfirmacion = false;
  bool cargando = false;

  @override
  void dispose() {
    nombreController.dispose();
    usuarioController.dispose();
    emailController.dispose();
    contraController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  String? validarNombre(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingresa el nombre completo';
    }

    if (value.trim().length < 3) {
      return 'El nombre debe tener al menos 3 caracteres';
    }

    return null;
  }

  String? validarUsuario(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingresa un nombre de usuario';
    }

    if (value.trim().length < 4) {
      return 'El usuario debe tener al menos 4 caracteres';
    }

    return null;
  }

  String? validarEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingresa un correo electrónico';
    }

    final emailRegex = RegExp(
      r'^[\w\.-]+@[\w\.-]+\.\w+$',
    );

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Ingresa un correo electrónico válido';
    }

    return null;
  }

  String? validarContrasena(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ingresa una contraseña';
    }

    if (value.length < 8) {
      return 'Debe tener al menos 8 caracteres';
    }

    return null;
  }

  String? validarConfirmacion(String? value) {
    if (value == null || value.isEmpty) {
      return 'Confirma la contraseña';
    }

    if (value != contraController.text) {
      return 'Las contraseñas no coinciden';
    }

    return null;
  }

  Future<void> crearUsuario() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      cargando = true;
    });

    try {
      await _usuarioService.registrarUsuario(
        username: usuarioController.text.trim(),
        email: emailController.text.trim(),
        password: contraController.text,
        nombreCompleto: nombreController.text.trim(),
        rol: 'visualizador',
      );

      bool sincronizado = false;

      try {
        await _syncService.sincronizarUsuarios();
        sincronizado = true;
      } catch (_) {
        sincronizado = false;
      }

      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            sincronizado
                ? 'Usuario registrado y sincronizado correctamente.'
                : 'Usuario guardado localmente. Se sincronizará cuando haya conexión.',
          ),
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      String mensaje = e.toString();

      if (mensaje.startsWith('Exception: ')) {
        mensaje = mensaje.substring(11);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensaje),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const verdeCultivo = Color(0xFF356B4F);
    const tierra = Color(0xFFF4EFE4);
    const doradoMaiz = Color(0xFFD4A73A);
    const textoPrincipal = Color(0xFF26332C);
    const borde = Color(0xFFD7DED8);

    return Scaffold(
      backgroundColor: tierra,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 12,
                  top: 8,
                ),
                child: IconButton(
                  onPressed: cargando
                      ? null
                      : () {
                          Navigator.pop(context);
                        },
                  icon: const Icon(
                    Icons.arrow_back,
                    color: textoPrincipal,
                  ),
                  tooltip: 'Regresar',
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 430,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Registro de usuarios',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.dmSerifDisplay(
                            fontSize: 40,
                            color: doradoMaiz,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Card(
                          margin: EdgeInsets.zero,
                          elevation: 3,
                          shadowColor: Colors.black.withValues(
                            alpha: 0.08,
                          ),
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ingresa los datos del usuario',
                                    style: GoogleFonts.spaceMono(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: textoPrincipal,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Todos los campos son obligatorios',
                                    style: GoogleFonts.spaceMono(
                                      fontSize: 11,
                                      color: const Color(0xFF68736C),
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  TextFormField(
                                    controller: nombreController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    validator: validarNombre,
                                    decoration: _decoracion(
                                      label: 'Nombre completo *',
                                      hint: 'Ej. Isaac Clark',
                                      icon: Icons.person_2,
                                      verdeCultivo: verdeCultivo,
                                      borde: borde,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: usuarioController,
                                    validator: validarUsuario,
                                    textInputAction: TextInputAction.next,
                                    decoration: _decoracion(
                                      label: 'Nombre de usuario *',
                                      hint: 'Ej. Isaac123',
                                      icon: Icons.person,
                                      verdeCultivo: verdeCultivo,
                                      borde: borde,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: emailController,
                                    validator: validarEmail,
                                    keyboardType:
                                        TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: _decoracion(
                                      label: 'Correo electrónico *',
                                      hint: 'Ej. correo@ejemplo.com',
                                      icon: Icons.email,
                                      verdeCultivo: verdeCultivo,
                                      borde: borde,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: contraController,
                                    obscureText: !mostrarContrasena,
                                    validator: validarContrasena,
                                    textInputAction: TextInputAction.next,
                                    decoration: _decoracion(
                                      label: 'Contraseña *',
                                      hint: 'Mínimo 8 caracteres',
                                      icon: Icons.lock,
                                      verdeCultivo: verdeCultivo,
                                      borde: borde,
                                      suffixIcon: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            mostrarContrasena =
                                                !mostrarContrasena;
                                          });
                                        },
                                        icon: Icon(
                                          mostrarContrasena
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                          color: verdeCultivo,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: confirmController,
                                    obscureText: !mostrarConfirmacion,
                                    validator: validarConfirmacion,
                                    textInputAction: TextInputAction.done,
                                    decoration: _decoracion(
                                      label: 'Confirmar contraseña *',
                                      hint: 'Repite tu contraseña',
                                      icon: Icons.lock_person,
                                      verdeCultivo: verdeCultivo,
                                      borde: borde,
                                      suffixIcon: IconButton(
                                        onPressed: () {
                                          setState(() {
                                            mostrarConfirmacion =
                                                !mostrarConfirmacion;
                                          });
                                        },
                                        icon: Icon(
                                          mostrarConfirmacion
                                              ? Icons.visibility_off
                                              : Icons.visibility,
                                          color: verdeCultivo,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  SizedBox(
                                    height: 52,
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed:
                                          cargando ? null : crearUsuario,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: verdeCultivo,
                                        foregroundColor: Colors.white,
                                        elevation: 1,
                                        shadowColor: Colors.black.withValues(
                                          alpha: 0.15,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: cargando
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : Text(
                                              'Crear Usuario',
                                              style:
                                                  GoogleFonts.spaceMono(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _decoracion({
    required String label,
    required String hint,
    required IconData icon,
    required Color verdeCultivo,
    required Color borde,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      hintStyle: GoogleFonts.spaceMono(
        color: const Color(0xFF9AA39D),
        fontSize: 13,
      ),
      labelStyle: GoogleFonts.spaceMono(
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: verdeCultivo,
      ),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFF8FAF8),
      contentPadding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: borde,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: borde,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Color(0xFF356B4F),
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Colors.red,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(
          color: Colors.red,
          width: 1.5,
        ),
      ),
    );
  }
}