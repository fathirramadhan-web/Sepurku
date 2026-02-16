import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/tk_core.dart';

/// Stasiun favorit — persist lokal lewat SharedPreferences (tanpa server).
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});
  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  List<Map<String, dynamic>> _all = [];
  Set<String> _favCodes = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _favCodes = (prefs.getStringList('tk_favorites') ?? []).toSet();
    // ambil daftar stasiun dari core
    final res = TkCore.instance().call('searchStations', {'q': '', 'limit': 500});
    setState(() {
      _all = (res['items'] as List).cast<Map<String, dynamic>>();
      _loaded = true;
    });
  }

  Future<void> _toggle(String code) async {
    setState(() {
      _favCodes.contains(code) ? _favCodes.remove(code) : _favCodes.add(code);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('tk_favorites', _favCodes.toList());
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    final sorted = [..._all]..sort((a, b) {
        final fa = _favCodes.contains(a['code']);
        final fb = _favCodes.contains(b['code']);
        if (fa != fb) return fa ? -1 : 1;
        return (a['name'] as String).compareTo(b['name'] as String);
      });
    return ListView.builder(
      itemCount: sorted.length,
      itemBuilder: (_, i) {
        final s = sorted[i];
        final fav = _favCodes.contains(s['code']);
        return ListTile(
          leading: IconButton(
            icon: Icon(fav ? Icons.star : Icons.star_border, color: Colors.amber),
            onPressed: () => _toggle(s['code'] as String),
          ),
          title: Text(s['name'] as String),
          subtitle: Text('${s['code']} • ${s['city']}'),
        );
      },
    );
  }
}
