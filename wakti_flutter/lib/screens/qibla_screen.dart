import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../app_state.dart';
import '../services/api.dart';
import '../theme.dart';
import '../widgets/common.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, required this.state});
  final AppState state;
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  double? _qibla;
  String? _error;
  bool _loading = false;
  double? _forLat;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_maybeLoad);
    _maybeLoad();
  }

  @override
  void dispose() {
    widget.state.removeListener(_maybeLoad);
    super.dispose();
  }

  Future<void> _maybeLoad() async {
    final s = widget.state;
    if (s.lat == null || _loading || _forLat == s.lat) return;
    _loading = true;
    try {
      final q = await WaktiApi.qibla(s.lat!, s.lng!);
      if (!mounted) return;
      setState(() {
        _qibla = q;
        _forLat = s.lat;
        _error = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      _loading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Qibla', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
      const Text('Direction de la Kaaba (API Aladhan)', style: TextStyle(color: W.muted)),
      const SizedBox(height: 16),
      if (s.lat == null)
        ErrorCard(s.error ?? 'Position en cours de détection…', onRetry: () => s.refresh())
      else if (_error != null)
        ErrorCard(_error!, onRetry: () {
          _forLat = null;
          _maybeLoad();
        })
      else if (_qibla == null)
        const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator(color: W.gold)))
      else
        StreamBuilder<CompassEvent>(
          stream: FlutterCompass.events,
          builder: (context, snap) {
            final heading = snap.data?.heading;
            final hasCompass = heading != null;
            // Angle de l'aiguille par rapport au haut de l'écran.
            final needle = ((_qibla! - (heading ?? 0)) % 360) * math.pi / 180;
            final diff = hasCompass ? ((_qibla! - heading + 540) % 360 - 180).abs() : 999;
            final aligned = diff < 4;
            return Column(children: [
              SizedBox(
                width: 300,
                height: 300,
                child: Stack(alignment: Alignment.center, children: [
                  Transform.rotate(
                    angle: hasCompass ? -heading * math.pi / 180 : 0,
                    child: CustomPaint(size: const Size(300, 300), painter: _DialPainter()),
                  ),
                  Transform.rotate(
                    angle: needle,
                    child: Icon(Icons.navigation,
                        size: 120, color: aligned ? W.mint : W.gold),
                  ),
                  const Text('🕋', style: TextStyle(fontSize: 22)),
                ]),
              ),
              const SizedBox(height: 16),
              Text('${_qibla!.toStringAsFixed(1)}°',
                  style: const TextStyle(fontSize: 40, color: W.gold, fontWeight: FontWeight.w300)),
              Text('depuis le nord vrai', style: const TextStyle(color: W.muted)),
              const SizedBox(height: 12),
              Text(
                  !hasCompass
                      ? 'Boussole indisponible sur cet appareil : orientez-vous à ${_qibla!.toStringAsFixed(0)}° du nord.'
                      : aligned
                          ? 'Vous faites face à la Qibla ✓'
                          : 'Tournez le téléphone jusqu\'à ce que la flèche pointe vers le haut.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: aligned ? W.mint : W.muted)),
              const SizedBox(height: 8),
              const Text('Posez le téléphone à plat, loin des objets métalliques.',
                  style: TextStyle(color: W.muted, fontSize: 12)),
            ]);
          },
        ),
    ]);
  }
}

class _DialPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final ctr = s.center(Offset.zero);
    final r = s.width / 2 - 4;
    c.drawCircle(ctr, r, Paint()..color = W.card);
    c.drawCircle(ctr, r, Paint()..style = PaintingStyle.stroke..color = W.line..strokeWidth = 1.5);
    final tick = Paint()..color = W.muted..strokeWidth = 1;
    for (var i = 0; i < 72; i++) {
      final a = i * 5 * math.pi / 180;
      final len = i % 9 == 0 ? 14.0 : 6.0;
      c.drawLine(ctr + Offset(math.sin(a), -math.cos(a)) * (r - len),
          ctr + Offset(math.sin(a), -math.cos(a)) * r, tick);
    }
    for (final e in {'N': 0.0, 'E': 90.0, 'S': 180.0, 'W': 270.0}.entries) {
      final a = e.value * math.pi / 180;
      final tp = TextPainter(
          text: TextSpan(text: e.key, style: TextStyle(color: e.key == 'N' ? W.gold : W.muted, fontSize: 14, fontWeight: FontWeight.w700)),
          textDirection: TextDirection.ltr)
        ..layout();
      final o = ctr + Offset(math.sin(a), -math.cos(a)) * (r - 30) - Offset(tp.width / 2, tp.height / 2);
      tp.paint(c, o);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}
