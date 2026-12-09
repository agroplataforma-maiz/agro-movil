class GermoplasmaModel {
  final String? id;
  final String identificador;
  final String codigoAccesion;
  final String nombreLocal;
  final String nombreAsignadoProductor;
  final String? nombreLenguaOrig;
  final int? razaId;
  final int? colorGranoId;
  final String cicloVegetativo;
  final int? duracionDias;
  final int? estadoConservacionId;
  final int? origenMuestraId;
  final String comunidadId;
  final String ubicacionId;
  final String? tecnicoId;
  final String? productorId;
  final int? fuenteId;
  final String notas;
  final String estado;
  final String fechaRegistro;

  // colectorId se conserva como alias de compatibilidad con pantallas antiguas.
  String? get colectorId => tecnicoId;

  GermoplasmaModel({
    this.id,
    this.identificador = '',
    this.codigoAccesion = '',
    this.nombreLocal = '',
    this.nombreAsignadoProductor = '',
    this.nombreLenguaOrig,
    this.razaId,
    this.colorGranoId,
    this.cicloVegetativo = '',
    this.duracionDias,
    this.estadoConservacionId,
    this.origenMuestraId,
    this.comunidadId = '',
    this.ubicacionId = '',
    String? tecnicoId,
    String? colectorId,
    this.productorId,
    this.fuenteId,
    this.notas = '',
    this.estado = 'activo',
    this.fechaRegistro = '',
  }) : tecnicoId = tecnicoId ?? colectorId;

  factory GermoplasmaModel.fromJson(Map<String, dynamic> json) {
    return GermoplasmaModel(
      id: json['id']?.toString(),
      identificador: json['identificador']?.toString() ?? '',
      codigoAccesion: json['codigo_accesion']?.toString() ?? '',
      nombreLocal: json['nombre_local']?.toString() ?? '',
      nombreAsignadoProductor:
          json['nombre_asignado_productor']?.toString() ?? '',
      nombreLenguaOrig: json['nombre_lengua_orig']?.toString(),
      razaId: _toInt(json['raza_id']),
      colorGranoId: _toInt(json['color_grano_id']),
      cicloVegetativo: json['ciclo_vegetativo']?.toString() ?? '',
      duracionDias: _toInt(json['duracion_dias']),
      estadoConservacionId: _toInt(json['estado_conservacion_id']),
      origenMuestraId: _toInt(json['origen_muestra_id']),
      comunidadId: json['comunidad_id']?.toString() ?? '',
      ubicacionId: json['ubicacion_id']?.toString() ?? '',
      tecnicoId: (json['tecnico_id'] ?? json['colector_id'])?.toString(),
      productorId: json['productor_id']?.toString(),
      fuenteId: _toInt(json['fuente_id']),
      notas: json['notas']?.toString() ?? '',
      estado: json['estado']?.toString() ?? 'activo',
      fechaRegistro: json['fecha_registro']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'identificador': identificador,
    'codigo_accesion': codigoAccesion,
    'nombre_local': nombreLocal,
    'nombre_asignado_productor': nombreAsignadoProductor,
    'nombre_lengua_orig': nombreLenguaOrig,
    'raza_id': razaId,
    'color_grano_id': colorGranoId,
    'ciclo_vegetativo': cicloVegetativo,
    'duracion_dias': duracionDias,
    'estado_conservacion_id': estadoConservacionId,
    'origen_muestra_id': origenMuestraId,
    'comunidad_id': comunidadId,
    'ubicacion_id': ubicacionId,
    'tecnico_id': tecnicoId,
    'productor_id': productorId,
    'fuente_id': fuenteId,
    'notas': notas,
    'estado': estado,
    'fecha_registro': fechaRegistro,
  };

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }
}
