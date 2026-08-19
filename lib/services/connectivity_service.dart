import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'api_service.dart';
import 'sync_service.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  final SyncService _syncService = SyncService.instance;
  final ApiService _apiService = ApiService();

  StreamSubscription<List<ConnectivityResult>>? _subscription;

  bool _sincronizando = false;

  void iniciar() {
    _subscription = _connectivity.onConnectivityChanged.listen(
      (resultados) async {
        final hayConexion = resultados.any(
          (resultado) =>
              resultado == ConnectivityResult.wifi ||
              resultado == ConnectivityResult.mobile ||
              resultado == ConnectivityResult.ethernet,
        );

        if (!hayConexion) {
          return;
        }

        await _intentarSincronizar();
      },
    );
  }

  Future<void> _intentarSincronizar() async {
    if (_sincronizando) {
      return;
    }

    _sincronizando = true;

    try {
      await _apiService.probarConexion();

      await _syncService.sincronizarUsuarios();
    } catch (_) {
    } finally {
      _sincronizando = false;
    }
  }

  void detener() {
    _subscription?.cancel();
    _subscription = null;
  }
}