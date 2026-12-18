import 'package:flutter_test/flutter_test.dart';
import 'package:wakti/models/site_config.dart';

void main() {
  test('Tunisie en GPS : méthode 18 + ajustements, comme le site', () {
    final c = SiteConfig.fromJson(
        '{"loc":{"type":"coords","lat":36.8,"lng":10.18,"label":"Tunis","country":""},"method":"auto","school":"0"}')!;
    final u = c.calendarUri(2026, 12);
    expect(u.path, '/v1/calendar/2026/12');
    expect(u.queryParameters, {
      'latitude': '36.8',
      'longitude': '10.18',
      'method': '18',
      'tune': '0,2,0,0,1,0,0,0,0',
    });
  });

  test('ville hors Tunisie en auto : pas de méthode imposée, école hanafi', () {
    final c = SiteConfig.fromJson(
        '{"loc":{"type":"city","city":"Paris","country":"FR","label":"Paris"},"method":"auto","school":"1"}')!;
    final u = c.calendarUri(2027, 1);
    expect(u.path, '/v1/calendarByCity/2027/1');
    expect(u.queryParameters, {'city': 'Paris', 'country': 'FR', 'school': '1'});
  });

  test('méthode choisie respectée', () {
    final c = SiteConfig.fromJson(
        '{"loc":{"type":"city","city":"Paris","country":"FR"},"method":"12","school":"0"}')!;
    expect(c.calendarUri(2027, 1).queryParameters['method'], '12');
  });

  test('pas de position ou données invalides : rien à programmer', () {
    expect(SiteConfig.fromJson('{"loc":null}'), isNull);
    expect(SiteConfig.fromJson('pas du json'), isNull);
    expect(SiteConfig.fromJson('{"loc":{"type":"coords"}}'), isNull);
  });
}
