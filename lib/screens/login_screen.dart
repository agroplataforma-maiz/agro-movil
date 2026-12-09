import 'package:Agromaiz/widgets/agromaiz_loading_widget.dart';
import 'package:flutter/material.dart';
import 'package:Agromaiz/screens/registro_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/dashboard_screen.dart';
import '../repo/usuario_repo.dart';
import '../services/api_service.dart';
import 'package:Agromaiz/models/usuario_model.dart';
import 'dart:io';
import 'package:Agromaiz/controllers/theme_controller.dart';
import 'package:Agromaiz/widgets/toogle_theme_widget.dart';
import '../services/connectivity_service.dart';
import 'package:Agromaiz/repo/descarga_offline_entrada_repo.dart';
import 'package:Agromaiz/database/agro_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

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

  bool cargando = false;
  bool mostrarPassword = false;
  @override
  void dispose() {
    usuarioController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    probarFirebase();
  }

  Future<void> probarFirebase() async {
    debugPrint('INICIANDO PRUEBA DE FIREBASE');

    try {
      final messaging = FirebaseMessaging.instance;

      final permiso = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      debugPrint('PERMISO FIREBASE: ${permiso.authorizationStatus}');

      final token = await messaging.getToken();

      if (token != null) {
        debugPrint('TOKEN FCM: $token');
      } else {
        debugPrint('TOKEN FCM: No disponible');
      }
    } catch (e) {
      debugPrint('ERROR FIREBASE: $e');
    }
  }

  Future<bool> verificarConexion() async {
    try {
      await _apiService.probarConexion();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> validarUsuarioLocal(String username, String password) async {
    final usuario = await _usuarioRepo.obtenerPorCredenciales(
      username,
      password,
    );

    return usuario != null;
  }

  Future<void> iniciarSesion() async {
    if (cargando) return;
    FocusScope.of(context).unfocus();

    setState(() {
      cargando = true;
    });

    final username = usuarioController.text.trim();
    final password = passwordController.text.trim();

    try {
      final conectado = await verificarConexion();

      if (conectado) {
        final datos = await _apiService.iniciarSesionServidor(
          username: username,
          password: password,
        );

        final usuarioServidor = datos['usuario'] as Map<String, dynamic>;

        final usuario = Usuario(
          syncId: usuarioServidor['id'].toString(),
          username: usuarioServidor['username'].toString(),
          email: usuarioServidor['email'].toString(),
          password: usuarioServidor['password'.toString()],
          nombreCompleto: usuarioServidor['nombre_completo'].toString(),
          rol: usuarioServidor['rol'].toString(),
          updatedAt: DateTime.now().toIso8601String(),
          sincronizado: true,
        );

        final rol = usuarioServidor['rol'].toString();

        final existe = await _usuarioRepo.obtenerPorSyncId(usuario.syncId);

        if (existe == null) {
          await _usuarioRepo.insertarUsuario(usuario);

          print(
            '=======================Se Guardo========================================',
          );
        } else {
          await _usuarioRepo.actualizarUsuario(usuario);

          print(
            '=======================Se Actualizo local========================================',
          );
        }

        ConnectivityService.instance.iniciar(usuario.syncId);

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DescargaOfflineEntrada(
              usuario: usuario,
              rol: rol,
              database: AgroDatabase.instance.database,
            ),
          ),
        );
      } else {
        final usuarioValido = await validarUsuarioLocal(username, password);

        if (!usuarioValido) {
          throw CredencialesIncorrectasException(
            'Usuario o contraseña incorrectos.',
          );
        }

        final usuarioLocal = await _usuarioRepo.obtenerPorUsername(username);

        if (usuarioLocal == null) {
          throw CredencialesIncorrectasException(
            'No se encontro el usuario local.',
          );
        }

        final rolLocal = usuarioLocal.rol;

        ConnectivityService.instance.iniciar(usuarioLocal.syncId);

        if (!mounted) return;

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardScreen(
              modoAcceso: ModoAcceso.offlineSinToken,
              rol: rolLocal,
              usuario: usuarioLocal,
            ),
          ),
        );
      }
    } on CredencialesIncorrectasException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } on ServidorNoDisponibleException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } on ErrorServidorException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.mensaje)));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al iniciar sesion: $e')));
    } finally {
      if (mounted) {
        setState(() {
          cargando = false;
        });
      }
    }
  }

  void entrarComoInvitado() {
    FocusScope.of(context).unfocus();

    final usuarioInvitado = Usuario(
      syncId: 'invitado',
      username: 'invitado',
      email: 'invitado@local',
      password: '',
      nombreCompleto: 'Usuario invitado',
      rol: 'invitado',
      updatedAt: DateTime.now().toIso8601String(),
      sincronizado: false,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardScreen(
          modoAcceso: ModoAcceso.offlineSinToken,
          rol: 'invitado',
          usuario: usuarioInvitado,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colores = theme.colorScheme;

    final verdeCultivo = colores.primary;
    final tierra = theme.scaffoldBackgroundColor;
    final doradoMaiz = colores.secondary;
    final textoPrincipal = colores.onSurface;
    final textoSecundario = colores.onSurfaceVariant;
    final borde = theme.dividerColor;

    return Scaffold(
      backgroundColor: tierra,
      body: Stack(
        children: [
          SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: ThemeToggle(
                      modoOscuro: ThemeController.of(context).modoOscuro,
                      onChanged: (valor) {
                        ThemeController.of(context).cambiarTema(valor);
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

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
                                color: colores.onSurfaceVariant,
                                fontSize: 13,
                              ),
                              prefixIcon: Icon(
                                Icons.person_outline,
                                color: verdeCultivo,
                              ),
                              filled: true,
                              fillColor: colores.surfaceContainerHighest,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borde),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borde),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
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
                                color: colores.onSurfaceVariant,
                                fontSize: 13,
                              ),
                              prefixIcon: Icon(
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
                              fillColor: colores.surfaceContainerHighest,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 16,
                                horizontal: 16,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borde),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: borde),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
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
                              child: Text(
                                cargando ? 'Iniciando sesión...' : 'Ingresar',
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
                                side: BorderSide(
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
                          const SizedBox(height: 12),

                          SizedBox(
                            height: 52,
                            child: OutlinedButton.icon(
                              onPressed: cargando ? null : entrarComoInvitado,
                              icon: const Icon(
                                Icons.visibility_outlined,
                                size: 21,
                              ),
                              label: Text(
                                'Entrar como invitado',
                                style: GoogleFonts.spaceMono(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: textoSecundario,
                                side: BorderSide(color: borde, width: 1.2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(width: 8),
                          Text(
                            'Tecnologico Nacional de Mexico',
                            style: GoogleFonts.spaceMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: textoSecundario,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        'Instituto Tecnologico de Ciudad Valles',
                        style: GoogleFonts.spaceMono(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: textoSecundario,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colores.surface,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: Image.asset(
                                  'lib/assets/LOGOTECNM.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 32,
                              color: colores.outlineVariant,
                            ),
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 42,
                                child: Image.asset(
                                  'lib/assets/secihti.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 32,
                              color: colores.outlineVariant,
                            ),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: Image.asset(
                                  'lib/assets/logotec.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ],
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
          AgromaizLoadingOverlay(
            visible: cargando,
            mensaje: 'Iniciando sesión...',
            // logoAsset: 'lib/assets/logo_agromaiz.png',
          ),
        ],
      ),
    );
  }

  Future<void> probarInternet(BuildContext context) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Probando conexión...'),
          ],
        ),
      ),
    );

    try {
      final socket = await Socket.connect(
        '8.8.8.8',
        53,
        timeout: const Duration(seconds: 5),
      );

      socket.destroy();

      if (context.mounted) {
        Navigator.pop(context);

        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Conexión exitosa'),
            content: const Text(
              'El telefono tiene conexion a Internet.\n\n'
              'Conexión con Google DNS (8.8.8.8): EXITOSA',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Aceptar'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);

        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Sin conexión'),
            content: Text(
              'No se pudo establecer conexión con '
              '8.8.8.8:53.\n\n'
              'El teléfono podría no tener acceso a Internet.\n\n'
              'Error: $e',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Aceptar'),
              ),
            ],
          ),
        );
      }
    }
  }
}