import 'package:geolocator/geolocator.dart';

class UbicacionService {
  static Future<LocationPermission> obtenerPermiso() async {
    return await Geolocator.checkPermission();
  }

  static Future<bool> servicioActivo() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  static Future<LocationAccuracyStatus> obtenerPrecision() async {
    return await Geolocator.getLocationAccuracy();
  }

  static Future<bool> tieneUbicacionPrecisa() async {
    final permiso = await Geolocator.checkPermission();

    if (permiso == LocationPermission.denied ||
        permiso == LocationPermission.deniedForever) {
      return false;
    }

    final precision = await Geolocator.getLocationAccuracy();

    return precision == LocationAccuracyStatus.precise;
  }

  static Future<LocationPermission> solicitarPermiso() async {
    return await Geolocator.requestPermission();
  }

  static Future<bool> abrirAjustesAplicacion() async {
    return await Geolocator.openAppSettings();
  }

  static Future<bool> abrirAjustesUbicacion() async {
    return await Geolocator.openLocationSettings();
  }

  static Future<Position?> obtenerPosicion() async {
    final servicio = await servicioActivo();

    if (!servicio) {
      return null;
    }

    var permiso = await Geolocator.checkPermission();

    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }

    if (permiso == LocationPermission.denied ||
        permiso == LocationPermission.deniedForever) {
      return null;
    }

    final precision = await Geolocator.getLocationAccuracy();

    if (precision != LocationAccuracyStatus.precise) {
      return null;
    }

    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }
}