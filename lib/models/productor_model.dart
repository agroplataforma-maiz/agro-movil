class Productor {
  final String nombres;
  final String apellidoPaterno;
  final String apellidoMaterno;
  final String? fechaNacimiento;
  final String? genero;
  final String? estadoCivil;
  final int? aniosExperiencia;
  final String telefono;
  final String correoElectronico;
  final int? tipoProductorId;
  final String? comunidadId;
  final int? municipioId;
  final int? localidadId;
  final String? ubicacionId;
  final String? userId;
  final String? username;
  final String? password;

  Productor({
    required this.nombres,
    required this.apellidoPaterno,
    required this.apellidoMaterno,
    this.fechaNacimiento,
    this.genero,
    this.estadoCivil,
    this.aniosExperiencia,
    required this.telefono,
    required this.correoElectronico,
    this.tipoProductorId,
    this.comunidadId,
    this.municipioId,
    this.localidadId,
    this.ubicacionId,
    this.userId,
    this.username,
    this.password,
  });

  Map<String, dynamic> toJson() {
    return {
      'nombres': nombres,
      'apellido_paterno': apellidoPaterno,
      'apellido_materno': apellidoMaterno,
      'fecha_nacimiento': fechaNacimiento,
      'genero': genero,
      'estado_civil': estadoCivil,
      'anios_experiencia': aniosExperiencia,
      'telefono': telefono,
      'correo_electronico': correoElectronico,
      'tipo_productor_id': tipoProductorId,
      'comunidad_id': comunidadId,
      'municipio_id': municipioId,
      'localidad_id': localidadId,
      'ubicacion_id': ubicacionId,
      'user_id': userId,
      'username': username,
      'password': password,
    };
  }

  factory Productor.fromJson(Map<String, dynamic> json) {
    return Productor(
      nombres: json['nombres'] ?? '',
      apellidoPaterno: json['apellido_paterno'] ?? '',
      apellidoMaterno: json['apellido_materno'] ?? '',
      fechaNacimiento: json['fecha_nacimiento']?.toString(),
      genero: json['genero']?.toString(),
      estadoCivil: json['estado_civil']?.toString(),
      aniosExperiencia: json['anios_experiencia'] != null
          ? int.tryParse(json['anios_experiencia'].toString())
          : null,
      telefono: json['telefono'] ?? '',
      correoElectronico: json['correo_electronico'] ?? '',
      tipoProductorId: json['tipo_productor_id'] != null
          ? int.tryParse(json['tipo_productor_id'].toString())
          : null,
      comunidadId: json['comunidad_id']?.toString(),
      municipioId: json['municipio_id'] != null
          ? int.tryParse(json['municipio_id'].toString())
          : null,
      localidadId: json['localidad_id'] != null
          ? int.tryParse(json['localidad_id'].toString())
          : null,
      ubicacionId: json['ubicacion_id']?.toString(),
      userId: json['user_id']?.toString(),
      username: json['username']?.toString(),
      password: json['password']?.toString(),
    );
  }
}