import 'package:flutter/material.dart';

import 'app_state.dart';
import 'screens/site_screen.dart';
import 'services/adhan_player.dart';
import 'services/backend.dart';
import 'services/notification_service.dart';
import 'services/settings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  await NotificationService.instance.init();
  await Backend.instance.init();
  runApp(WaktiApp(state: AppState(settings)));
}

class WaktiApp extends StatelessWidget {
  const WaktiApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Wakti',
        debugShowCheckedModeBanner: false,
        theme: W.theme(),
        home: Shell(state: state),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.state});
  final AppState state;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.onTap = (p) {
      if (p.startsWith('adhan:')) AdhanPlayer.instance.playFor(p.substring(6));
    };
    _start();
  }

  Future<void> _start() async {
    await NotificationService.instance.requestPermissions();
    await widget.state.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Fenêtre glissante : reprogramme à chaque retour dans l'appli.
    if (s == AppLifecycleState.resumed) widget.state.refresh();
  }

  @override
  Widget build(BuildContext context) => SiteScreen(state: widget.state);
}
