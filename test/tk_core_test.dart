import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sepurku/core/tk_core.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late TkCore tk;

  setUpAll(() {
    final dll = File('native/core/target/release/sepurku_core.dll');
    if (!dll.existsSync()) throw StateError('Jalankan `cargo build --release` dulu di native/core');
    tk = TkCore.instance(dll.absolute.path);
    final asset = File('assets/intercity/intercity_v2.json');
    if (!asset.existsSync()) throw StateError('assets/intercity/intercity_v2.json hilang');
    tk.call('load', {'path': asset.absolute.path});
  });

  test('stats sesuai data GAPEKA asli', () {
    final s = tk.call('stats', {});
    expect(s['version'], 2);
    expect(s['validFrom'], '2026-12-01');
    expect(s['stations'], 237);
    expect(s['services'], 175);
    expect(s['runs'], 279);
  });

  test('cari stasiun Gambir', () {
    final r = tk.call('searchStations', {'q': 'gambir', 'limit': 5});
    final codes = (r['items'] as List).map((x) => x['code']).toList();
    expect(codes, contains('GMR'));
  });

  test('rute GMR->BD punya jadwal nyata', () {
    final r = tk.call('searchRoutes', {'from': 'GMR', 'to': 'BD', 'limit': 10});
    final items = (r['items'] as List).cast<Map<String, dynamic>>();
    expect(items, isNotEmpty);
    final withSched = items.where((x) => x['scheduleAvailable'] == true).toList();
    expect(withSched, isNotEmpty);
    final first = withSched.first;
    expect(first['departure'], matches(r'^\d\d:\d\d$'));
    expect(first['arrival'], matches(r'^\d\d:\d\d$'));
  });

  test('stasiun terdekat Gambir = GMR', () {
    final r = tk.call('nearestStations', {'lat': -6.177, 'lon': 106.831, 'limit': 1});
    expect((r['items'] as List).first['code'], 'GMR');
  });

  test('error dioper ke Dart', () {
    expect(() => tk.call('operasi_takada', {}),
        throwsA(isA<TkCoreError>()));
  });
}
