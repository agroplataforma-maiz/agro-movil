import 'package:flutter/material.dart';

import '../services/theme_service.dart';

class ThemeController extends ChangeNotifier {
  final ThemeService _themeService = ThemeService();

  bool _modoOscuro = false;
  bool _cargando = true;

  bool get modoOscuro => _modoOscuro;

  bool get cargando => _cargando;

  ThemeMode get themeMode {
    return _modoOscuro ? ThemeMode.dark : ThemeMode.light;
  }

  Future<void> inicializar() async {
    _modoOscuro = await _themeService.obtenerModoOscuro();

    _cargando = false;

    notifyListeners();
  }

  Future<void> cambiarTema(bool modoOscuro) async {
    _modoOscuro = modoOscuro;

    notifyListeners();

    await _themeService.guardarModoOscuro(modoOscuro);
  }

  Future<void> alternarTema() async {
    await cambiarTema(!_modoOscuro);
  }

  static ThemeController of(BuildContext context) {
    final provider = context
        .dependOnInheritedWidgetOfExactType<ThemeControllerProvider>();

    assert(
      provider != null,
      'ThemeControllerProvider no encontrado en el arbol de widgets.',
    );

    return provider!.notifier!;
  }
}

class ThemeControllerProvider extends InheritedNotifier<ThemeController> {
  const ThemeControllerProvider({
    super.key,
    required ThemeController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);
}
