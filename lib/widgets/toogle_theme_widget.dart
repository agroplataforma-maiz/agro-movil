import 'package:flutter/material.dart';

class ThemeToggle extends StatelessWidget {
  final bool modoOscuro;
  final ValueChanged<bool> onChanged;

  const ThemeToggle({
    super.key,
    required this.modoOscuro,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: modoOscuro ? 'Cambiar a modo claro' : 'Cambiar a modo oscuro',
      onPressed: () {
        onChanged(!modoOscuro);
      },
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) {
          return RotationTransition(
            turns: animation,
            child: ScaleTransition(scale: animation, child: child),
          );
        },
        child: Icon(
          modoOscuro ? Icons.light_mode : Icons.dark_mode,
          key: ValueKey<bool>(modoOscuro),
        ),
      ),
    );
  }
}