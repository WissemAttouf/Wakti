import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:wakti/models/prayer.dart';
import 'package:wakti/services/schedule_planner.dart';

Map<String, dynamic> _day(String ddmmyyyy, {String fajr = '05:00'}) => {
      'timings': {
        'Fajr': '$fajr (CET)',
        'Sunrise': '06:30 (CET)',
        'Dhuhr': '12:00 (CET)',
        'Asr': '15:00 (CET)',
        'Maghrib': '18:00 (CET)',
        'Isha': '19:30 (CET)',
      },
      'date': {'gregorian': {'date': ddmmyyyy}},
      'meta': {'timezone': 'Africa/Tunis'},
    };

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('parse: lit les heures dans le fuseau du lieu (Tunis = UTC+1)', () {
    final d = DayTimings.fromAladhan(_day('18-12-2026'));
    expect(d.times[Prayer.dhuhr]!.toUtc(), DateTime.utc(2026, 12, 18, 11, 0));
    expect(d.times[Prayer.fajr]!.toUtc(), DateTime.utc(2026, 12, 18, 4, 0));
  });

  test('planner: rappel 5 min avant + adhan à l\'heure, futurs seulement', () {
    final d = DayTimings.fromAladhan(_day('18-12-2026'));
    final now = DateTime.utc(2026, 12, 18, 10, 0); // Fajr passé
    final plan = planAlerts(days: [d], now: now, reminderMinutes: 5);
    // Dhuhr, Asr, Maghrib, Isha x 2 alertes = 8 ; pas de Sunrise
    expect(plan.length, 8);
    final dhuhr = plan.where((a) => a.prayer == Prayer.dhuhr).toList();
    expect(dhuhr.map((a) => a.kind),
        containsAll([AlertKind.reminder, AlertKind.adhan]));
    final rem = dhuhr.firstWhere((a) => a.kind == AlertKind.reminder);
    final adh = dhuhr.firstWhere((a) => a.kind == AlertKind.adhan);
    expect(adh.when.toUtc(), DateTime.utc(2026, 12, 18, 11, 0));
    expect(rem.when, adh.when.subtract(const Duration(minutes: 5)));
    expect(plan.any((a) => a.prayer == Prayer.sunrise), isFalse);
    expect(plan.any((a) => a.prayer == Prayer.fajr), isFalse);
  });

  test('planner: respecte les options et les prières désactivées', () {
    final d = DayTimings.fromAladhan(_day('18-12-2026'));
    final now = DateTime.utc(2026, 12, 18, 0, 0);
    final plan = planAlerts(
        days: [d],
        now: now,
        reminderOn: false,
        enabled: {Prayer.fajr, Prayer.isha});
    expect(plan.length, 2);
    expect(plan.every((a) => a.kind == AlertKind.adhan), isTrue);
  });

  test('planner: ids uniques et stables', () {
    final days = [
      DayTimings.fromAladhan(_day('18-12-2026')),
      DayTimings.fromAladhan(_day('19-12-2026')),
    ];
    final now = DateTime.utc(2026, 12, 18, 0, 0);
    final a = planAlerts(days: days, now: now);
    final b = planAlerts(days: days, now: now);
    expect(a.map((x) => x.id).toSet().length, a.length);
    expect(a.map((x) => x.id).toList(), b.map((x) => x.id).toList());
  });

  test('planner: plafonne le nombre d\'alertes', () {
    final days = [
      for (var i = 1; i <= 20; i++)
        DayTimings.fromAladhan(_day('${i.toString().padLeft(2, '0')}-12-2026'))
    ];
    final plan = planAlerts(
        days: days, now: DateTime.utc(2026, 12, 1), maxAlerts: 50);
    expect(plan.length, 50);
  });

  test('nextPrayer: prochaine prière du jour puis Fajr du lendemain', () {
    final d1 = DayTimings.fromAladhan(_day('18-12-2026'));
    final d2 = DayTimings.fromAladhan(_day('19-12-2026'));
    final n1 = nextPrayer([d1, d2], DateTime.utc(2026, 12, 18, 10, 0));
    expect(n1!.prayer, Prayer.dhuhr);
    final n2 = nextPrayer([d1, d2], DateTime.utc(2026, 12, 18, 19, 0));
    expect(n2!.prayer, Prayer.fajr);
    expect(n2.time.toUtc(), DateTime.utc(2026, 12, 19, 4, 0));
  });
}
