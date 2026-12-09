import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AgromaizLoadingOverlay extends StatefulWidget {
  final bool visible;
  final String mensaje;
  final String? logoAsset;
  final double logoSize;

  const AgromaizLoadingOverlay({
    super.key,
    required this.visible,
    this.mensaje = 'Cargando...',
    this.logoAsset = 'lib/assets/Icono_maiz.png',
    this.logoSize = 92,
  });

  @override
  State<AgromaizLoadingOverlay> createState() => _AgromaizLoadingOverlayState();
}

class _AgromaizLoadingOverlayState extends State<AgromaizLoadingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  );

  @override
  void initState() {
    super.initState();
    if (widget.visible) _rotation.repeat();
  }

  @override
  void didUpdateWidget(covariant AgromaizLoadingOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) {
      _rotation.repeat();
    } else if (!widget.visible && oldWidget.visible) {
      _rotation.stop();
    }
  }

  @override
  void dispose() {
    _rotation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) return const SizedBox.shrink();

    return Positioned.fill(
      child: Stack(
        children: [
          const ModalBarrier(dismissible: false, color: Color(0xD9000000)),
          Center(
            child: Semantics(
              liveRegion: true,
              label: widget.mensaje,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RotationTransition(
                    turns: _rotation,
                    child: SizedBox(
                      width: widget.logoSize,
                      height: widget.logoSize,
                      child: Image.asset(
                        'lib/assets/Icono_maiz.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.image_not_supported_outlined,
                          size: widget.logoSize * 0.6,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    widget.mensaje,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.spaceMono(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}