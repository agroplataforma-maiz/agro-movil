class Organizacion {
  final String id;
  final String nombre;
  final String descripcion;
  final bool activo;

  Organizacion({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.activo,
  });

  factory Organizacion.fromJson(Map<String, dynamic> json) {
    return Organizacion(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      descripcion: json['descripcion']?.toString() ?? '',
      activo: json['activo'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
    };
  }
}