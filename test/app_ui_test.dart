import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sepurku/app/theme/sk_theme.dart';
import 'package:sepurku/data/krl_data.dart';
import 'package:sepurku/main.dart';
import 'package:sepurku/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppState.instance.init();
  });

  test('KrlNetwork mencari rute langsung dan transit + tarif resmi', () {
    // Hanya stasiun KRL listrik asli (Jabodetabek & Yogyakarta-Solo-Palur), bukan non-KRL.
    for (final nonKrl in ['CN', 'PWK', 'MER', 'BD', 'SB', 'SMC', 'KTA']) {
      expect(KrlNetwork.stations.containsKey(nonKrl), isFalse);
    }
    for (final krlSt in ['BOO', 'CLT', 'DP', 'UI', 'MRI', 'SUD', 'BKS', 'SRP', 'YK', 'SLO', 'PL']) {
      expect(KrlNetwork.stations.containsKey(krlSt), isTrue);
    }

    final direct = KrlNetwork.searchKrlRoutes('BOO', 'SUD');
    expect(direct, isNotEmpty);
    expect(direct.first.fareRp, greaterThanOrEqualTo(3000));

    final transit = KrlNetwork.searchKrlRoutes('BOO', 'BKS');
    expect(transit, isNotEmpty);
    expect(transit.any((r) => r.transitCount == 1), isTrue);

    // Dini hari (02:00) harus menunggu kereta pertama >= 04:00, bukan berangkat 5 menit lagi.
    final nightSearch = KrlNetwork.searchKrlRoutes('BOO', 'MRI', baseTime: DateTime(2026, 11, 28, 2, 0));
    expect(nightSearch, isNotEmpty);
    expect(nightSearch.first.minutesUntil, greaterThanOrEqualTo(120));
  });

  test('Alur Daftar wajib verifikasi OTP 6 digit & Anti Bablas memicu pengingat', () async {
    final regErr = await AppState.instance.signUp(
      fullName: 'Penumpang Cirebon',
      email: 'cirebon@sepurku.id',
      password: 'password123',
    );
    expect(regErr, isNull);
    expect(AppState.instance.loggedIn, isFalse);
    expect(AppState.instance.pendingVerifyEmail, 'cirebon@sepurku.id');

    final badOtp = await AppState.instance.verifyEmailOtp('123');
    expect(badOtp, isNotNull);

    final okOtp = await AppState.instance.verifyEmailOtp('123456');
    expect(okOtp, isNull);
    expect(AppState.instance.loggedIn, isTrue);
    expect(AppState.instance.pendingVerifyEmail, isNull);

    await AppState.instance.startActiveTrip(ActiveTripSession(
      fromCode: 'BOO',
      fromName: 'Bogor',
      toCode: 'GDD',
      toName: 'Gondangdia',
      lineName: 'Bogor / Nambo',
      etaText: '12.00',
      stationCodes: const ['BOO', 'CLT', 'BJD', 'CTA', 'DP', 'GDD'],
      stationNames: const ['Bogor', 'Cilebut', 'Bojonggede', 'Citayam', 'Depok', 'Gondangdia'],
      transitIndex: null,
      transitNote: null,
      startedAt: DateTime.now(),
      totalKm: 35,
    ));

    // Majukan bertahap sampai sisa 3 -> 2 -> 1 -> 0 stasiun
    AppState.instance.advanceStationStep();
    AppState.instance.advanceStationStep();
    expect(AppState.instance.activeTrip?.stationsLeft, 3);
    expect(AppState.instance.activeTrip?.alertedThresholds, contains(3));

    AppState.instance.advanceStationStep();
    expect(AppState.instance.activeTrip?.stationsLeft, 2);
    expect(AppState.instance.activeTrip?.alertedThresholds, containsAll([3, 2]));

    AppState.instance.advanceStationStep();
    expect(AppState.instance.activeTrip?.stationsLeft, 1);
    AppState.instance.advanceStationStep();
    expect(AppState.instance.activeTrip?.stationsLeft, 0);
    expect(AppState.instance.activeTrip?.alertedThresholds, containsAll([3, 2, 1, 0]));
    await AppState.instance.cancelActiveTrip();
  });

  testWidgets('SepurkuApp merender Login (+OTP), Onboarding, MainShell & ganti palet', (tester) async {
    await tester.pumpWidget(const SepurkuApp());
    await tester.pumpAndSettle();

    expect(find.text('Sepurku'), findsWidgets);
    expect(find.text('Masuk'), findsWidgets);

    final err = await AppState.instance.signIn(
      email: 'anggitsutan529@gmail.com',
      password: 'anjasmabar124',
    );
    expect(err, isNull);
    await tester.pumpAndSettle();
    expect(find.text('Teman perjalanan sepur setiap hari'), findsOneWidget);
    expect(find.text('Mulai'), findsOneWidget);

    await AppState.instance.completeOnboarding();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    for (final label in ['Beranda', 'Jadwal', 'Peta', 'Jelajahi', 'Forum', 'Profil']) {
      expect(find.text(label), findsWidgets);
    }

    await AppState.instance.setPalette(SkPaletteId.cirebon);
    await AppState.instance.setThemeMode(ThemeMode.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(AppState.instance.paletteId, SkPaletteId.cirebon);
    expect(AppState.instance.themeMode, ThemeMode.dark);
  });
}
