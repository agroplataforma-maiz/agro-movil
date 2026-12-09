import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';

import 'api_service.dart';
import 'prioridad_conexion_service.dart';
import 'sync_service.dart';

class ConnectivityService {
  ConnectivityService._internal();

  static final ConnectivityService instance = ConnectivityService._internal();

  final Connectivity _connectivity = Connectivity();
  final SyncService _syncService = SyncService.instance;
  final ApiService _apiService = ApiService();
  final PrioridadConexionService _prioridadConexion =
      PrioridadConexionService.instance;

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  GlobalKey<NavigatorState>? _navigatorKey;

  String? _usuarioId;

  bool _sincronizando = false;
  bool _dialogoMostrado = false;

  TipoConexion? _ultimaConexion;

  void configurarNavigator(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
  }

  Future<void> iniciar(String usuarioId) async {
    _usuarioId = usuarioId;

    await _subscription?.cancel();

    _ultimaConexion = null;
    _dialogoMostrado = false;

    _subscription = _connectivity.onConnectivityChanged.listen((
      resultados,
    ) async {
      await _procesarCambioConexion();
    });

    await _procesarCambioConexion();
  }

  Future<void> detener() async {
    await _subscription?.cancel();

    _subscription = null;

    _usuarioId = null;
    _ultimaConexion = null;
    _dialogoMostrado = false;
  }

  Future<void> _procesarCambioConexion() async {
    if (_usuarioId == null) {
      return;
    }

    final tipo = await _prioridadConexion.obtenerTipoConexion();

    print('==========================================');
    print('CAMBIO DE CONEXION');
    print('Tipo: $tipo');
    print('Usuario: $_usuarioId');
    print('==========================================');

    if (tipo == TipoConexion.sinConexion) {
      _ultimaConexion = tipo;
      return;
    }

    final conexionAnterior = _ultimaConexion;

    _ultimaConexion = tipo;

    if (tipo == TipoConexion.wifi) {
      await _sincronizarAutomaticamente();
      return;
    }

    if (_esDatosMoviles(tipo)) {
      final entroEnDatosMoviles =
          conexionAnterior == null || !_esDatosMoviles(conexionAnterior);

      if (entroEnDatosMoviles) {
        await _preguntarSincronizacionMovil();
      }

      return;
    }

    if (tipo == TipoConexion.desconocida) {
      return;
    }
  }

  bool _esDatosMoviles(TipoConexion tipo) {
    return tipo == TipoConexion.dosG ||
        tipo == TipoConexion.tresG ||
        tipo == TipoConexion.cuatroG ||
        tipo == TipoConexion.cincoG;
  }

  Future<void> _sincronizarAutomaticamente() async {
    if (_sincronizando) {
      return;
    }

    final usuarioId = _usuarioId;

    if (usuarioId == null) {
      return;
    }

    _sincronizando = true;

    try {
      await _apiService.probarConexion();

      await _syncService.sincronizarTodo(usuarioId);
    } catch (e) {
      print('Error sincronizando automaticamente: $e');
    } finally {
      _sincronizando = false;
    }
  }

  Future<void> _preguntarSincronizacionMovil() async {
    if (_dialogoMostrado) {
      return;
    }

    final context = _navigatorKey?.currentContext;

    if (context == null) {
      return;
    }

    _dialogoMostrado = true;

    final tipo = await _prioridadConexion.obtenerTipoConexion();

    if (!_esDatosMoviles(tipo)) {
      _dialogoMostrado = false;
      return;
    }

    final sincronizar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Datos moviles detectados'),
          content: const Text(
            'El telefono esta conectado mediante datos moviles.\n\n'
            'Hay informacion pendiente que puede sincronizarse con el servidor. '
            'Esto puede consumir datos moviles.\n\n'
            '¿Deseas sincronizar ahora?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(false);
              },
              child: const Text('Ahora no'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(true);
              },
              child: const Text('Sincronizar'),
            ),
          ],
        );
      },
    );

    _dialogoMostrado = false;

    if (sincronizar != true) {
      print('El usuario rechazo la sincronizacion por datos moviles.');
      return;
    }

    await _sincronizarAutomaticamente();
  }

  Future<void> sincronizarAhoraSiCorresponde() async {
    if (_usuarioId == null) {
      return;
    }

    final tipo = await _prioridadConexion.obtenerTipoConexion();

    print('==========================================');
    print('SOLICITUD DE SINCRONIZACION');
    print('Conexion actual: $tipo');
    print('Usuario: $_usuarioId');
    print('==========================================');

    if (tipo == TipoConexion.wifi) {
      await _sincronizarAutomaticamente();
      return;
    }

    if (_esDatosMoviles(tipo)) {
      await _preguntarSincronizacionMovil();
      return;
    }

    print('No hay conexion disponible para sincronizar.');
  }
}