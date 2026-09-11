import 'package:flutter/material.dart';

const Color naranja = Color(0xFFE58A2B);
const Color texto = Color(0xFF26332C);
const Color textoSecundario = Color(0xFF68736C);

class ErrorServidorWidget extends StatelessWidget {
  final String titulo;
  final String mensaje;
  final String errorTecnico;
  final VoidCallback? onReintentar;

  const ErrorServidorWidget({
    super.key,
    required this.titulo,
    required this.mensaje,
    required this.errorTecnico,
    this.onReintentar,
  });

  void _mostrarErrorTecnico(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Detalle tecnico'),
          content: SingleChildScrollView(
            child: SelectableText(
              errorTecnico,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8F0),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFFFFD9A8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: naranja,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: texto,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            mensaje,
            style: const TextStyle(
              fontSize: 12,
              color: textoSecundario,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              TextButton.icon(
                onPressed: () {
                  _mostrarErrorTecnico(context);
                },
                icon: const Icon(
                  Icons.code,
                  size: 18,
                ),
                label: const Text(
                  'Ver error tecnico',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: texto,
                  padding: EdgeInsets.zero,
                ),
              ),
              if (onReintentar != null) ...[
                const SizedBox(width: 16),
                TextButton.icon(
                  onPressed: onReintentar,
                  icon: const Icon(
                    Icons.refresh,
                    size: 18,
                  ),
                  label: const Text('Reintentar'),
                  style: TextButton.styleFrom(
                    foregroundColor: texto,
                    padding: EdgeInsets.zero,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}