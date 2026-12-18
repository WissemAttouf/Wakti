import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models/prayer.dart';
import '../services/notification_service.dart';
import '../services/schedule_planner.dart';
import '../services/settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.state});
  final AppState state;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppState get s => widget.state;
  Settings get cfg => s.settings;

  @override
  void initState() {
    super.initState();
    s.addListener(_refresh);
  }

  @override
  void dispose() {
    s.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() => setState(() {});
  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  /// Reprogramme les alarmes après un changement.
  void _changed() => s.reschedule();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alertes de prière')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
      Text(
          s.config == null
              ? 'Choisissez d\'abord votre ville ou le GPS dans Wakti pour programmer les alarmes.'
              : s.error ?? '${s.scheduledCount} alertes programmées, aux heures affichées dans Wakti.',
          style: const TextStyle(color: W.muted)),
      const SectionTitle('Alertes de prière'),
      Card(
        child: Column(children: [
          SwitchListTile(
            title: const Text('Rappel avant la prière'),
            subtitle: Text('${cfg.reminderMinutes} minutes avant'),
            value: cfg.reminderOn,
            onChanged: (v) => setState(() {
              cfg.reminderOn = v;
              _changed();
            }),
          ),
          if (cfg.reminderOn)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Slider(
                min: 1,
                max: 30,
                divisions: 29,
                label: '${cfg.reminderMinutes} min',
                value: cfg.reminderMinutes.toDouble(),
                onChanged: (v) => setState(() => cfg.reminderMinutes = v.round()),
                onChangeEnd: (_) => _changed(),
              ),
            ),
          SwitchListTile(
            title: const Text("Adhan à l'heure de la prière"),
            subtitle: const Text("Son de l'adhan joué par la notification"),
            value: cfg.adhanOn,
            onChanged: (v) => setState(() {
              cfg.adhanOn = v;
              _changed();
            }),
          ),
        ]),
      ),
      const SectionTitle('Prières concernées'),
      Card(
        child: Column(children: [
          for (final p in Prayer.values.where((p) => p.isPrayer))
            CheckboxListTile(
              title: Text('${p.labelFr}  ${p.labelAr}'),
              value: cfg.enabled.contains(p),
              activeColor: W.gold,
              checkColor: Colors.black,
              onChanged: (v) => setState(() {
                final e = cfg.enabled;
                v == true ? e.add(p) : e.remove(p);
                cfg.enabled = e;
                _changed();
              }),
            ),
        ]),
      ),
      const SectionTitle('Notifications'),
      Card(
        child: Column(children: [
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined, color: W.gold),
            title: const Text('Autoriser les notifications et alarmes'),
            subtitle: const Text('Requis pour recevoir l\'adhan à l\'heure exacte'),
            onTap: () async {
              final ok = await NotificationService.instance.requestPermissions();
              await s.reschedule();
              _snack(ok ? 'Autorisations accordées' : 'Notifications refusées dans les réglages Android');
            },
          ),
          ListTile(
            leading: const Icon(Icons.play_circle_outline, color: W.gold),
            title: const Text('Tester la notification d\'adhan'),
            onTap: () => NotificationService.instance.showNow(
                id: 1,
                title: "C'est l'heure de Dhuhr",
                body: 'Test de notification d\'adhan',
                prayer: Prayer.dhuhr,
                kind: AlertKind.adhan),
          ),
        ]),
      ),
      const SizedBox(height: 24),
      const Center(child: Text('Wakti · وقتي', style: TextStyle(color: W.muted))),
    ]),
    );
  }
}
