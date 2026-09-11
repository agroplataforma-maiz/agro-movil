import 'package:flutter/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

enum TipoConexion {
  sinConexion,
  wifi,
  dosG,
  tresG,
  cuatroG,
  cincoG,
  desconocida,
}

class PrioridadConexionService {
  static final PrioridadConexionService instance =
      PrioridadConexionService._internal();

  static const MethodChannel _channel =
      MethodChannel('app/conexion');

  final Connectivity _connectivity = Connectivity();

  PrioridadConexionService._internal();

  Future<TipoConexion> obtenerTipoConexion() async {
    final conexiones = await _connectivity.checkConnectivity();

    if (conexiones.contains(ConnectivityResult.none)) {
      return TipoConexion.sinConexion;
    }

    if (conexiones.contains(ConnectivityResult.wifi)) {
      return TipoConexion.wifi;
    }

    if (conexiones.contains(ConnectivityResult.mobile)) {
      try {
        final tipo = await _channel.invokeMethod<String>(
          'obtenerTipoRedMovil',
        );

        switch (tipo) {
          case '2G':
            return TipoConexion.dosG;

          case '3G':
            return TipoConexion.tresG;

          case '4G':
            return TipoConexion.cuatroG;

          case '5G':
            return TipoConexion.cincoG;

          default:
            return TipoConexion.desconocida;
        }
      } catch (e) {
        print('Error obteniendo tipo de red movil: $e');
        return TipoConexion.desconocida;
      }
    }

    return TipoConexion.desconocida;
  }
}