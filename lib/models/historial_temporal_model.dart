import 'dart:convert';

class HistorialTemporalModel {
  final String? id;
  final String parcelaId;
  final String fechaEvento;
  final String tipoEvento;
  final String moduloOrigen;
  final Map<String, dynamic>? ubicacion;
  final String? descripcion;
  final List<Map<String, dynamic>> evidencias;
  final Map<String, dynamic> datos;

  const HistorialTemporalModel({
    this.id,
    required this.parcelaId,
    required this.fechaEvento,
    required this.tipoEvento,
    this.moduloOrigen = 'manual',
    this.ubicacion,
    this.descripcion,
    this.evidencias = const [],
    this.datos = const {},
  });

  factory HistorialTemporalModel.fromJson(Map<String, dynamic> json) {
    final rawEvidencias = json['evidencias'];
    final rawDatos = json['datos'];
    return HistorialTemporalModel(
      id: (json['id'] ?? json['_id'])?.toString(),
      parcelaId: (json['parcela_id'] ?? '').toString(),
      fechaEvento: (json['fecha_evento'] ?? '').toString(),
      tipoEvento: (json['tipo_evento'] ?? '').toString(),
      moduloOrigen: (json['modulo_origen'] ?? 'manual').toString(),
      ubicacion: json['ubicacion'] is Map
          ? Map<String, dynamic>.from(json['ubicacion'] as Map)
          : null,
      descripcion: json['descripcion']?.toString(),
      evidencias: rawEvidencias is List
          ? rawEvidencias
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : const [],
      datos: rawDatos is Map ? Map<String, dynamic>.from(rawDatos) : const {},
    );
  }

  Map<String, dynamic> toJson() => {
    'parcela_id': parcelaId,
    'fecha_evento': fechaEvento,
    'tipo_evento': tipoEvento,
    'modulo_origen': moduloOrigen,
    if (ubicacion != null && ubicacion!.isNotEmpty) 'ubicacion': ubicacion,
    if (descripcion != null && descripcion!.trim().isNotEmpty)
      'descripcion': descripcion!.trim(),
    'evidencias': evidencias,
    'datos': datos,
  };

  static Map<String, dynamic> objetoJson(
    String texto, {
    String campo = 'datos',
  }) {
    if (texto.trim().isEmpty) return {};
    final valor = jsonDecode(texto);
    if (valor is! Map) throw const FormatException('Debe ser un objeto JSON.');
    return Map<String, dynamic>.from(valor);
  }
}
