class RazaMaizModel {
  final int id;
  final String nombre;
  final String? descripcion;
  final String? tipoCiclo;
  final String? regionOrigen;
  final String? codigo;
  final bool esNativa;
  final String? creadoEn;
  final String? actualizadoEn;

  const RazaMaizModel({
    required this.id,
    required this.nombre,
    this.descripcion,
    this.tipoCiclo,
    this.regionOrigen,
    this.codigo,
    this.esNativa = false,
    this.creadoEn,
    this.actualizadoEn,
  });

  factory RazaMaizModel.fromJson(Map<String, dynamic> json) => RazaMaizModel(
    id: _toInt(json['id']) ?? 0,
    nombre: json['nombre']?.toString() ?? '',
    descripcion: json['descripcion']?.toString(),
    tipoCiclo: json['tipo_ciclo']?.toString(),
    regionOrigen: json['region_origen']?.toString(),
    codigo: json['codigo']?.toString(),
    esNativa: json['es_nativa'] == true,
    creadoEn: json['creado_en']?.toString(),
    actualizadoEn: json['actualizado_en']?.toString(),
  );

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}