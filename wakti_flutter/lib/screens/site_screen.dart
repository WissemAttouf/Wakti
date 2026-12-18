import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../app_state.dart';
import '../theme.dart';
import 'settings_screen.dart';

const siteHost = 'wakti-ashen.vercel.app';

/// Pages ouvertes dans l'appli : le site et son parcours de connexion.
bool _staysInApp(Uri u) =>
    u.scheme == 'https' &&
    (u.host == siteHost || u.host == 'github.com' || u.host == 'discord.com' || u.host.endsWith('.supabase.co'));

/// Envoie à l'appli la position et la méthode choisies dans le site.
const _bridge = '''
(function () {
  if (window.__waktiBridge) return;
  window.__waktiBridge = true;
  var last = '';
  function read(k) { try { return JSON.parse(localStorage.getItem('wakti:' + k)); } catch (e) { return null; } }
  function send() {
    var v = JSON.stringify({ loc: read('loc'), method: read('method') || 'auto', school: read('school') || '0' });
    if (v !== last) { last = v; WaktiApp.postMessage(v); }
  }
  send();
  setInterval(send, 3000);
  // La position demandée par le site est fournie par Android (plus fiable qu'en WebView).
  var waiting = {}, n = 0;
  navigator.geolocation.getCurrentPosition = function (ok, err) {
    waiting[++n] = [ok, err];
    WaktiGeo.postMessage(String(n));
  };
  window.__waktiPosition = function (id, lat, lng) {
    var c = waiting[id];
    if (!c) return;
    delete waiting[id];
    if (lat === null) { if (c[1]) c[1]({ code: 1, message: 'Position indisponible' }); }
    else c[0]({ coords: { latitude: lat, longitude: lng, accuracy: 100 } });
  };
})();
''';

class SiteScreen extends StatefulWidget {
  const SiteScreen({super.key, required this.state});
  final AppState state;
  @override
  State<SiteScreen> createState() => _SiteScreenState();
}

class _SiteScreenState extends State<SiteScreen> {
  late final WebViewController _web;
  int _progress = 0;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(W.bg)
      ..addJavaScriptChannel('WaktiApp', onMessageReceived: (m) async {
        // Seul le site Wakti peut piloter les alarmes.
        final url = await _web.currentUrl();
        if (Uri.tryParse(url ?? '')?.host == siteHost) widget.state.siteChanged(m.message);
      })
      ..addJavaScriptChannel('WaktiGeo', onMessageReceived: (m) async {
        final id = int.tryParse(m.message);
        final url = await _web.currentUrl();
        if (id == null || Uri.tryParse(url ?? '')?.host != siteHost) return;
        final p = await _position();
        await _web.runJavaScript(
            'window.__waktiPosition($id, ${p?.latitude ?? 'null'}, ${p?.longitude ?? 'null'})');
      })
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        onPageStarted: (_) => setState(() => _failed = false),
        onPageFinished: (url) {
          if (Uri.tryParse(url)?.host == siteHost) _web.runJavaScript(_bridge);
        },
        onWebResourceError: (e) {
          if (e.isForMainFrame ?? false) setState(() => _failed = true);
        },
        onNavigationRequest: (r) {
          final u = Uri.parse(r.url);
          if (_staysInApp(u)) return NavigationDecision.navigate;
          if (u.scheme == 'https' || u.scheme == 'mailto') {
            launchUrl(u, mode: LaunchMode.externalApplication);
          }
          return NavigationDecision.prevent;
        },
      ));

    final android = _web.platform;
    if (android is AndroidWebViewController) {
      // Enchaînement des versets audio sans nouvel appui à chaque fois.
      android.setMediaPlaybackRequiresUserGesture(false);
    }
    _web.loadRequest(Uri.https(siteHost, '/'));
  }

  Future<Position?> _position() async {
    try {
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
      try {
        return await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 15)));
      } catch (_) {
        return await Geolocator.getLastKnownPosition();
      }
    } catch (_) {
      return null;
    }
  }

  void _openAlerts() => Navigator.push(
      context, MaterialPageRoute(builder: (_) => SettingsScreen(state: widget.state)));

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (await _web.canGoBack()) {
            await _web.goBack();
          } else {
            await SystemNavigator.pop();
          }
        },
        child: Scaffold(
          body: SafeArea(
            child: Stack(children: [
              WebViewWidget(controller: _web),
              if (_progress < 100 && !_failed)
                LinearProgressIndicator(value: _progress / 100, color: W.gold, minHeight: 2),
              if (_failed)
                ColoredBox(
                  color: W.bg,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text(
                            'Wakti ne peut pas se charger. Vérifiez la connexion.\n'
                            'Les alarmes déjà programmées sonneront quand même.',
                            textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                            onPressed: () => _web.loadRequest(Uri.https(siteHost, '/')),
                            child: const Text('Réessayer')),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
          // Au-dessus de la barre de navigation du site.
          floatingActionButton: Padding(
            padding: const EdgeInsets.only(bottom: 72),
            child: FloatingActionButton.small(
              tooltip: 'Alertes de prière',
              backgroundColor: W.gold,
              foregroundColor: W.bg,
              onPressed: _openAlerts,
              child: const Icon(Icons.notifications_active_outlined),
            ),
          ),
        ),
      );
}
