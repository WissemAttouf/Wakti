import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme.dart';
import '../widgets/common.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  List<Map<String, dynamic>>? _s;
  String? _err;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final s = await WaktiApi.surahs();
      if (mounted) setState(() => _s = s);
    } on ApiException catch (e) {
      if (mounted) setState(() => _err = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = (_s ?? []).where((s) {
      if (_q.isEmpty) return true;
      final q = _q.toLowerCase();
      return (s['englishName'] as String).toLowerCase().contains(q) ||
          (s['name'] as String).contains(_q) ||
          '${s['number']}' == _q;
    }).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Coran', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          const Text('Texte uthmani · traduction Hamidullah', style: TextStyle(color: W.muted)),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Sourate (nom ou numéro)', isDense: true),
            onChanged: (v) => setState(() => _q = v.trim()),
          ),
        ]),
      ),
      Expanded(
        child: _err != null
            ? Padding(padding: const EdgeInsets.all(16), child: ErrorCard(_err!, onRetry: _load))
            : _s == null
                ? const Center(child: CircularProgressIndicator(color: W.gold))
                : ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final s = list[i];
                      return ListTile(
                        leading: CircleAvatar(
                            backgroundColor: W.gold.withValues(alpha: .15),
                            child: Text('${s['number']}', style: const TextStyle(color: W.gold, fontSize: 13))),
                        title: Text(s['englishName']),
                        subtitle: Text('${s['numberOfAyahs']} versets · ${s['revelationType'] == 'Meccan' ? 'Mecquoise' : 'Médinoise'}',
                            style: const TextStyle(color: W.muted)),
                        trailing: Text(s['name'], style: const TextStyle(fontSize: 20, color: W.gold)),
                        onTap: () => Navigator.push(
                            context, MaterialPageRoute(builder: (_) => SurahPage(number: s['number'], title: s['englishName']))),
                      );
                    },
                  ),
      ),
    ]);
  }
}

class SurahPage extends StatefulWidget {
  const SurahPage({super.key, required this.number, required this.title});
  final int number;
  final String title;
  @override
  State<SurahPage> createState() => _SurahPageState();
}

class _SurahPageState extends State<SurahPage> {
  List<Map<String, dynamic>>? _a;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _err = null);
    try {
      final a = await WaktiApi.surahAyahs(widget.number);
      if (mounted) setState(() => _a = a);
    } on ApiException catch (e) {
      if (mounted) setState(() => _err = e.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: _err != null
            ? Padding(padding: const EdgeInsets.all(16), child: ErrorCard(_err!, onRetry: _load))
            : _a == null
                ? const Center(child: CircularProgressIndicator(color: W.gold))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _a!.length,
                    separatorBuilder: (_, __) => const Divider(color: W.line, height: 28),
                    itemBuilder: (_, i) {
                      final v = _a![i];
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Directionality(
                            textDirection: TextDirection.rtl,
                            child: SizedBox(width: double.infinity, child: Text('${v['ar']} ﴿${v['n']}﴾', style: arabicStyle.copyWith(fontSize: 26)))),
                        const SizedBox(height: 6),
                        Text(v['fr'], style: const TextStyle(color: W.muted, height: 1.5)),
                      ]);
                    },
                  ),
      );
}
