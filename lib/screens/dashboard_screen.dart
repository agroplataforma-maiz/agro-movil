import 'package:agromaiz/screens/login_screen.dart';
import 'package:flutter/material.dart';

enum ModoAcceso {
  online,
  offlineConToken,
  offlineSinToken,
}

class DashboardScreen extends StatefulWidget {
  final ModoAcceso modoAcceso;

  const DashboardScreen({
    super.key,
    required this.modoAcceso,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  void cerrarSesion() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => const LoginScreen(),
      ),
    );
  }

  String get tituloModo {
    switch (widget.modoAcceso) {
      case ModoAcceso.online:
        return 'Modo online';

      case ModoAcceso.offlineConToken:
        return 'Modo offline';

      case ModoAcceso.offlineSinToken:
        return 'Modo captura offline';
    }
  }

  String get descripcionModo {
    switch (widget.modoAcceso) {
      case ModoAcceso.online:
        return 'Conectado al servidor. Tienes acceso completo a la aplicación.';

      case ModoAcceso.offlineConToken:
        return 'Sin conexión al servidor. Tienes acceso limitado usando tu sesión local.';

      case ModoAcceso.offlineSinToken:
        return 'Sin conexión y sin sesión. Puedes capturar información para sincronizarla después.';
    }
  }

  IconData get iconoModo {
    switch (widget.modoAcceso) {
      case ModoAcceso.online:
        return Icons.cloud_done_outlined;

      case ModoAcceso.offlineConToken:
        return Icons.cloud_off_outlined;

      case ModoAcceso.offlineSinToken:
        return Icons.wifi_off_outlined;
    }
  }

  Color get colorModo {
    switch (widget.modoAcceso) {
      case ModoAcceso.online:
        return Colors.green;

      case ModoAcceso.offlineConToken:
        return Colors.orange;

      case ModoAcceso.offlineSinToken:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            onPressed: cerrarSesion,
            icon: const Icon(Icons.logout),
            tooltip: 'Salir',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(
                      iconoModo,
                      size: 42,
                      color: colorModo,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            tituloModo,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            descripcionModo,
                            style: const TextStyle(
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 30),

            ElevatedButton(
              onPressed: () {
                // Más adelante:
                // capturar información
              },
              child: const Text(
                'Capturar información',
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton(
              onPressed: () {
                // Más adelante:
                // tomar fotografías
              },
              child: const Text(
                'Tomar fotografía',
              ),
            ),

            const Spacer(),

            OutlinedButton(
              onPressed: cerrarSesion,
              child: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}