import 'package:shared_preferences/shared_preferences.dart';
import '../models/prayer.dart';

class Settings {
  Settings(this._p);
  final SharedPreferences _p;

  static Future<Settings> load() async => Settings(await SharedPreferences.getInstance());

  bool get reminderOn => _p.getBool('reminderOn') ?? true;
  set reminderOn(bool v) => _p.setBool('reminderOn', v);
  bool get adhanOn => _p.getBool('adhanOn') ?? true;
  set adhanOn(bool v) => _p.setBool('adhanOn', v);
  int get reminderMinutes => _p.getInt('reminderMinutes') ?? 5;
  set reminderMinutes(int v) => _p.setInt('reminderMinutes', v);
  Set<Prayer> get enabled {
    final l = _p.getStringList('enabled');
    if (l == null) return Prayer.values.where((p) => p.isPrayer).toSet();
    return l.map((n) => Prayer.values.byName(n)).toSet();
  }
  set enabled(Set<Prayer> v) => _p.setStringList('enabled', v.map((e) => e.name).toList());

  /// Derniers réglages lus dans le site, pour reprogrammer sans attendre la page.
  String? get siteConfig => _p.getString('siteConfig');
  set siteConfig(String? v) => v == null ? _p.remove('siteConfig') : _p.setString('siteConfig', v);
}
