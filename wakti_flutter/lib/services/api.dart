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

  /// Horaires d'un mois, avec l'URL construite selon les réglages du site.
  static Future<List<DayTimings>> month(Uri uri) async {
    final j = await _get(uri);
    return (j['data'] as List)
        .map((e) => DayTimings.fromAladhan(e as Map<String, dynamic>))
        .toList();
  }
}
