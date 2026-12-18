import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import 'models/prayer.dart';
import 'services/api.dart';
import 'services/backend.dart';
import 'services/notification_service.dart';
import 'services/schedule_planner.dart';
import 'services/settings.dart';

class AppState extends ChangeNotifier {
  AppState(this.settings);
  final Settings settings;

  List<DayTimings> days = [];
  String? error;
  bool loading = false;
  int scheduledCount = 0;
  String? hijri;

  double? get lat => settings.lat;
  double? get lng => settings.lng;

  DayTimings? get today {
    final now = DateTime.now().toUtc();
    for (final d in days) {
      final f = d.times[Prayer.fajr];
      if (f == null) continue;
      // jour courant = celui dont le Fajr est le dernier passé (ou à venir)
      final next = days.indexOf(d) + 1;
      final nextFajr = next < days.length ? days[next].times[Prayer.fajr] : null;
      if (nextFajr == null || now.isBefore(nextFajr)) {
        return d;
      }
    }
    return days.isEmpty ? null : days.last;
  }

  Future<bool> _locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        error = 'Activez la localisation de l\'appareil pour calculer les horaires.';
        return settings.lat != null;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        error = 'Autorisez la localisation pour obtenir les horaires de votre ville.';
        return settings.lat != null;
      }
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 15)));
      settings.setLocation(p.latitude, p.longitude);
      return true;
    } catch (_) {
      // garde la dernière position connue si elle existe
      if (settings.lat == null) error = 'Position introuvable. Réessayez.';
      return settings.lat != null;
    }
  }

  Future<void> refresh({bool relocate = true}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      if (relocate || settings.lat == null) {
        final ok = await _locate();
        if (!ok) return;
      }
      final la = settings.lat!, ln = settings.lng!;
      final now = DateTime.now();
      final nm = DateTime(now.year, now.month + 1);
      final results = await Future.wait([
        WaktiApi.monthTimings(la, ln, now.year, now.month,
            method: settings.method, school: settings.school),
        WaktiApi.monthTimings(la, ln, nm.year, nm.month,
            method: settings.method, school: settings.school),
      ]);
      days = [...results[0], ...results[1]];
      error = null;
      WaktiApi.hijriToday().then((h) {
        hijri = h;
        notifyListeners();
      });
      await reschedule();
      Backend.instance.saveToken(lat: la, lng: ln, method: settings.method);
    } on ApiException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Une erreur est survenue : $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> reschedule() async {
    final plan = planAlerts(
      days: days,
      now: DateTime.now().toUtc(),
      reminderMinutes: settings.reminderMinutes,
      reminderOn: settings.reminderOn,
      adhanOn: settings.adhanOn,
      enabled: settings.enabled,
    );
    scheduledCount = await NotificationService.instance
        .schedule(plan, reminderMinutes: settings.reminderMinutes);
    notifyListeners();
  }

  /// Applique un changement de réglage et reprogramme / recalcule.
  Future<void> changed({bool recompute = false}) async {
    if (recompute) {
      await refresh(relocate: false);
    } else {
      await reschedule();
    }
  }
}
