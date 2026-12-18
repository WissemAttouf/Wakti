import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/prayer.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class WaktiApi {
  static const _aladhan = 'https://api.aladhan.com/v1';
  static const _timeout = Duration(seconds: 12);

  static Future<Map<String, dynamic>> _get(Uri uri) async {
    try {
      final r = await http.get(uri).timeout(_timeout);
      if (r.statusCode != 200) throw ApiException('Erreur serveur (${r.statusCode})');
      return jsonDecode(r.body) as Map<String, dynamic>;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException('Connexion impossible. Vérifiez votre réseau.');
    }
  }

  /// Horaires d'un mois complet (API Aladhan « calendar »).
  static Future<List<DayTimings>> monthTimings(
      double lat, double lng, int year, int month,
      {required int method, required int school}) async {
    final uri = Uri.parse('$_aladhan/calendar/$year/$month').replace(queryParameters: {
      'latitude': '$lat',
      'longitude': '$lng',
      'method': '$method',
      'school': '$school',
    });
    final j = await _get(uri);
    final data = j['data'] as List;
    return data.map((e) => DayTimings.fromAladhan(e as Map<String, dynamic>)).toList();
  }

  /// Direction réelle de la Qibla (degrés depuis le nord) — API Aladhan.
  static Future<double> qibla(double lat, double lng) async {
    final j = await _get(Uri.parse('$_aladhan/qibla/$lat/$lng'));
    return (j['data']['direction'] as num).toDouble();
  }

  /// Date hégirienne du jour, fournie par Aladhan.
  static Future<String?> hijriToday() async {
    try {
      final now = DateTime.now();
      final d = '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year}';
      final j = await _get(Uri.parse('$_aladhan/gToH/$d'));
      final h = j['data']['hijri'];
      return '${h['day']} ${h['month']['ar']} ${h['year']}';
    } catch (_) {
      return null;
    }
  }

  // --- Coran (api.alquran.cloud) ---
  static Future<List<Map<String, dynamic>>> surahs() async {
    final j = await _get(Uri.parse('https://api.alquran.cloud/v1/surah'));
    return (j['data'] as List).cast<Map<String, dynamic>>();
  }

  static Future<List<Map<String, dynamic>>> surahAyahs(int n) async {
    final j = await _get(Uri.parse(
        'https://api.alquran.cloud/v1/surah/$n/editions/quran-uthmani,fr.hamidullah'));
    final ed = j['data'] as List;
    final ar = (ed[0]['ayahs'] as List);
    final fr = (ed[1]['ayahs'] as List);
    return [
      for (var i = 0; i < ar.length; i++)
        {'n': ar[i]['numberInSurah'], 'ar': ar[i]['text'], 'fr': fr[i]['text']}
    ];
  }
}
