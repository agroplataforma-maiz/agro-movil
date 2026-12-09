import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:Agromaiz/models/muestra_nutrimental_model.dart';
import 'package:Agromaiz/services/api_service.dart';
import 'package:Agromaiz/services/consulta_offline_service.dart';

class ResultadoSyncMuestras {
  const ResultadoSyncMuestras({
    required this.sincronizadas,
    required this.pendientes,
    required this.porVerificar,
    required this.conError,
    this.mensaje,
  });

  final int sincronizadas;
  final int pendientes;
  final int porVerificar;
  final int conError;
  final String? mensaje;
}

class MuestraNutrimentalOfflineRepo {
  static const String _tabla = 'muestras_nutrimentales_envios_locales';

  Future<void> _crearTabla(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $_tabla (
        clave TEXT PRIMARY KEY,
        usuario TEXT NOT NULL,
        codigo_muestra TEXT NOT NULL,
        contenido TEXT NOT NULL,
        fecha TEXT NOT NULL,
        estado TEXT NOT NULL DEFAULT 'pendiente',
        servidor_id TEXT,
        ultimo_error TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_muestras_envios_usuario '
      'ON $_tabla (usuario, estado)',
    );
  }

  Future<List<Map<String, dynamic>>> registros(String usuario) async {
    return ConsultaOffline.conBase<List<Map<String, dynamic>>>((db) async {
      await _crearTabla(db);
      final filas = await db.query(
        _tabla,
        where: 'usuario = ?',
        whereArgs: [usuario],
        orderBy: 'fecha DESC',
      );
      return filas.map((fila) => Map<String, dynamic>.from(fila)).toList();
    }, <Map<String, dynamic>>[]);
  }

  Future<String> guardar({
    required String usuario,
    required MuestraNutrimentalModel muestra,
  }) async {
    final codigo = muestra.codigoMuestra.trim();
    if (usuario.trim().isEmpty || codigo.isEmpty) {
      throw StateError('Falta el usuario o el codigo de muestra.');
    }
    final fecha = DateTime.now();
    final clave =
        '${fecha.microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';
    final resultado = await ConsultaOffline.conBase<String>((db) async {
      await _crearTabla(db);
      final existente = await db.query(
        _tabla,
        columns: ['clave'],
        where: 'usuario = ? AND codigo_muestra = ?',
        whereArgs: [usuario, codigo],
        limit: 1,
      );
      if (existente.isNotEmpty) {
        throw StateError('Ya existe una muestra local con el codigo $codigo.');
      }
      await db.insert(_tabla, {
        'clave': clave,
        'usuario': usuario,
        'codigo_muestra': codigo,
        'contenido': jsonEncode(muestra.toJson()),
        'fecha': fecha.toIso8601String(),
        'estado': 'pendiente',
        'servidor_id': null,
        'ultimo_error': null,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
      return clave;
    }, '');
    if (resultado.isEmpty) {
      throw StateError('No se pudo almacenar la muestra en SQLite.');
    }
    return resultado;
  }

  Future<void> _actualizar(
    String clave,
    String estado, {
    String? servidorId,
    String? error,
  }) async {
    final filas = await ConsultaOffline.conBase<int>((db) async {
      await _crearTabla(db);
      return db.update(
        _tabla,
        {'estado': estado, 'servidor_id': servidorId, 'ultimo_error': error},
        where: 'clave = ?',
        whereArgs: [clave],
      );
    }, 0);
    if (filas != 1) {
      throw StateError('No se pudo actualizar la muestra local $clave.');
    }
  }

  Future<bool> eliminarPendiente(String usuario, String clave) async {
    final filas = await ConsultaOffline.conBase<int>((db) async {
      await _crearTabla(db);
      return db.delete(
        _tabla,
        where: "usuario = ? AND clave = ? AND estado IN ('pendiente', 'error')",
        whereArgs: [usuario, clave],
      );
    }, 0);
    return filas == 1;
  }

  bool _coincide(
    MuestraNutrimentalModel local,
    MuestraNutrimentalModel remota,
  ) {
    final mismaCabecera =
        local.codigoMuestra.trim() == remota.codigoMuestra.trim() &&
        local.parcelaId.toString() == remota.parcelaId.toString() &&
        local.germoplasmaId.toString() == remota.germoplasmaId.toString() &&
        local.comunidadId.toString() == remota.comunidadId.toString() &&
        local.fechaColecta.toString().split('T').first ==
            remota.fechaColecta.toString().split('T').first &&
        local.pesoMuestraG == remota.pesoMuestraG &&
        local.condicionMuestra == remota.condicionMuestra;
    if (!mismaCabecera) return false;

    if (remota.submuestras.isNotEmpty) {
      if (local.submuestras.length != remota.submuestras.length) return false;
      for (var i = 0; i < local.submuestras.length; i++) {
        final a = local.submuestras[i];
        final b = remota.submuestras[i];
        if (a.numeroSubmuestra != b.numeroSubmuestra ||
            a.colorMazorca != b.colorMazorca ||
            a.colorOlote != b.colorOlote ||
            a.largoCm != b.largoCm ||
            a.diametroCm != b.diametroCm ||
            a.pesoMazorcaG != b.pesoMazorcaG ||
            a.numeroHileras != b.numeroHileras) {
          return false;
        }
      }
    }
    return true;
  }

  Future<ResultadoSyncMuestras> sincronizar(
    ApiService api, {
    required String usuario,
    bool permitirReintentoIncierto = false,
  }) async {
    final filas = (await registros(
      usuario,
    )).where((fila) => fila['estado'] != 'sincronizado').toList();
    if (filas.isEmpty) {
      return const ResultadoSyncMuestras(
        sincronizadas: 0,
        pendientes: 0,
        porVerificar: 0,
        conError: 0,
      );
    }

    late final List<MuestraNutrimentalModel> remotas;
    try {
      remotas = List<MuestraNutrimentalModel>.from(
        await api.obtenerMuestrasNutrimentales(),
      );
    } catch (e) {
      debugPrint('Muestras offline: servidor no disponible: $e');
      return ResultadoSyncMuestras(
        sincronizadas: 0,
        pendientes: filas.where((e) => e['estado'] == 'pendiente').length,
        porVerificar: filas.where((e) => e['estado'] == 'verificar').length,
        conError: filas.where((e) => e['estado'] == 'error').length,
        mensaje:
            'No se pudo consultar el servidor. Las muestras siguen en SQLite.',
      );
    }

    var sincronizadas = 0;
    for (final fila in filas) {
      final clave = fila['clave'].toString();
      final estado = fila['estado'].toString();
      if (estado == 'error') continue;
      try {
        final contenido = Map<String, dynamic>.from(
          jsonDecode(fila['contenido'].toString()) as Map,
        );
        final muestra = MuestraNutrimentalModel.fromJson(contenido);
        MuestraNutrimentalModel? existente;
        for (final remota in remotas) {
          if (remota.codigoMuestra.trim() == muestra.codigoMuestra.trim()) {
            existente = remota;
            break;
          }
        }

        if (existente != null) {
          if (!_coincide(muestra, existente)) {
            await _actualizar(
              clave,
              'error',
              error:
                  'Ya existe ese codigo en el servidor, pero con otros datos. '
                  'Revisa el registro antes de reenviar.',
            );
            continue;
          }
          await _actualizar(
            clave,
            'sincronizado',
            servidorId: existente.id?.toString(),
          );
          sincronizadas++;
          continue;
        }

        if (estado == 'verificar' && !permitirReintentoIncierto) continue;

        await _actualizar(
          clave,
          'verificar',
          error: 'Envio iniciado; falta confirmar la respuesta del servidor.',
        );
        final creada = await api.crearMuestraNutrimental(muestra);
        final id = creada.id?.toString().trim() ?? '';
        if (id.isEmpty) {
          await _actualizar(
            clave,
            'verificar',
            error:
                'El servidor respondio, pero no devolvio el ID. '
                'Verifica el registro antes de reenviar.',
          );
          continue;
        }
        await _actualizar(clave, 'sincronizado', servidorId: id);
        remotas.add(creada);
        sincronizadas++;
      } catch (e) {
        debugPrint('Muestra pendiente $clave: $e');
        final detalle = e.toString();
        final errorDefinitivo = RegExp(
          r'\b(400|401|403|404|409|422)\b',
        ).hasMatch(detalle);
        await _actualizar(
          clave,
          errorDefinitivo ? 'error' : 'verificar',
          error: detalle,
        );
      }
    }

    final actuales = (await registros(
      usuario,
    )).where((fila) => fila['estado'] != 'sincronizado').toList();
    return ResultadoSyncMuestras(
      sincronizadas: sincronizadas,
      pendientes: actuales.where((e) => e['estado'] == 'pendiente').length,
      porVerificar: actuales.where((e) => e['estado'] == 'verificar').length,
      conError: actuales.where((e) => e['estado'] == 'error').length,
    );
  }
}