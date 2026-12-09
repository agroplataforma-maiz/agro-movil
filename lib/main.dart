import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'config/app_theme.dart';
import 'controllers/theme_controller.dart';
import 'screens/login_screen.dart';
import 'services/connectivity_service.dart';
import 'firebase_options.dart';
import 'package:Agromaiz/services/notifications_service.dart';
final GlobalKey<NavigatorState> appNavigatorKey =
    GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificacionesService.inicializar();

  ConnectivityService.instance.configurarNavigator(
    appNavigatorKey,
  );

  runApp(const AgromaizApp());
}

class AgromaizApp extends StatefulWidget {
  const AgromaizApp({super.key});

  @override
  State<AgromaizApp> createState() => _AgromaizAppState();
}

class _AgromaizAppState extends State<AgromaizApp> {
  final ThemeController _themeController = ThemeController();

  @override
  void initState() {
    super.initState();
    _themeController.inicializar();
  }

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ThemeControllerProvider(
      controller: _themeController,
      child: AnimatedBuilder(
        animation: _themeController,
        builder: (context, _) {
          if (_themeController.cargando) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'Agromaiz',
              theme: AppTheme.claro,
              navigatorKey: appNavigatorKey,
              home: const Scaffold(
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            );
          }

          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Agromaiz',
            navigatorKey: appNavigatorKey,
            theme: AppTheme.claro,
            darkTheme: AppTheme.oscuro,
            themeMode: _themeController.themeMode,
            home: const LoginScreen(),
          );
        },
      ),
    );
  }
}