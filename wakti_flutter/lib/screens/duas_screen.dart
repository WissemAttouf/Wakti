import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

class DuasScreen extends StatefulWidget {
  const DuasScreen({super.key});
  @override
  State<DuasScreen> createState() => _DuasScreenState();
}

class _DuasScreenState extends State<DuasScreen> {
  List<Map<String, dynamic>> _all = [];
  String _cat = 'Tout';
  String _q = '';

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/duas.json').then((s) {
      if (mounted) setState(() => _all = (jsonDecode(s) as List).cast<Map<String, dynamic>>());
    });
  }

  @override
  Widget build(BuildContext context) {
    final cats = ['Tout', ..._all.map((d) => d['cat'] as String).toSet()];
    final list = _all.where((d) {
      if (_cat != 'Tout' && d['cat'] != _cat) return false;
      if (_q.isEmpty) return true;
      final q = _q.toLowerCase();
      return (d['title'] as String).toLowerCase().contains(q) ||
          (d['translation'] as String).toLowerCase().contains(q) ||
          (d['arabic'] as String).contains(_q);
    }).toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Douas', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
          const Text('Invocations authentiques, disponibles hors ligne', style: TextStyle(color: W.muted)),
          const SizedBox(height: 12),
          TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Rechercher', isDense: true),
            onChanged: (v) => setState(() => _q = v.trim()),
          ),
        ]),
      ),
      SizedBox(
        height: 44,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final c in cats)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Text(c),
                selected: _cat == c,
                onSelected: (_) => setState(() => _cat = c),
                selectedColor: W.gold.withValues(alpha: .2),
                side: const BorderSide(color: W.line),
              ),
            ),
        ]),
      ),
      Expanded(
        child: list.isEmpty
            ? const Center(child: Text('Aucune doua trouvée', style: TextStyle(color: W.muted)))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _DuaCard(list[i]),
              ),
      ),
    ]);
  }
}

class _DuaCard extends StatelessWidget {
  const _DuaCard(this.d);
  final Map<String, dynamic> d;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(d['title'], style: const TextStyle(color: W.gold, fontWeight: FontWeight.w600, fontSize: 15))),
              IconButton(
                tooltip: 'Copier',
                icon: const Icon(Icons.copy, size: 18, color: W.muted),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: '${d['arabic']}\n\n${d['translation']}\n(${d['source']})'));
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Doua copiée'), duration: Duration(seconds: 1)));
                },
              ),
            ]),
            Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(width: double.infinity, child: Text(d['arabic'], style: arabicStyle)),
            ),
            const SizedBox(height: 8),
            Text(d['translation'], style: const TextStyle(height: 1.5)),
            const SizedBox(height: 8),
            Text('Source : ${d['source']}', style: const TextStyle(color: W.muted, fontSize: 12)),
          ]),
        ),
      );
}
