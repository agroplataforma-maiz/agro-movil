class Usuario {
  final int? id;
  final String syncId;
  final String username;
  final String email;
  final String password;
  final String nombreCompleto;
  final String rol;
  final String updatedAt;
  final bool sincronizado;

  Usuario({
    this.id,
    required this.syncId,
    required this.username,
    required this.email,
    required this.password,
    required this.nombreCompleto,
    required this.rol,
    required this.updatedAt,
    this.sincronizado = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sync_id': syncId,
      'username': username,
      'email': email,
      'password': password,
      'nombre_completo': nombreCompleto,
      'rol': rol,
      'updated_at': updatedAt,
      'sincronizado': sincronizado ? 1 : 0,
    };
  }

  factory Usuario.fromMap(
    Map<String, dynamic> map,
  ) {
    return Usuario(
      id: map['id'],
      syncId: map['sync_id'],
      username: map['username'],
      email: map['email'],
      password: map['password'],
      nombreCompleto: map['nombre_completo'],
      rol: map['rol'],
      updatedAt: map['updated_at'],
      sincronizado: map['sincronizado'] == 1,
    );
  }
}