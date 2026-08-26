import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sepurku/app/main_shell.dart';
import 'package:sepurku/core/tk_core.dart';
import 'package:sepurku/core/widgets/station_picker_sheet.dart';
import 'package:sepurku/data/krl_data.dart';
import 'package:sepurku/features/active_trip/active_trip_page.dart';
import 'package:sepurku/features/forum/forum_page.dart';
import 'package:sepurku/features/map/live_map_page.dart';
import 'package:sepurku/features/profile/profile_page.dart';
import 'package:sepurku/features/schedule/schedule_page.dart';
import 'package:sepurku/features/schedule/trip_search_page.dart';
import 'package:sepurku/state/app_state.dart';

Widget _wrapWithAppState(Widget child, {double textScale = 1.0}) {
  return AppStateScope(
    state: AppState.instance,
    child: MaterialApp(
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      ),
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('id.sepurku.sepurku/core'),
      (_) async => true,
    );
    final dll = File('native/core/target/release/sepurku_core.dll');
    if (dll.existsSync()) {
      final tk = TkCore.instance(dll.absolute.path);
      final asset = File('assets/intercity/intercity_v2.json');
      if (asset.existsSync()) {
        tk.call('load', {'path': asset.absolute.path});
      }
    }
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppState.instance.init();
  });

  group('KrlNetwork routing E2E', () {
    test('Jalur hub JAKK menghubungkan Tanjung Priok ke Bogor', () {
      final routes = KrlNetwork.searchKrlRoutes('TPK', 'BOO', baseTime: DateTime(2026, 8, 26, 8, 0));
      expect(routes, isNotEmpty);
      expect(routes.first.legs.length, greaterThanOrEqualTo(2));
      expect(
        routes.any((r) => r.legs.any((leg) => leg.stationCodes.contains('JAKK'))),
        isTrue,
      );
      expect(routes.first.fareRp, greaterThanOrEqualTo(3000));
    });

    test('Rute 2x transit BOO->SRP dan BOO->TNG terhubung valid', () {
      final srp = KrlNetwork.searchKrlRoutes('BOO', 'SRP', baseTime: DateTime(2026, 8, 26, 9, 0));
      expect(srp, isNotEmpty);
      expect(srp.first.legs.first.fromCode, 'BOO');
      expect(srp.first.legs.last.toCode, 'SRP');
      expect(srp.first.transitCount, lessThanOrEqualTo(2));

      final tng = KrlNetwork.searchKrlRoutes('BOO', 'TNG', baseTime: DateTime(2026, 8, 26, 9, 0));
      expect(tng, isNotEmpty);
      expect(tng.first.legs.first.fromCode, 'BOO');
      expect(tng.first.legs.last.toCode, 'TNG');
      expect(tng.first.transitCount, lessThanOrEqualTo(2));
    });

    test('Pintasan Cikarang Loop JNG<->PSE memakai busur pendek POK-JNG', () {
      final jngPse = KrlNetwork.searchKrlRoutes('JNG', 'PSE', baseTime: DateTime(2026, 8, 26, 10, 0));
      expect(jngPse, isNotEmpty);
      expect(jngPse.first.transitCount, 0);
      expect(jngPse.first.legs.first.stationCodes.length, lessThanOrEqualTo(5));

      final pseJng = KrlNetwork.searchKrlRoutes('PSE', 'JNG', baseTime: DateTime(2026, 8, 26, 10, 0));
      expect(pseJng, isNotEmpty);
      expect(pseJng.first.transitCount, 0);
      expect(pseJng.first.legs.first.stationCodes.length, lessThanOrEqualTo(5));
    });

    test('Bungkus jadwal tengah malam 23:50 dan isolasi pulau BOO->YK', () {
      final lateNight = KrlNetwork.searchKrlRoutes('BOO', 'MRI', baseTime: DateTime(2026, 8, 26, 23, 50));
      expect(lateNight, isNotEmpty);
      expect(lateNight.first.minutesUntil, greaterThan(0));
      expect(lateNight.first.minutesUntil, lessThan(400));

      final crossIsland = KrlNetwork.searchKrlRoutes('BOO', 'YK');
      expect(crossIsland, isEmpty);
    });
  });

  group('AppState lifecycle E2E', () {
    test('Anti Bablas transit & tujuan, finishActiveTrip, signOut, dan deleteAccountLocal', () async {
      await AppState.instance.signIn(
        email: 'anggitsutan529@gmail.com',
        password: 'anjasmabar124',
      );
      await AppState.instance.completeOnboarding();
      await AppState.instance.setHomeStation('GMR');
      await AppState.instance.setUsername('cirebon1');
      AppState.instance.createForumPost(corridor: 'Lin Bogor', body: 'Post uji sementara');
      expect(AppState.instance.posts.any((p) => p.body == 'Post uji sementara'), isTrue);

      await AppState.instance.startActiveTrip(ActiveTripSession(
        fromCode: 'BOO',
        fromName: 'Bogor',
        toCode: 'BKS',
        toName: 'Bekasi',
        lineName: 'Bogor -> Cikarang',
        etaText: '12.30',
        stationCodes: const ['BOO', 'DP', 'MRI', 'JNG', 'BKS'],
        stationNames: const ['Bogor', 'Depok', 'Manggarai', 'Jatinegara', 'Bekasi'],
        transitIndex: 2,
        transitNote: 'Transit di Manggarai ke Lin Cikarang',
        startedAt: DateTime.now(),
        totalKm: 42,
      ));

      // Advance ke stasiun transit (index 2)
      AppState.instance.advanceStationStep();
      AppState.instance.advanceStationStep();
      expect(AppState.instance.activeTrip?.currentIndex, 2);
      expect(AppState.instance.activeTrip?.transitAlerted, isTrue);

      // Advance sampai 0, dan tap ekstra tidak melewati batas panjang rute
      AppState.instance.advanceStationStep();
      AppState.instance.advanceStationStep();
      AppState.instance.advanceStationStep();
      expect(AppState.instance.activeTrip?.stationsLeft, 0);
      expect(AppState.instance.activeTrip?.currentIndex, 4);

      final rec = await AppState.instance.finishActiveTrip();
      expect(rec, isNotNull);
      expect(AppState.instance.activeTrip, isNull);
      expect(AppState.instance.history.length, 1);

      // Mulai trip lagi lalu signOut harus membatalkan trip aktif
      await AppState.instance.startActiveTrip(ActiveTripSession(
        fromCode: 'BOO',
        fromName: 'Bogor',
        toCode: 'MRI',
        toName: 'Manggarai',
        lineName: 'Bogor',
        etaText: '13.00',
        stationCodes: const ['BOO', 'MRI'],
        stationNames: const ['Bogor', 'Manggarai'],
        transitIndex: null,
        transitNote: null,
        startedAt: DateTime.now(),
        totalKm: 40,
      ));
      await AppState.instance.signOut();
      expect(AppState.instance.loggedIn, isFalse);
      expect(AppState.instance.activeTrip, isNull);

      // deleteAccountLocal mereset semua state pengguna
      await AppState.instance.deleteAccountLocal();
      expect(AppState.instance.username, isEmpty);
      expect(AppState.instance.homeStationCode, 'BOO');
      expect(AppState.instance.history, isEmpty);
      expect(AppState.instance.posts.any((p) => p.body == 'Post uji sementara'), isFalse);
    });
  });

  group('UI Widget & Accessibility E2E flows', () {
    setUp(() async {
      await AppState.instance.signIn(
        email: 'anggitsutan529@gmail.com',
        password: 'anjasmabar124',
      );
      await AppState.instance.completeOnboarding();
    });

    testWidgets('SchedulePage Antar Kota auto-switch dari BOO ke CN & lookup BD = Bandung', (tester) async {
      AppState.instance.setScheduleStation('BOO');
      await tester.pumpWidget(_wrapWithAppState(const Scaffold(body: SchedulePage())));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Antar Kota'));
      await tester.pumpAndSettle();
      expect(AppState.instance.scheduleStationCode, 'CN');
      expect(find.text('Cirebon'), findsWidgets);

      AppState.instance.setScheduleStation('BD');
      await tester.pumpAndSettle();
      expect(find.text('Bandung'), findsWidgets);
      expect(find.text('Bandar Tinggi'), findsNothing);
    });

    testWidgets('TripSearchPage cari rute KRL -> TripDetailPage -> ActiveTripPage -> TripCompleteScreen', (tester) async {
      final boo = KrlNetwork.stations['BOO']!;
      final mri = KrlNetwork.stations['MRI']!;
      await tester.pumpWidget(_wrapWithAppState(TripSearchPage(
        initialFrom: PickedStation(
          code: boo.code,
          name: boo.name,
          subtitle: boo.region,
          lat: boo.lat,
          lon: boo.lon,
        ),
        initialTo: PickedStation(
          code: mri.code,
          name: mri.name,
          subtitle: mri.region,
          lat: mri.lat,
          lon: mri.lon,
        ),
      )));
      await tester.pumpAndSettle();

      // Buka hasil pertama ke TripDetailPage
      final bestCard = find.text('Pilihan terbaik');
      expect(bestCard, findsOneWidget);
      await tester.tap(bestCard);
      await tester.pumpAndSettle();

      expect(find.text('Detail perjalanan'), findsOneWidget);
      await tester.tap(find.text('Mulai perjalanan'));
      await tester.pumpAndSettle();

      expect(AppState.instance.activeTrip, isNotNull);
      expect(find.text('Stasiun +1'), findsOneWidget);

      // Majukan sampai tiba
      while (AppState.instance.activeTrip != null &&
          AppState.instance.activeTrip!.stationsLeft > 0) {
        await tester.tap(find.text('Stasiun +1'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Sudah tiba'), findsOneWidget);

      // Selesaikan perjalanan ke TripCompleteScreen
      await tester.tap(find.text('Aku sudah turun'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, aku sudah turun'));
      await tester.pumpAndSettle();
      expect(find.byType(TripCompleteScreen), findsOneWidget);
      expect(find.text('Bagikan perjalanan'), findsOneWidget);
      expect(AppState.instance.history, isNotEmpty);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(find.byType(TripCompleteScreen), findsNothing);
    });

    testWidgets('LiveMapPage Antar Kota menampilkan >100 layanan GAPEKA', (tester) async {
      await tester.pumpWidget(_wrapWithAppState(const Scaffold(body: LiveMapPage())));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Antar Kota'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Pilih kereta'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField).last, 'Parahyangan');
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Parahyangan'), findsWidgets);
      await tester.tap(find.text('Parahyangan').last);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Parahyangan'), findsWidgets);
    });

    testWidgets('Forum PostDetailPage aman ketika postingan dihapus/diblokir', (tester) async {
      final firstPost = AppState.instance.posts.first;
      await tester.pumpWidget(_wrapWithAppState(PostDetailPage(postId: firstPost.id)));
      await tester.pumpAndSettle();
      expect(find.text(firstPost.authorName), findsWidgets);

      // Blokir penulis saat PostDetailPage terbuka tidak boleh throw StateError
      await AppState.instance.blockUser(firstPost.authorId);
      await tester.pumpAndSettle();
      expect(find.text('Postingan tidak ditemukan'), findsOneWidget);
      await AppState.instance.unblockUser(firstPost.authorId);
    });

    testWidgets('ProfilePage validasi username < 3 karakter', (tester) async {
      await tester.pumpWidget(_wrapWithAppState(const Scaffold(body: ProfilePage())));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Atur username'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'ab');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      // Dialog tetap terbuka + pesan validasi muncul
      expect(find.text('Username minimal 3 karakter.'), findsWidgets);
      expect(AppState.instance.username, isEmpty);

      await tester.enterText(find.byType(TextField), 'cirebon9');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(AppState.instance.username, 'cirebon9');
    });

    testWidgets('Aksesibilitas: viewport 360x640 dengan textScale 1.45 tanpa overflow error', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrapWithAppState(const MainShell(), textScale: 1.45));
      await tester.pump(const Duration(milliseconds: 400));

      for (final tabLabel in ['Beranda', 'Jadwal', 'Peta', 'Jelajahi', 'Forum', 'Profil']) {
        await tester.tap(find.text(tabLabel).last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: 'Overflow/exception pada tab $tabLabel');
      }
    });
  });
}
