import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app_state.dart';
import 'screens/duas_screen.dart';
import 'screens/home_screen.dart';
import 'screens/qibla_screen.dart';
import 'screens/quran_screen.dart';
import 'screens/settings_screen.dart';
import 'services/adhan_player.dart';
import 'services/backend.dart';
import 'services/notification_service.dart';
import 'services/settings.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr');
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
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.onTap = (p) {
      if (p.startsWith('adhan:')) AdhanPlayer.instance.playFor(p.substring(6));
    };
    widget.state.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Reprogramme les alertes (fenêtre glissante) à chaque retour dans l'appli.
    if (s == AppLifecycleState.resumed && widget.state.days.isNotEmpty) {
      widget.state.refresh(relocate: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(state: widget.state),
      QiblaScreen(state: widget.state),
      const DuasScreen(),
      const QuranScreen(),
      SettingsScreen(state: widget.state),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _i, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.access_time), label: 'Prières'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Qibla'),
          NavigationDestination(icon: Icon(Icons.favorite_border), label: 'Douas'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Coran'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Réglages'),
        ],
      ),
    );
  }
}
