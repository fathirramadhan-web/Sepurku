import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sepurku/core/tk_core.dart';
import 'package:sepurku/data/intercity_helper.dart';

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

  test('rute CN->PWT punya jadwal nyata (Sawunggalih/Taksaka)', () {
    final r = tk.call('searchRoutes', {'from': 'CN', 'to': 'PWT', 'limit': 60});
    final items = (r['items'] as List).cast<Map<String, dynamic>>();
    expect(items, isNotEmpty);
    final withSched = items.where((x) => x['scheduleAvailable'] == true).toList();
    expect(withSched.length, greaterThanOrEqualTo(5));
    for (final item in withSched) {
      expect(item['departure'], matches(r'^\d\d:\d\d$'));
      expect(item['arrival'], matches(r'^\d\d:\d\d$'));
    }

    // Jika berangkat pukul 05:40 (340 menit), kereta jam 00:xx tidak boleh muncul di paling atas.
    final atMorning = tk.call('searchRoutes', {
      'from': 'CN',
      'to': 'PWT',
      'limit': 60,
      'fromMinuteOfDay': 340,
    });
    final morningItems = (atMorning['items'] as List).cast<Map<String, dynamic>>();
    expect(morningItems, isNotEmpty);
    expect(morningItems.first['isNextDay'], isFalse);
    expect(morningItems.first['depMin'] as int, greaterThanOrEqualTo(340));
  });

  test('stasiun terdekat Gambir = GMR', () {
    final r = tk.call('nearestStations', {'lat': -6.177, 'lon': 106.831, 'limit': 1});
    expect((r['items'] as List).first['code'], 'GMR');
  });

  test('error dioper ke Dart', () {
    expect(() => tk.call('operasi_takada', {}),
        throwsA(isA<TkCoreError>()));
  });

  test('stationInfo membedakan kode stasiun tabrakan dengan benar', () {
    final expected = {
      'BD': 'Bandung',
      'JR': 'Jember',
      'BB': 'Brebes',
      'MA': 'Maos',
      'SB': 'Surabaya Kota',
      'SK': 'Solo Jebres',
      'KT': 'Klaten',
    };
    for (final entry in expected.entries) {
      final info = tk.call('stationInfo', {'code': entry.key});
      expect(info['code'], entry.key);
      expect(info['name'], entry.value);
    }
    expect(() => tk.call('stationInfo', {'code': 'ZZZ'}), throwsA(isA<TkCoreError>()));
  });

  test('searchStations memprioritaskan kode persis di peringkat pertama', () {
    final res = tk.call('searchStations', {'q': 'bd', 'limit': 5});
    final items = (res['items'] as List).cast<Map<String, dynamic>>();
    expect(items, isNotEmpty);
    expect(items.first['code'], 'BD');
    expect(items.first['name'], 'Bandung');
  });

  test('listServices mengembalikan >100 layanan unik termasuk Sumatra & filter region', () {
    final all = tk.call('listServices', {'limit': 300});
    final items = (all['items'] as List).cast<Map<String, dynamic>>();
    expect(items.length, greaterThan(100));
    expect(items.any((s) => s['id'] == 'sribilah'), isTrue);
    expect(items.any((s) => s['id'] == 'g26-parahyangan'), isTrue);

    final sumatra = tk.call('listServices', {'region': 'sumatra', 'limit': 50});
    final sItems = (sumatra['items'] as List).cast<Map<String, dynamic>>();
    expect(sItems, isNotEmpty);
    expect(sItems.every((s) => s['region'] == 'sumatra'), isTrue);
  });

  test('UTF-8 FFI decode menjaga karakter non-ASCII panah (→) di serviceDetail', () {
    final detail = tk.call('serviceDetail', {'id': 'sribilah'});
    final issues = (detail['issues'] as List).cast<String>();
    expect(issues, isNotEmpty);
    expect(issues.first, contains('→'));
    expect(issues.first, contains('Medan→Bandar Khalipah'));
  });

  test('departures dini hari (00:30) dan malam (22:00) terurut waitMin menaik', () {
    final night = tk.call('departures', {'station': 'CN', 'fromMinuteOfDay': 30, 'limit': 20});
    final nItems = (night['items'] as List).cast<Map<String, dynamic>>();
    expect(nItems, isNotEmpty);
    for (var i = 1; i < nItems.length; i++) {
      expect(nItems[i]['waitMin'] as int, greaterThanOrEqualTo(nItems[i - 1]['waitMin'] as int));
    }

    final late = tk.call('departures', {'station': 'CN', 'fromMinuteOfDay': 1320, 'limit': 20});
    final lItems = (late['items'] as List).cast<Map<String, dynamic>>();
    expect(lItems, isNotEmpty);
    expect(lItems.first['waitMin'] as int, lessThan(1440));
  });

  test('trainPosition perjalanan lintas tengah malam aktif pada 01:30', () {
    final pos = tk.call('trainPosition', {'id': 'g26-anggrek', 'minuteOfDay': 90});
    expect(pos['state'], 'berjalan');
    expect(pos['position']['lat'], isA<num>());
    expect(pos['position']['lon'], isA<num>());
  });

  test('planTrip mengembalikan rute langsung maupun sambungan', () {
    final direct = tk.call('planTrip', {'from': 'GMR', 'to': 'BD', 'afterMinuteOfDay': 300});
    expect(direct['type'], 'langsung');
    expect((direct['items'] as List), isNotEmpty);

    final transfer = tk.call('planTrip', {'from': 'BD', 'to': 'ML', 'afterMinuteOfDay': 300});
    expect((transfer['items'] as List), isNotEmpty);
  });

  test('resolveIntercityRoute akurat per arah GMR<->BD', () {
    final fwd = resolveIntercityRoute(
      serviceId: 'g26-pangandaran',
      runId: '128',
      fromCode: 'GMR',
      toCode: 'BD',
    );
    expect(fwd, isNotNull);
    expect(fwd!.stationCodes.first, 'GMR');
    expect(fwd.stationCodes.last, 'BD');
    expect(fwd.stationNames.first, 'Gambir');
    expect(fwd.stationNames.last, 'Bandung');

    final rev = resolveIntercityRoute(
      serviceId: 'g26-pangandaran',
      runId: '127',
      fromCode: 'BD',
      toCode: 'GMR',
    );
    expect(rev, isNotNull);
    expect(rev!.stationCodes.first, 'BD');
    expect(rev.stationCodes.last, 'GMR');
  });
}
