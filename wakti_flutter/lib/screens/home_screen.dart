import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../app_state.dart';
import '../models/prayer.dart';
import '../services/adhan_player.dart';
import '../services/schedule_planner.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});
  final AppState state;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _t;
  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
    widget.state.addListener(_r);
  }

  void _r() => mounted ? setState(() {}) : null;

  @override
  void dispose() {
    _t?.cancel();
    widget.state.removeListener(_r);
    super.dispose();
  }

  String _fmt(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    String p(int v) => v.toString().padLeft(2, '0');
    return '${p(h)}:${p(m)}:${p(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final now = DateTime.now().toUtc();
    final next = nextPrayer(s.days, now);
    final today = s.today;
    final hm = DateFormat('HH:mm');

    return RefreshIndicator(
      color: W.gold,
      onRefresh: () => s.refresh(),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          const Text('وقتي', style: TextStyle(fontSize: 30, color: W.gold, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          const Text('Wakti', style: TextStyle(fontSize: 18, color: W.muted)),
          const Spacer(),
          if (s.loading)
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: W.gold)),
        ]),
        const SizedBox(height: 4),
        Text(
            [DateFormat('EEEE d MMMM', 'fr').format(DateTime.now()), if (s.hijri != null) s.hijri!]
                .join('  ·  '),
            style: const TextStyle(color: W.muted)),
        const SizedBox(height: 16),
        if (s.error != null) ...[ErrorCard(s.error!, onRetry: () => s.refresh()), const SizedBox(height: 12)],
        if (next != null) _Hero(next: next, remaining: next.time.difference(now), fmt: _fmt),
        if (next == null && s.error == null && s.loading)
          const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator(color: W.gold))),
        if (today != null) ...[
          const SectionTitle("Horaires d'aujourd'hui"),
          for (final p in Prayer.values)
            if (today.times[p] != null)
              _Row(
                prayer: p,
                time: hm.format(today.times[p]!.toLocal()),
                isNext: next?.prayer == p && next!.time.difference(today.times[p]!).inMinutes.abs() < 1,
                passed: today.times[p]!.isBefore(now),
              ),
        ],
        if (s.scheduledCount > 0) ...[
          const SizedBox(height: 16),
          Row(children: [
            const Icon(Icons.notifications_active_outlined, size: 16, color: W.mint),
            const SizedBox(width: 8),
            Expanded(
                child: Text('${s.scheduledCount} alertes programmées sur cet appareil',
                    style: const TextStyle(color: W.muted, fontSize: 13))),
          ]),
        ],
      ]),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.next, required this.remaining, required this.fmt});
  final NextPrayer next;
  final Duration remaining;
  final String Function(Duration) fmt;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: W.line),
          gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0B4A3F), W.bg2]),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('PROCHAINE PRIÈRE',
              style: TextStyle(color: W.muted, fontSize: 12, letterSpacing: 1.4)),
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(next.prayer.labelFr, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
            const SizedBox(width: 10),
            Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(next.prayer.labelAr, style: const TextStyle(fontSize: 20, color: W.gold))),
            const Spacer(),
            Text(DateFormat('HH:mm').format(next.time.toLocal()),
                style: const TextStyle(fontSize: 26, color: W.gold, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 14),
          Text(fmt(remaining.isNegative ? Duration.zero : remaining),
              style: const TextStyle(
                  fontSize: 44, fontWeight: FontWeight.w300, fontFeatures: [FontFeature.tabularFigures()])),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: () => AdhanPlayer.instance.playFor(next.prayer.name),
              icon: const Icon(Icons.volume_up_outlined, size: 18),
              label: const Text("Écouter l'adhan"),
              style: OutlinedButton.styleFrom(foregroundColor: W.gold, side: const BorderSide(color: W.line)),
            ),
          ),
        ]),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.prayer, required this.time, required this.isNext, required this.passed});
  final Prayer prayer;
  final String time;
  final bool isNext, passed;
  @override
  Widget build(BuildContext context) {
    final color = isNext ? W.gold : (passed ? W.muted : W.ink);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isNext ? W.gold.withValues(alpha: .1) : W.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isNext ? W.gold : W.line),
      ),
      child: Row(children: [
        Text(prayer.labelFr, style: TextStyle(fontSize: 16, color: color, fontWeight: FontWeight.w600)),
        const SizedBox(width: 10),
        Text(prayer.labelAr, style: TextStyle(color: color.withValues(alpha: .7))),
        const Spacer(),
        Text(time, style: TextStyle(fontSize: 18, color: color, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}
