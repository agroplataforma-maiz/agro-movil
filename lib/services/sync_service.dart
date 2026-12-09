import 'dart:io';
import 'package:Agromaiz/repo/infromacion_agronomica_offline_repo.dart';
import 'dart:convert';
import 'package:Agromaiz/repo/comunidad_pendiente_repo.dart';
import 'package:Agromaiz/models/comunidad_model.dart';
import 'package:Agromaiz/repo/infromacion_agronomica_offline_repo.dart';
import '../database/agro_database.dart';
import '../models/contenedor_model.dart';
import '../models/parcela_seleccionable_model.dart';
import '../repo/contenedor_repo.dart';
import '../repo/imagen_repo.dart';
import '../repo/imagen_germoplasma_repo.dart';
import '../repo/parcela_local_repo.dart';
import '../repo/parcela_pendiente_local_repo.dart';
import '../repo/usuario_repo.dart';
import 'almacenamiento_imagen_service.dart';
import 'api_service.dart';

class SyncService {
  SyncService._();

  static final SyncService instance = SyncService._();

  final ApiService _apiService = ApiService();
  final ComunidadPendienteRepo _comunidadPendienteRepo =
      ComunidadPendienteRepo();
  final ContenedorRepository _contenedorRepository = ContenedorRepository();
  final ImagenRepository _imagenRepository = ImagenRepository();
  final ImagenGermoplasmaRepository _imagenGermoplasmaRepository =
      ImagenGermoplasmaRepository();
  final UsuarioRepo _usuarioRepo = UsuarioRepo();
  final AlmacenamientoImagenService _almacenamiento =
      AlmacenamientoImagenService();
  final ParcelaLocalRepository _parcelaLocalRepository =
      ParcelaLocalRepository();
  final ParcelaPendienteLocalRepository _parcelaPendienteRepository =
      ParcelaPendienteLocalRepository();

  bool _sincronizando = false;

  Future<void> _actualizarParcelasLocales(String usuarioId) async {
    try {
      final usuario = await _usuarioRepo.obtenerPorSyncId(usuarioId);

      if (usuario == null) {
        return;
      }

      List<ParcelaSeleccionableModel> parcelas;

      if (usuario.rol == 'tecnico_campo') {
        parcelas = await _apiService.obtenerParcelasTecnico();
      } else {
        parcelas = await _apiService.obtenerParcelasUsuario();
      }

      final locales = parcelas
          .map((parcela) => parcela.toLocal(usuarioId))
          .toList();

      await _parcelaLocalRepository.reemplazarParcelasUsuario(
        usuarioId,
        locales,
      );
    } catch (e) {
      print('No se pudieron actualizar las parcelas locales: $e');
    }
  }

  Future<void> _actualizarReferenciasParcelaLocal({
    required String usuarioId,
    required String idLocal,
    required String idServidor,
  }) async {
    final db = await AgroDatabase.instance.database;

    await db.transaction((txn) async {
      await txn.update(
        'contenedores',
        {'parcela_id': idServidor},
        where: 'usuario_id = ? AND parcela_id = ?',
        whereArgs: [usuarioId, idLocal],
      );

      await txn.update(
        'imagenes',
        {'parcela_id': idServidor},
        where: 'usuario_id = ? AND parcela_id = ?',
        whereArgs: [usuarioId, idLocal],
      );
    });

    print('Referencias locales actualizadas: $idLocal -> $idServidor');
  }

  Future<bool> _parcelaDisponibleLocalmenteEnServidor(String parcelaId) async {
    final db = await AgroDatabase.instance.database;

    final rows = await db.query(
      'parcelas_disponibles',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [parcelaId],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  Future<void> _sincronizarParcelasPendientes(String usuarioId) async {
    print('========== BUSCANDO PARCELAS PENDIENTES ==========');
    print('Usuario: $usuarioId');

    try {
      final pendientes = await _parcelaPendienteRepository.obtenerPendientes(
        usuarioId,
      );

      print('Parcelas pendientes encontradas: ${pendientes.length}');

      for (final parcela in pendientes) {
        print('------------------------------------------');
        print('INICIANDO SINCRONIZACION DE PARCELA');
        print('ID LOCAL: ${parcela.id}');
        print('Nombre: ${parcela.nombre}');
        print('Rol: ${parcela.rol}');
        print('Productor ID: ${parcela.productorId}');

        await _sincronizarParcelaPendiente(parcela, usuarioId);
      }
    } catch (e) {
      print('Error obteniendo parcelas pendientes: $e');
    }

    print('========== FIN PARCELAS PENDIENTES ==========');
  }

  Future<bool> _sincronizarParcelaPendiente(
    dynamic parcela,
    String usuarioId,
  ) async {
    try {
      print('Creando ubicacion para parcela local ${parcela.id}...');

      final ubicacion = await _apiService.crearUbicacion(
        nombre: parcela.nombre,
        descripcion: parcela.descripcionUbicacion ?? '',
        latitud: parcela.latitudCentro,
        longitud: parcela.longitudCentro,
        municipioId: parcela.municipioId!,
      );

      print('Ubicacion creada correctamente: ${ubicacion.id}');

      print('Creando parcela en servidor...');

      final respuestaParcela = await _apiService.crearParcela(
        nombre: parcela.nombre,
        superficieHa: parcela.superficieHa ?? 0,
        sistemaManejoId: parcela.sistemaManejoId ?? 0,
        tenencia: parcela.tenencia ?? 'desconocida',
        topografia: parcela.topografia ?? 'plana',
        productorId: parcela.productorId,
        ubicacionId: null,
        poligono: parcela.poligono,
        densidadPlantasHa: parcela.densidadPlantasHa ?? 0,
        observacionesSitio: parcela.observacionesSitio,
      );

      final parcelaIdServidor = respuestaParcela['id']?.toString();

      if (parcelaIdServidor == null || parcelaIdServidor.isEmpty) {
        throw ErrorServidorException(
          'El servidor creo la parcela pero no devolvio su ID.',
        );
      }

      print('Parcela creada correctamente: $parcelaIdServidor');

      print('Asignando ubicacion a parcela...');

      await _apiService.asignarUbicacionParcela(
        parcelaId: parcelaIdServidor,
        ubicacionId: ubicacion.id,
      );

      print('Ubicacion asignada correctamente.');

      await _actualizarReferenciasParcelaLocal(
        usuarioId: usuarioId,
        idLocal: parcela.id,
        idServidor: parcelaIdServidor,
      );

      await _parcelaPendienteRepository.eliminar(parcela.id, usuarioId);

      print('PARCELA LOCAL SINCRONIZADA Y ELIMINADA: ${parcela.id}');
      print('==========================================');

      return true;
    } catch (e) {
      print('==========================================');
      print('ERROR SINCRONIZANDO PARCELA');
      print('ID local: ${parcela.id}');
      print('Nombre: ${parcela.nombre}');
      print('Error: $e');
      print('La parcela permanecera pendiente para el siguiente intento.');
      print('==========================================');

      return false;
    }
  }

  Future<void> _sincronizarContenedoresPendientes(String usuarioId) async {
    print('========== BUSCANDO CONTENEDORES PENDIENTES ==========');
    print('Usuario: $usuarioId');

    final contenedores = await _contenedorRepository.obtenerTodos(usuarioId);

    print('Contenedores encontrados: ${contenedores.length}');

    for (final contenedor in contenedores) {
      print(
        'Contenedor: ${contenedor.id} | '
        'nombre: ${contenedor.nombre} | '
        'estado: ${contenedor.estado} | '
        'parcela: ${contenedor.parcelaId}',
      );
    }

    final pendientes = contenedores
        .where((contenedor) => contenedor.estado == 'pendiente')
        .toList();

    print('Contenedores pendientes: ${pendientes.length}');

    for (final contenedor in pendientes) {
      print(
        'INICIANDO SINCRONIZACION DEL CONTENEDOR: '
        '${contenedor.id}',
      );

      await _sincronizarContenedorInterno(contenedor, usuarioId);
    }

    print('========== FIN BUSQUEDA CONTENEDORES ==========');
  }

  Future<bool> _sincronizarContenedorInterno(
    ContenedorModel contenedor,
    String usuarioId,
  ) async {
    print('==========================================');
    print('SINCRONIZANDO CONTENEDOR');
    print('ID: ${contenedor.id}');
    print('Nombre: ${contenedor.nombre}');
    print('Parcela ID: ${contenedor.parcelaId}');
    print('Usuario ID: $usuarioId');

    try {
      final parcelaDisponible = await _parcelaDisponibleLocalmenteEnServidor(
        contenedor.parcelaId,
      );

      if (!parcelaDisponible) {
        print(
          'CONTENEDOR OMITIDO: la parcela ${contenedor.parcelaId} todavía no está sincronizada.',
        );
        return false;
      }

      final imagenes = await _imagenRepository.obtenerPendientesPorContenedor(
        contenedor.id,
        usuarioId,
      );

      print('Imagenes pendientes encontradas: ${imagenes.length}');

      if (imagenes.isEmpty) {
        print('No hay imagenes pendientes para este contenedor.');

        await _contenedorRepository.actualizarEstado(
          contenedor.id,
          'sincronizado',
          usuarioId,
        );

        return true;
      }

      for (final imagen in imagenes) {
        print('------------------------------------------');
        print('ENVIANDO IMAGEN');
        print('ID local: ${imagen.id}');
        print('Archivo: ${imagen.rutaArchivo}');
        print('Nombre: ${imagen.nombreArchivo}');
        print('Parcela ID: ${contenedor.parcelaId}');

        final archivo = File(imagen.rutaArchivo);
        final existe = await archivo.exists();

        print('Archivo existe: $existe');

        if (!existe) {
          print('ERROR: EL ARCHIVO NO EXISTE EN EL DISPOSITIVO');
          continue;
        }

        print('Enviando al servidor...');

        await _apiService.enviarFotoParcela(
          parcelaId: contenedor.parcelaId,
          archivo: archivo,
          nombreArchivo: imagen.nombreArchivo,
          subtipo: imagen.subtipo,
          descripcion: imagen.descripcion,
          uuidEnvio: imagen.uuidEnvio,
          latitud: imagen.latitud,
          longitud: imagen.longitud,
          altitudM: imagen.altitudM,
          precisionGps: imagen.precisionGps,
        );

        print('IMAGEN ENVIADA CORRECTAMENTE');

        await _almacenamiento.eliminarImagen(imagen.rutaArchivo);

        print('Archivo local eliminado');

        if (imagen.id != null) {
          await _imagenRepository.eliminarImagen(imagen.id!, usuarioId);

          print('Registro local de imagen eliminado: ${imagen.id}');
        }
      }

      final pendientes = await _imagenRepository.obtenerPendientesPorContenedor(
        contenedor.id,
        usuarioId,
      );

      print('Imagenes pendientes restantes: ${pendientes.length}');

      if (pendientes.isEmpty) {
        await _contenedorRepository.actualizarEstado(
          contenedor.id,
          'sincronizado',
          usuarioId,
        );

        print('CONTENEDOR SINCRONIZADO CORRECTAMENTE');
      } else {
        print('EL CONTENEDOR TODAVIA TIENE IMAGENES PENDIENTES');
      }

      print('==========================================');

      return true;
    } catch (e) {
      print('==========================================');
      print('ERROR SINCRONIZANDO CONTENEDOR');
      print('Contenedor: ${contenedor.id}');
      print('Error: $e');
      print('==========================================');

      return false;
    }
  }

  Future<void> sincronizarImagenesGermoplasma(String usuarioId) async {
    final pendientes = await _imagenGermoplasmaRepository.obtenerPendientes(
      usuarioId,
    );
    for (final imagen in pendientes) {
      try {
        final archivo = File(imagen.rutaArchivo);
        if (!await archivo.exists()) {
          print('Imagen de germoplasma no encontrada: ${imagen.rutaArchivo}');
          continue;
        }
        await _apiService.enviarFotoGermoplasma(
          germoplasmaId: imagen.germoplasmaId,
          archivo: archivo,
          nombreArchivo: imagen.nombreArchivo,
          subtipo: imagen.subtipo,
          descripcion: imagen.descripcion,
        );
        await _almacenamiento.eliminarImagen(imagen.rutaArchivo);
        if (imagen.id != null)
          await _imagenGermoplasmaRepository.eliminar(imagen.id!);
      } catch (e) {
        print('Imagen de germoplasma ${imagen.id} queda pendiente: $e');
      }
    }
  }

  Future<void> sincronizarUsuarios() async {
    try {
      final usuariosPendientes = await _usuarioRepo.obtenerPendientes();

      for (final usuario in usuariosPendientes) {
        try {
          await _apiService.enviarUsuario(usuario);

          await _usuarioRepo.marcarComoSincronizado(usuario.syncId);
        } catch (e) {
          print(
            'Error sincronizando usuario '
            '${usuario.username}: $e',
          );
        }
      }
    } catch (e) {
      print('Error obteniendo usuarios pendientes: $e');
    }
  }

  Future<void> _sincronizarComunidadesPendientes(String usuarioId) async {
    final pendientes = await _comunidadPendienteRepo.obtener(usuarioId);
    for (final fila in pendientes.reversed) {
      final idLocal = fila['id_local'].toString();
      try {
        final datos = Map<String, dynamic>.from(
          jsonDecode(fila['comunidad_json'] as String) as Map,
        );
        final ubicacion = Map<String, dynamic>.from(
          jsonDecode(fila['ubicacion_json'] as String) as Map,
        );
        String? ubicacionId = fila['ubicacion_servidor_id']?.toString();
        if (ubicacionId == null || ubicacionId.isEmpty) {
          final creada = await _apiService.crearUbicacion(
            nombre: ubicacion['nombre'] as String,
            descripcion: ubicacion['descripcion'] as String,
            latitud: (ubicacion['latitud'] as num).toDouble(),
            longitud: (ubicacion['longitud'] as num).toDouble(),
            municipioId: ubicacion['municipio_id'] as int,
            tipoUbicacion: 'comunidad',
          );
          ubicacionId = creada.id;
          await _comunidadPendienteRepo.marcarUbicacion(idLocal, ubicacionId);
        }
        // No enviar ID temporal al backend.
        datos.remove('id');
        datos['ubicacion_id'] = ubicacionId;
        final comunidad = ComunidadModel.fromJson(datos);
        final creada = await _apiService.crearComunidad(comunidad);
        if (creada.id == null || creada.id!.isEmpty) {
          throw StateError('El servidor no devolvió ID de comunidad');
        }
        await _comunidadPendienteRepo.marcarComunidad(idLocal, creada.id!);
        print('Comunidad sincronizada: $idLocal -> ${creada.id}');
      } catch (e) {
        await _comunidadPendienteRepo.marcarError(idLocal, e.toString());
        print('Comunidad pendiente $idLocal: $e');
      }
    }
  }

  Future<void> sincronizarTodo(String usuarioId) async {
    if (_sincronizando) {
      print('YA HAY UNA SINCRONIZACION EN CURSO');
      return;
    }

    _sincronizando = true;

    try {
      print('==========================================');
      print('INICIANDO SINCRONIZACION GLOBAL');
      print('Usuario: $usuarioId');

      print('Sincronizando usuarios...');
      await sincronizarUsuarios();

      print('Sincronizando comunidades pendientes...');
      await _sincronizarComunidadesPendientes(usuarioId);

      print('Sincronizando parcelas pendientes...');
      await _sincronizarParcelasPendientes(usuarioId);

      print('Actualizando parcelas locales...');
      await _actualizarParcelasLocales(usuarioId);

      print('Sincronizando información agronómica pendiente...');
      await InformacionAgronomicaOfflineRepo().sincronizar(
        usuarioId,
        _apiService,
      );

      print('Sincronizando contenedores...');
      await _sincronizarContenedoresPendientes(usuarioId);

      print('Sincronizando imagenes de germoplasma...');
      await sincronizarImagenesGermoplasma(usuarioId);

      print('SINCRONIZACION GLOBAL TERMINADA');
      print('==========================================');
    } catch (e) {
      print('ERROR EN SINCRONIZACION GLOBAL: $e');
    } finally {
      _sincronizando = false;
    }
  }
}