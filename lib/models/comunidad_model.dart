class ComunidadModel {
  final String nombre;
  final String nombreLenguaOrig;
  final String tipo;
  final int municipioId;
  final String ubicacionId;
  final bool presenciaMaizNativo;
  final bool presenciaHistoricaMaiz;
  final int diversidadEcologicaScore;
  final int riquezaCulturalScore;
  final String prioridadMuestreo;
  final int poblacionTotal;
  final int numLocalidades;
  final String fuente;
  final String? id;
  final bool activo;

  ComunidadModel({
    required this.nombre,
    required this.nombreLenguaOrig,
    required this.tipo,
    required this.municipioId,
    required this.ubicacionId,
    required this.presenciaMaizNativo,
    required this.presenciaHistoricaMaiz,
    required this.diversidadEcologicaScore,
    required this.riquezaCulturalScore,
    required this.prioridadMuestreo,
    required this.poblacionTotal,
    required this.numLocalidades,
    required this.fuente,
    this.id,
    this.activo = true,
  });

  factory ComunidadModel.fromJson(Map<String, dynamic> json) {
    return ComunidadModel(
      nombre: json['nombre']?.toString() ?? '',
      nombreLenguaOrig: json['nombre_lengua_orig']?.toString() ?? '',
      tipo: json['tipo']?.toString() ?? '',
      municipioId: (json['municipio_id'] as num?)?.toInt() ?? 0,
      ubicacionId: json['ubicacion_id']?.toString() ?? '',
      presenciaMaizNativo: json['presencia_maiz_nativo'] == true,
      presenciaHistoricaMaiz: json['presencia_historica_maiz'] == true,
      diversidadEcologicaScore:
          (json['diversidad_ecologica_score'] as num?)?.toInt() ?? 1,
      riquezaCulturalScore:
          (json['riqueza_cultural_score'] as num?)?.toInt() ?? 1,
      prioridadMuestreo: json['prioridad_muestreo']?.toString() ?? 'media',
      poblacionTotal: (json['poblacion_total'] as num?)?.toInt() ?? 0,
      numLocalidades: (json['num_localidades'] as num?)?.toInt() ?? 0,
      fuente: json['fuente']?.toString() ?? '',
      id: json['id']?.toString(),
      activo: json['activo'] != false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'nombre_lengua_orig': nombreLenguaOrig,
      'tipo': tipo,
      'municipio_id': municipioId,
      'ubicacion_id': ubicacionId,
      'presencia_maiz_nativo': presenciaMaizNativo,
      'presencia_historica_maiz': presenciaHistoricaMaiz,
      'diversidad_ecologica_score': diversidadEcologicaScore,
      'riqueza_cultural_score': riquezaCulturalScore,
      'prioridad_muestreo': prioridadMuestreo,
      'poblacion_total': poblacionTotal,
      'num_localidades': numLocalidades,
      'fuente': fuente,
    };
  }
}

class MunicipioModel {
  final int id;
  final String nombre;

  MunicipioModel({required this.id, required this.nombre});

  factory MunicipioModel.fromJson(Map<String, dynamic> json) {
    return MunicipioModel(
      id: (json['id'] as num).toInt(),
      nombre: json['nombre']?.toString() ?? '',
    );
  }
}
