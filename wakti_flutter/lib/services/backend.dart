import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/prayer.dart';
import 'notification_service.dart';
import 'schedule_planner.dart';

/// Handler FCM en arrière-plan (isolat séparé, doit être top-level).
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage m) async {
  await NotificationService.instance.init();
  await _showFromMessage(m);
}

Future<void> _showFromMessage(RemoteMessage m) async {
  // Les messages « notification » sont affichés par le système en arrière-plan ;
  // seuls les messages « data » (type=adhan|reminder) passent ici.
  final d = m.data;
  if (d['type'] == null) return;
  final prayer = Prayer.values.firstWhere(
      (p) => p.apiKey.toLowerCase() == (d['prayer'] ?? '').toString().toLowerCase(),
      orElse: () => Prayer.dhuhr);
  final kind = d['type'] == 'reminder' ? AlertKind.reminder : AlertKind.adhan;
  await NotificationService.instance.showNow(
    id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    title: d['title'] ?? (kind == AlertKind.reminder ? '${prayer.labelFr} bientôt' : 'Heure de ${prayer.labelFr}'),
    body: d['body'] ?? '',
    prayer: prayer,
    kind: kind,
    payload: '${kind.name}:${prayer.name}',
  );
}

/// Firebase (FCM) + Supabase. Chaque brique est optionnelle : sans
/// google-services.json ou sans clés Supabase, l'appli reste pleinement
/// fonctionnelle grâce aux alertes locales.
class Backend {
  Backend._();
  static final instance = Backend._();

  bool fcmReady = false;
  String? fcmToken;
  String fcmStatus = 'Non initialisé';

  SupabaseClient? get supabase => supabaseConfigured ? Supabase.instance.client : null;
  User? get user => supabase?.auth.currentUser;

  Future<void> init() async {
    if (supabaseConfigured) {
      try {
        await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
      } catch (e) {
        debugPrint('Supabase init: $e');
      }
    }
    await _initFcm();
  }

  Future<void> _initFcm() async {
    try {
      await Firebase.initializeApp();
    } catch (e) {
      fcmStatus = 'FCM inactif : google-services.json absent';
      return;
    }
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission();
      FirebaseMessaging.onMessage.listen((m) async {
        if (m.notification != null) {
          await NotificationService.instance.showNow(
              id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
              title: m.notification!.title ?? 'Wakti',
              body: m.notification!.body ?? '',
              kind: AlertKind.reminder);
        } else {
          await _showFromMessage(m);
        }
      });
      await fm.subscribeToTopic('wakti-all');
      fcmToken = await fm.getToken();
      fm.onTokenRefresh.listen((t) {
        fcmToken = t;
        saveToken();
      });
      fcmReady = true;
      fcmStatus = 'FCM actif';
    } catch (e) {
      fcmStatus = 'FCM erreur : $e';
    }
  }

  /// Enregistre le jeton FCM de l'utilisateur connecté (table wakti_fcm_tokens).
  Future<void> saveToken({double? lat, double? lng, int? method}) async {
    final sb = supabase;
    final u = user;
    if (sb == null || u == null || fcmToken == null) return;
    try {
      await sb.from('wakti_fcm_tokens').upsert({
        'token': fcmToken,
        'user_id': u.id,
        'platform': Platform.operatingSystem,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        if (method != null) 'method': method,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'token');
    } catch (e) {
      debugPrint('saveToken: $e');
    }
  }
}
