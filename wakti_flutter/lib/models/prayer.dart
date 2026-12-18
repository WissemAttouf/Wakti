import 'package:timezone/timezone.dart' as tz;

enum Prayer { fajr, sunrise, dhuhr, asr, maghrib, isha }

extension PrayerX on Prayer {
  String get apiKey => switch (this) {
        Prayer.fajr => 'Fajr',
        Prayer.sunrise => 'Sunrise',
        Prayer.dhuhr => 'Dhuhr',
        Prayer.asr => 'Asr',
        Prayer.maghrib => 'Maghrib',
        Prayer.isha => 'Isha',
      };
  String get labelFr => switch (this) {
        Prayer.fajr => 'Fajr',
        Prayer.sunrise => 'Chourouk',
        Prayer.dhuhr => 'Dhuhr',
        Prayer.asr => 'Asr',
        Prayer.maghrib => 'Maghrib',
        Prayer.isha => 'Icha',
      };
  String get labelAr => switch (this) {
        Prayer.fajr => 'الفجر',
        Prayer.sunrise => 'الشروق',
        Prayer.dhuhr => 'الظهر',
        Prayer.asr => 'العصر',
        Prayer.maghrib => 'المغرب',
        Prayer.isha => 'العشاء',
      };

  /// Le lever du soleil n'est pas une prière : aucune alerte.
  bool get isPrayer => this != Prayer.sunrise;
}

/// Horaires d'une journée, en instants absolus (le fuseau du lieu est
/// appliqué au parsing pour que les alertes tombent à la bonne heure).
class DayTimings {
  DayTimings(this.date, this.times, this.timezone);

  final DateTime date; // minuit (UTC) du jour grégorien
  final Map<Prayer, DateTime> times;
  final String timezone;

  factory DayTimings.fromAladhan(Map<String, dynamic> json) {
    final meta = json['meta'] as Map<String, dynamic>;
    final tzName = meta['timezone'] as String;
    final loc = tz.getLocation(tzName);
    final dateStr = (json['date']['gregorian']['date'] as String); // dd-MM-yyyy
    final p = dateStr.split('-').map(int.parse).toList();
    final timings = json['timings'] as Map<String, dynamic>;
    final out = <Prayer, DateTime>{};
    for (final pr in Prayer.values) {
      final raw = timings[pr.apiKey] as String?;
      final m = raw == null ? null : RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw);
      if (m == null) continue;
      out[pr] = tz.TZDateTime(loc, p[2], p[1], p[0], int.parse(m[1]!),
              int.parse(m[2]!))
          .toUtc();
    }
    return DayTimings(DateTime.utc(p[2], p[1], p[0]), out, tzName);
  }
}
