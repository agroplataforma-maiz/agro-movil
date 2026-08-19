import 'package:agromaiz/models/usuario_model.dart';
import 'package:flutter/material.dart';
import 'package:agromaiz/screens/registro_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/dashboard_screen.dart';
import '../repo/usuario_repo.dart';
import '../services/api_service.dart';
import '../services/shared_preferences_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController usuarioController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final ApiService _apiService = ApiService();
  final UsuarioRepo _usuarioRepo = UsuarioRepo();
  final SharedPreferencesService _sharedPreferences =
      SharedPreferencesService();

  bool cargando = false;
  bool mostrarPassword = false;
  @override
  void dispose() {
    usuarioController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> iniciarSesion() async {
    FocusScope.of(context).unfocus();

    final username = usuarioController.text.trim();
    final password = passwordController.text;

    if (username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa tu nombre de usuario.')),
      );
      return;
    }

    if (password.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ingresa tu contraseña.')));
      return;
    }

    setState(() {
      cargando = true;
    });

    try {
      String? token = await _sharedPreferences.obtenerToken();

      bool tieneToken = token != null && token.isNotEmpty;

      if (tieneToken) {
        final expiracion = await _sharedPreferences.obtenerExpiracionToken();

        print('==============================');
        print('TOKEN');
        print('Existe: $tieneToken');
        print('Expira: $expiracion');

        if (expiracion != null) {
          final ahora = DateTime.now();

          print('Hora actual: $ahora');

          if (ahora.isBefore(expiracion)) {
            print('TOKEN: VIGENTE');
          } else {
            print('TOKEN: EXPIRADO');

            // Eliminar token expirado
            await _sharedPreferences.eliminarToken();

            token = null;
            tieneToken = false;
          }
        }

        print('==============================');
      }

      try {
        final datos = await _apiService.iniciarSesionServidor(
          username: username,
          password: password,
        );

        final usuarioServidor = datos['usuario'] as Map<String, dynamic>?;

        if (usuarioServidor == null) {
          throw Exception('El servidor no devolvio los datos del usuario.');
        }

        final usuario = Usuario(
          syncId: usuarioServidor['id'].toString(),

          username: usuarioServidor['username'].toString(),

          email: usuarioServidor['email'].toString(),

          password: usuarioServidor['password'].toString(),

          nombreCompleto: usuarioServidor['nombre_completo'].toString(),

          rol: usuarioServidor['rol'].toString(),

          updatedAt: DateTime.now().toIso8601String(),

          sincronizado: true,
        );

        final existe = await _usuarioRepo.existeUsername(usuario.username);

        if (!existe) {
          await _usuarioRepo.insertarUsuario(usuario);
        }

        if (!mounted) return;

        setState(() {
          cargando = false;
        });

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                const DashboardScreen(modoAcceso: ModoAcceso.online),
          ),
        );

        return;
      } catch (e) {
        print('No se pudo conectar al servidor: $e');

        final usuarioLocal = await _usuarioRepo.obtenerPorUsername(username);

        if (usuarioLocal != null) {
          final passwordHash = password;

          final passwordCorrecta = passwordHash == usuarioLocal.password;

          print(
            'Usuario local encontrado: '
            '${usuarioLocal.username}',
          );

          print(
            'Contraseña local correcta: '
            '$passwordCorrecta',
          );

          if (!passwordCorrecta) {
            if (!mounted) return;

            setState(() {
              cargando = false;
            });

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Usuario o contraseña incorrectos.'),
              ),
            );

            return;
          }

          if (tieneToken) {
            if (!mounted) return;

            setState(() {
              cargando = false;
            });

            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const DashboardScreen(
                  modoAcceso: ModoAcceso.offlineConToken,
                ),
              ),
            );

            return;
          }

          if (!mounted) return;

          setState(() {
            cargando = false;
          });

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  const DashboardScreen(modoAcceso: ModoAcceso.offlineSinToken),
            ),
          );

          return;
        }

        if (!mounted) return;

        setState(() {
          cargando = false;
        });

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                const DashboardScreen(modoAcceso: ModoAcceso.offlineSinToken),
          ),
        );
      }
    } catch (e) {
      print('Error iniciando sesion: $e');

      if (!mounted) return;

      setState(() {
        cargando = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ocurrio un error al iniciar sesion: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const verdeCultivo = Color(0xFF356B4F);
    const tierra = Color(0xFFF4EFE4);
    const doradoMaiz = Color(0xFFD4A73A);
    const textoPrincipal = Color(0xFF26332C);
    const textoSecundario = Color(0xFF68736C);
    const borde = Color(0xFFD7DED8);
    return Scaffold(
      backgroundColor: tierra,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 22),
                  Text(
                    'Agromaíz',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.dmSerifDisplay(
                      fontSize: 40,
                      color: doradoMaiz,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Huasteca Potosina · IT Ciudad Valles',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.spaceMono(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textoSecundario,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 34),
                  Card(
                    margin: EdgeInsets.zero,
                    elevation: 3,
                    shadowColor: Colors.black.withValues(alpha: 0.08),
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Bienvenido',
                            style: GoogleFonts.dmSerifDisplay(
                              fontSize: 28,
                              color: textoPrincipal,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            'Usuario',
                            style: GoogleFonts.spaceMono(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textoPrincipal,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: usuarioController,
                            textInputAction: TextInputAction.next,
                            style: GoogleFonts.spaceMono(
                              color: textoPrincipal,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ingresa tu usuario',
                              hintStyle: GoogleFonts.spaceMono(
                                color: const Color(0xFF9AA39D),
                                fontSize: 13,
                              ),
                              prefixIcon: const Icon(
                                Icons.person_outline,
                                color: verdeCultivo,
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF8FAF8),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: borde),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: borde),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: verdeCultivo,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Contraseña',
                            style: GoogleFonts.spaceMono(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textoPrincipal,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: passwordController,
                            obscureText: !mostrarPassword,
                            onSubmitted: (_) {
                              iniciarSesion();
                            },
                            style: GoogleFonts.spaceMono(
                              color: textoPrincipal,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Ingresa tu contraseña',
                              hintStyle: GoogleFonts.spaceMono(
                                color: const Color(0xFF9AA39D),
                                fontSize: 13,
                              ),
                              prefixIcon: const Icon(
                                Icons.lock_outline,
                                color: verdeCultivo,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () {
                                  setState(() {
                                    mostrarPassword = !mostrarPassword;
                                  });
                                },
                                icon: Icon(
                                  mostrarPassword
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                  color: verdeCultivo,
                                ),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFF8FAF8),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: borde),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: borde),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: verdeCultivo,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: cargando ? null : iniciarSesion,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: verdeCultivo,
                                foregroundColor: Colors.white,
                                elevation: 1,
                                shadowColor: Colors.black.withValues(
                                  alpha: 0.15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: cargando
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Ingresar',
                                      style: GoogleFonts.spaceMono(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: OutlinedButton(
                              onPressed: cargando
                                  ? null
                                  : () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const RegistroScreen(),
                                        ),
                                      );
                                    },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: verdeCultivo,
                                side: const BorderSide(
                                  color: verdeCultivo,
                                  width: 1.2,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Crear cuenta',
                                style: GoogleFonts.spaceMono(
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
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.eco_outlined,
                        size: 16,
                        color: doradoMaiz,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Tecnologico Nacional Campus Ciudad Valles',
                        style: GoogleFonts.spaceMono(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: textoSecundario,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
