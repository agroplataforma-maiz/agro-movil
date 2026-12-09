class ParcelaModel {
  final String id;
  final String? nombre;
  final double? superficieHa;
  final int? sistemaManejoId;
  final String? tenencia;
  final String? topografia;
  final String productorId;
  final String? ubicacionId;
  final String poligono;
  final int? densidadPlantasHa;
  final String? observacionesSitio;
  final String? creadoEn;
  final String? actualizadoEn;

  ParcelaModel({
    required this.id,
    this.nombre,
    this.superficieHa,
    this.sistemaManejoId,
    this.tenencia,
    this.topografia,
    required this.productorId,
    this.ubicacionId,
    required this.poligono,
    this.densidadPlantasHa,
    this.observacionesSitio,
    this.creadoEn,
    this.actualizadoEn,
  });

  factory ParcelaModel.fromJson(Map<String, dynamic> json) {
    return ParcelaModel(
      id: json['id'].toString(),
      nombre: json['nombre'],
      superficieHa: json['superficie_ha'] != null
          ? double.tryParse(json['superficie_ha'].toString())
          : null,
      sistemaManejoId: json['sistema_manejo_id'],
      tenencia: json['tenencia'],
      topografia: json['topografia'],
      productorId: json['productor_id'].toString(),
      ubicacionId: json['ubicacion_id']?.toString(),
      poligono: json['poligono'].toString(),
      densidadPlantasHa: json['densidad_plantas_ha'],
      observacionesSitio: json['observaciones_sitio'],
      creadoEn: json['creado_en'],
      actualizadoEn: json['actualizado_en'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'superficie_ha': superficieHa,
      'sistema_manejo_id': sistemaManejoId,
      'tenencia': tenencia,
      'topografia': topografia,
      'productor_id': productorId,
      'ubicacion_id': ubicacionId,
      'poligono': poligono,
      'densidad_plantas_ha': densidadPlantasHa,
      'observaciones_sitio': observacionesSitio,
      'creado_en': creadoEn,
      'actualizado_en': actualizadoEn,
    };
  }

  factory ParcelaModel.fromMap(Map<String, dynamic> map) {
    return ParcelaModel(
      id: map['id'],
      nombre: map['nombre'],
      superficieHa: map['superficie_ha'] != null
          ? double.tryParse(map['superficie_ha'].toString())
          : null,
      sistemaManejoId: map['sistema_manejo_id'],
      tenencia: map['tenencia'],
      topografia: map['topografia'],
      productorId: map['productor_id'],
      ubicacionId: map['ubicacion_id'],
      poligono: map['poligono'],
      densidadPlantasHa: map['densidad_plantas_ha'],
      observacionesSitio: map['observaciones_sitio'],
      creadoEn: map['creado_en'],
      actualizadoEn: map['actualizado_en'],
    );
  }
}