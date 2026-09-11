import 'prioridad_conexion_service.dart';

class PrioridadDescargaService {
  static final PrioridadDescargaService instance =
      PrioridadDescargaService._internal();

  PrioridadDescargaService._internal();

  final PrioridadConexionService _conexionService =
      PrioridadConexionService.instance;

  Future<int?> obtenerLimiteFotoKb() async {
    final conexion =
        await _conexionService.obtenerTipoConexion();

    switch (conexion) {
      case TipoConexion.wifi:
      case TipoConexion.cincoG:
        return null;

      case TipoConexion.cuatroG:
        return 2048;

      case TipoConexion.tresG:
        return 500;

      case TipoConexion.dosG:
      case TipoConexion.sinConexion:
        return 0;

      case TipoConexion.desconocida:
        return 500;
    }
  }

  Future<bool> puedeDescargarFoto(int pesoKb) async {
    final limite = await obtenerLimiteFotoKb();

    if (limite == null) {
      return true;
    }

    if (limite == 0) {
      return false;
    }

    return pesoKb <= limite;
  }
}