import 'package:flutter/foundation.dart';

import 'models/prayer.dart';
import 'models/site_config.dart';
import 'services/api.dart';
import 'services/notification_service.dart';
import 'services/schedule_planner.dart';
import 'services/settings.dart';

class AppState extends ChangeNotifier {
  AppState(this.settings) : config = SiteConfig.fromJson(settings.siteConfig ?? '');
  final Settings settings;

  SiteConfig? config;
  List<DayTimings> days = [];
  String? error;
  int scheduledCount = 0;

  /// Appelé quand le site signale sa position et sa méthode de calcul.
  Future<void> siteChanged(String raw) async {
    final c = SiteConfig.fromJson(raw);
    if (c == null || (c.raw == config?.raw && days.isNotEmpty)) return;
    config = c;
    settings.siteConfig = raw;
    await refresh();
  }

  Future<void> refresh() async {
    final c = config;
    if (c == null) return;
    error = null;
    try {
      final now = DateTime.now();
      final next = DateTime(now.year, now.month + 1);
      final lists = await Future.wait([
        WaktiApi.month(c.calendarUri(now.year, now.month)),
        WaktiApi.month(c.calendarUri(next.year, next.month)),
      ]);
      days = [...lists[0], ...lists[1]];
      await reschedule();
    } catch (e) {
      // Hors ligne : les alarmes déjà posées restent en place.
      error = e is ApiException ? e.message : 'Programmation des alertes impossible : $e';
    }
    notifyListeners();
  }

  Future<void> reschedule() async {
    if (days.isEmpty) return;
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
}
