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
  /// Méthode de calcul Aladhan (0 = auto/omis).
  int get method => _p.getInt('method') ?? 3;
  set method(int v) => _p.setInt('method', v);
  int get school => _p.getInt('school') ?? 0;
  set school(int v) => _p.setInt('school', v);

  Set<Prayer> get enabled {
    final l = _p.getStringList('enabled');
    if (l == null) return Prayer.values.where((p) => p.isPrayer).toSet();
    return l.map((n) => Prayer.values.byName(n)).toSet();
  }
  set enabled(Set<Prayer> v) => _p.setStringList('enabled', v.map((e) => e.name).toList());

  double? get lat => _p.getDouble('lat');
  double? get lng => _p.getDouble('lng');
  void setLocation(double lat, double lng) {
    _p.setDouble('lat', lat);
    _p.setDouble('lng', lng);
  }
}

const calcMethods = <int, String>{
  3: 'Ligue islamique mondiale',
  2: 'ISNA (Amérique du Nord)',
  4: 'Umm al-Qura (La Mecque)',
  5: 'Égypte',
  1: 'Karachi',
  12: 'UOIF (France)',
  18: 'Tunisie',
  21: 'Maroc',
  19: 'Algérie',
};
