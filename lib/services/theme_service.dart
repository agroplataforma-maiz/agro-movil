import 'package:shared_preferences/shared_preferences.dart';

class ThemeService {
  static const String themeKey = 'modo_oscuro';

  Future<bool> obtenerModoOscuro() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(themeKey) ?? false;
  }

  Future<void> guardarModoOscuro(bool modoOscuro) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(themeKey, modoOscuro);
  }
}
