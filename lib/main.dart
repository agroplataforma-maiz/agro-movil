import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'services/connectivity_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final connectivityService = ConnectivityService();
  connectivityService.iniciar();
  runApp(const AgromaizApp());
}

class AgromaizApp extends StatelessWidget {
  const AgromaizApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Agromaiz',

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2E7D32),
        ),
      ),

      home: const LoginScreen(),
    );
  }
}