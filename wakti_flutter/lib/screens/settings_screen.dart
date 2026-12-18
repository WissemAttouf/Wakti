import 'package:flutter/material.dart';

import '../app_state.dart';
import '../config.dart';
import '../models/prayer.dart';
import '../services/backend.dart';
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
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String? _authMsg;
  bool _busy = false;

  void _snack(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _auth(bool signUp) async {
    final sb = Backend.instance.supabase;
    if (sb == null) return;
    setState(() {
      _busy = true;
      _authMsg = null;
    });
    try {
      if (signUp) {
        await sb.auth.signUp(email: _email.text.trim(), password: _pass.text);
        _authMsg = 'Compte créé. Vérifiez votre e-mail si une confirmation est demandée.';
      } else {
        await sb.auth.signInWithPassword(email: _email.text.trim(), password: _pass.text);
        await Backend.instance.saveToken(lat: s.lat, lng: s.lng, method: cfg.method);
        _authMsg = null;
      }
    } catch (e) {
      _authMsg = 'Échec : ${e.toString().replaceAll(RegExp(r'^\w*Exception:?\s*'), '')}';
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final be = Backend.instance;
    final user = be.user;
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Réglages', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
      const SectionTitle('Alertes de prière'),
      Card(
        child: Column(children: [
          SwitchListTile(
            title: const Text('Rappel avant la prière'),
            subtitle: Text('${cfg.reminderMinutes} minutes avant'),
            value: cfg.reminderOn,
            onChanged: (v) => setState(() {
              cfg.reminderOn = v;
              s.changed();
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
                onChangeEnd: (_) => s.changed(),
              ),
            ),
          SwitchListTile(
            title: const Text("Adhan à l'heure de la prière"),
            subtitle: const Text("Son de l'adhan joué par la notification"),
            value: cfg.adhanOn,
            onChanged: (v) => setState(() {
              cfg.adhanOn = v;
              s.changed();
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
                s.changed();
              }),
            ),
        ]),
      ),
      const SectionTitle('Calcul des horaires'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: [
            DropdownButtonFormField<int>(
              initialValue: calcMethods.containsKey(cfg.method) ? cfg.method : 3,
              decoration: const InputDecoration(labelText: 'Méthode'),
              dropdownColor: W.panel,
              items: [for (final e in calcMethods.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
              onChanged: (v) {
                if (v == null) return;
                setState(() => cfg.method = v);
                s.changed(recompute: true);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: cfg.school,
              decoration: const InputDecoration(labelText: 'École (Asr)'),
              dropdownColor: W.panel,
              items: const [
                DropdownMenuItem(value: 0, child: Text('Chafi’i / Maliki / Hanbali')),
                DropdownMenuItem(value: 1, child: Text('Hanafi')),
              ],
              onChanged: (v) {
                if (v == null) return;
                setState(() => cfg.school = v);
                s.changed(recompute: true);
              },
            ),
          ]),
        ),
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
          ListTile(
            leading: const Icon(Icons.cloud_outlined, color: W.gold),
            title: const Text('Firebase Cloud Messaging'),
            subtitle: Text(be.fcmStatus),
          ),
        ]),
      ),
      const SectionTitle('Compte (Supabase)'),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: !supabaseConfigured
              ? const Text('Supabase non configuré dans ce build.', style: TextStyle(color: W.muted))
              : user != null
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Connecté : ${user.email}'),
                      const SizedBox(height: 8),
                      OutlinedButton(
                          onPressed: () async {
                            await be.supabase!.auth.signOut();
                            if (mounted) setState(() {});
                          },
                          child: const Text('Se déconnecter')),
                    ])
                  : Column(children: [
                      TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(labelText: 'E-mail')),
                      const SizedBox(height: 10),
                      TextField(
                          controller: _pass,
                          obscureText: true,
                          autofillHints: const [AutofillHints.password],
                          decoration: const InputDecoration(labelText: 'Mot de passe')),
                      if (_authMsg != null)
                        Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(_authMsg!, style: const TextStyle(color: W.gold))),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                            child: FilledButton(
                                onPressed: _busy ? null : () => _auth(false), child: const Text('Connexion'))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: OutlinedButton(
                                onPressed: _busy ? null : () => _auth(true), child: const Text('Créer un compte'))),
                      ]),
                    ]),
        ),
      ),
      const SizedBox(height: 24),
      const Center(child: Text('Wakti · وقتي', style: TextStyle(color: W.muted))),
    ]);
  }
}
