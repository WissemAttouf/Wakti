import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/prayer.dart';
import 'schedule_planner.dart';

/// Alertes locales : rappel N minutes avant + adhan à l'heure exacte.
/// Les alarmes sont posées sur l'appareil (fiable, même hors ligne) ; FCM
/// vient en complément pour les messages envoyés depuis le serveur.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// Appelé quand l'utilisateur touche une notification d'adhan.
  void Function(String payload)? onTap;

  static const _chReminder = 'wakti_reminder_v1';
  static const _chStd = 'wakti_adhan_std_v1';
  static const _chFajr = 'wakti_adhan_fajr_v1';
  static const _chMaghrib = 'wakti_adhan_maghrib_v1';

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {/* garde UTC */}

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (r) {
        final p = r.payload;
        if (p != null) onTap?.call(p);
      },
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    for (final c in [
      const AndroidNotificationChannel(_chReminder, 'Rappel avant la prière',
          description: 'Alerte quelques minutes avant chaque prière',
          importance: Importance.high),
      const AndroidNotificationChannel(_chStd, 'Adhan',
          description: 'Appel à la prière',
          importance: Importance.max,
          sound: RawResourceAndroidNotificationSound('adhan_standard')),
      const AndroidNotificationChannel(_chFajr, 'Adhan du Fajr',
          description: 'Appel à la prière du Fajr',
          importance: Importance.max,
          sound: RawResourceAndroidNotificationSound('adhan_fajr')),
      const AndroidNotificationChannel(_chMaghrib, 'Adhan du Maghrib',
          description: 'Appel à la prière du Maghrib',
          importance: Importance.max,
          sound: RawResourceAndroidNotificationSound('adhan_maghrib')),
    ]) {
      await android?.createNotificationChannel(c);
    }
    _ready = true;
  }

  Future<bool> requestPermissions() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final ok = await android?.requestNotificationsPermission() ?? true;
    if (await android?.canScheduleExactNotifications() == false) {
      await android?.requestExactAlarmsPermission();
    }
    return ok;
  }

  NotificationDetails _details(Prayer p, AlertKind k) {
    if (k == AlertKind.reminder) {
      return const NotificationDetails(
          android: AndroidNotificationDetails(_chReminder, 'Rappel avant la prière',
              importance: Importance.high,
              priority: Priority.high,
              category: AndroidNotificationCategory.reminder));
    }
    final (id, name) = switch (p) {
      Prayer.fajr => (_chFajr, 'Adhan du Fajr'),
      Prayer.maghrib => (_chMaghrib, 'Adhan du Maghrib'),
      _ => (_chStd, 'Adhan'),
    };
    return NotificationDetails(
        android: AndroidNotificationDetails(id, name,
            importance: Importance.max,
            priority: Priority.max,
            category: AndroidNotificationCategory.alarm,
            fullScreenIntent: false,
            audioAttributesUsage: AudioAttributesUsage.alarm));
  }

  String _title(PlannedAlert a, int reminderMinutes) => a.kind == AlertKind.reminder
      ? '${a.prayer.labelFr} dans $reminderMinutes min'
      : "C'est l'heure de ${a.prayer.labelFr}";

  String _body(PlannedAlert a) => a.kind == AlertKind.reminder
      ? 'Préparez-vous pour la prière · ${a.prayer.labelAr}'
      : 'حان الآن موعد أذان ${a.prayer.labelAr}';

  /// Remplace toutes les alertes programmées par le plan fourni.
  Future<int> schedule(List<PlannedAlert> plan, {required int reminderMinutes}) async {
    await init();
    await _plugin.cancelAll();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final exact = await android?.canScheduleExactNotifications() ?? false;
    var n = 0;
    for (final a in plan) {
      try {
        await _plugin.zonedSchedule(
          id: a.id,
          scheduledDate: tz.TZDateTime.from(a.when, tz.local),
          notificationDetails: _details(a.prayer, a.kind),
          androidScheduleMode: exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          title: _title(a, reminderMinutes),
          body: _body(a),
          payload: '${a.kind.name}:${a.prayer.name}',
        );
        n++;
      } catch (e) {
        debugPrint('schedule ${a.id} failed: $e');
      }
    }
    return n;
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  /// Affiche immédiatement une notification (messages FCM, bouton « tester »).
  Future<void> showNow(
      {required int id,
      required String title,
      required String body,
      Prayer prayer = Prayer.dhuhr,
      AlertKind kind = AlertKind.adhan,
      String? payload}) async {
    await init();
    await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details(prayer, kind),
        payload: payload);
  }

  Future<int> pendingCount() async => (await _plugin.pendingNotificationRequests()).length;
}
