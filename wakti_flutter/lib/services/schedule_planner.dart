import '../models/prayer.dart';

enum AlertKind { reminder, adhan }

class PlannedAlert {
  PlannedAlert(this.id, this.when, this.kind, this.prayer);
  final int id;
  final DateTime when;
  final AlertKind kind;
  final Prayer prayer;
}

class NextPrayer {
  NextPrayer(this.prayer, this.time);
  final Prayer prayer;
  final DateTime time;
}

int _alertId(DateTime day, Prayer p, AlertKind k) {
  final days = day.difference(DateTime.utc(2020)).inDays;
  return days * 20 + p.index * 2 + k.index;
}

/// Construit la liste des alertes à programmer : rappel N minutes avant,
/// adhan à l'heure exacte. Seules les alertes futures sont retenues.
List<PlannedAlert> planAlerts({
  required List<DayTimings> days,
  required DateTime now,
  int reminderMinutes = 5,
  bool reminderOn = true,
  bool adhanOn = true,
  Set<Prayer>? enabled,
  int maxAlerts = 120,
}) {
  final out = <PlannedAlert>[];
  for (final d in days) {
    for (final p in Prayer.values.where((p) => p.isPrayer)) {
      if (enabled != null && !enabled.contains(p)) continue;
      final t = d.times[p];
      if (t == null) continue;
      if (reminderOn && reminderMinutes > 0) {
        final r = t.subtract(Duration(minutes: reminderMinutes));
        if (r.isAfter(now)) {
          out.add(PlannedAlert(
              _alertId(d.date, p, AlertKind.reminder), r, AlertKind.reminder, p));
        }
      }
      if (adhanOn && t.isAfter(now)) {
        out.add(PlannedAlert(
            _alertId(d.date, p, AlertKind.adhan), t, AlertKind.adhan, p));
      }
    }
  }
  out.sort((a, b) => a.when.compareTo(b.when));
  return out.length > maxAlerts ? out.sublist(0, maxAlerts) : out;
}

NextPrayer? nextPrayer(List<DayTimings> days, DateTime now) {
  NextPrayer? best;
  for (final d in days) {
    for (final e in d.times.entries) {
      if (e.key == Prayer.sunrise) continue;
      if (e.value.isAfter(now) &&
          (best == null || e.value.isBefore(best.time))) {
        best = NextPrayer(e.key, e.value);
      }
    }
  }
  return best;
}
