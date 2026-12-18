import 'dart:convert';

/// Réglages choisis dans le site (localStorage). Les alarmes natives reprennent
/// le même calcul que `timingsURL()` dans js/app.js.
class SiteConfig {
  SiteConfig._(this.raw, this.loc, this.method, this.school);

  final String raw;
  final Map<String, dynamic> loc;
  final String method;
  final String school;

  static SiteConfig? fromJson(String raw) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final loc = j['loc'] as Map<String, dynamic>?;
      if (loc == null) return null;
      final ok = loc['type'] == 'coords'
          ? loc['lat'] != null && loc['lng'] != null
          : loc['city'] != null && loc['country'] != null;
      if (!ok) return null;
      return SiteConfig._(raw, loc, '${j['method'] ?? 'auto'}', '${j['school'] ?? '0'}');
    } catch (_) {
      return null;
    }
  }

  Uri calendarUri(int year, int month) {
    final coords = loc['type'] == 'coords';
    final tunisia = '${loc['country'] ?? ''}'.toUpperCase() == 'TN' ||
        RegExp('tunis', caseSensitive: false).hasMatch('${loc['label'] ?? ''}');
    return Uri.https('api.aladhan.com', '/v1/${coords ? 'calendar' : 'calendarByCity'}/$year/$month', {
      if (coords) ...{'latitude': '${loc['lat']}', 'longitude': '${loc['lng']}'}
      else ...{'city': '${loc['city']}', 'country': '${loc['country']}'},
      if (tunisia) ...{
        'method': method == 'auto' ? '18' : method,
        'tune': '0,2,0,0,1,0,0,0,0',
      } else if (method != 'auto')
        'method': method,
      if (school == '1') 'school': '1',
    });
  }
}
