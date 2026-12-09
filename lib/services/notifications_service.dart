import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificacionesService {
  NotificacionesService._();

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _canal = AndroidNotificationChannel(
    'agromaiz_notificaciones',
    'Notificaciones Agromaiz',
    description: 'Notificaciones de la aplicación Agromaiz',
    importance: Importance.high,
  );

  static StreamSubscription<RemoteMessage>? _suscripcion;

  static Future<void> inicializar() async {
    const androidSettings = AndroidInitializationSettings('ic_notificacion');

    const settings = InitializationSettings(android: androidSettings);

    await _local.initialize(settings: settings);

    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_canal);

    final messaging = FirebaseMessaging.instance;

    final permiso = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint('Permiso de notificaciones: ${permiso.authorizationStatus}');

    final token = await messaging.getToken();
    debugPrint('TOKEN FCM: $token');

    await _suscripcion?.cancel();

    _suscripcion = FirebaseMessaging.onMessage.listen((
      RemoteMessage mensaje,
    ) async {
      debugPrint('Notificación recibida: ${mensaje.messageId}');
      await mostrarNotificacion(mensaje);
    });
  }

  static Future<void> mostrarNotificacion(RemoteMessage mensaje) async {
    final titulo =
        mensaje.notification?.title ??
        mensaje.data['title']?.toString() ??
        'Agromaiz';

    final cuerpo =
        mensaje.notification?.body ?? mensaje.data['body']?.toString() ?? '';

    final androidDetails = AndroidNotificationDetails(
      _canal.id,
      _canal.name,
      channelDescription: _canal.description,
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notificacion',
      largeIcon: const DrawableResourceAndroidBitmap(
        'ic_notificacion_agromaiz',
      ),
    );

    await _local.show(
      id:
          mensaje.messageId?.hashCode ??
          DateTime.now().millisecondsSinceEpoch.remainder(2147483647),
      title: titulo,
      body: cuerpo,
      notificationDetails: NotificationDetails(android: androidDetails),
    );
  }
}