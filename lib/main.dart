import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'app/main_shell.dart';
import 'app/theme/sk_theme.dart';
import 'core/tk_core.dart';
import 'data/supabase_service.dart';
import 'features/auth/login_page.dart';
import 'features/onboarding/onboarding_page.dart';
import 'services/alarm_service.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Muat dataset GAPEKA 2026 ke core Rust FFI dengan perbandingan panjang byte eksak.
  try {
    final tk = TkCore.instance();
    final data = await rootBundle.load('assets/intercity/intercity_v2.json');
    final dir = await getApplicationDocumentsDirectory();
    final tablePath = '${dir.path}/intercity_v2.json';
    final f = File(tablePath);
    if (!await f.exists() || await f.length() != data.lengthInBytes) {
      await f.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    tk.call('load', {'path': tablePath});
  } catch (e) {
    debugPrint('GAPEKA load warning: $e');
  }

  await SupabaseService.instance.initialize();
  await AlarmService.instance.initialize();
  await AppState.instance.init();

  final dsn = SupabaseService.instance.config.sentryDsn;
  if (dsn.isNotEmpty && dsn.startsWith('https://')) {
    _installSentryReporter(dsn);
  }
  runApp(const SepurkuApp());
}

/// Reporter galat ringan ke endpoint Sentry HTTP tanpa SDK native/DEX besar.
void _installSentryReporter(String dsn) {
  final uri = Uri.tryParse(dsn);
  final segments = uri?.pathSegments.where((s) => s.isNotEmpty).toList() ?? const [];
  if (uri == null || uri.userInfo.isEmpty || segments.isEmpty) return;

  final key = uri.userInfo.split(':').first;
  final projectId = segments.last;
  final prefix = segments.length > 1
      ? '/${segments.sublist(0, segments.length - 1).join('/')}'
      : '';
  final endpoint = Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: '$prefix/api/$projectId/store/',
  );

  void send(Object err, StackTrace? stack) {
    unawaited(() async {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      try {
        final req = await client.postUrl(endpoint);
        req.headers.set('Content-Type', 'application/json');
        req.headers.set('X-Sentry-Auth', 'Sentry sentry_version=7, sentry_key=$key');
        req.write(jsonEncode({
          'platform': 'dart',
          'level': 'error',
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'message': err.toString(),
          if (stack != null) 'extra': {'stacktrace': stack.toString()},
        }));
        await req.close().timeout(const Duration(seconds: 4));
      } catch (_) {
      } finally {
        client.close(force: true);
      }
    }());
  }

  final prevFlutterError = FlutterError.onError;
  FlutterError.onError = (details) {
    prevFlutterError?.call(details);
    send(details.exception, details.stack);
  };

  final prevPlatformError = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (err, stack) {
    send(err, stack);
    return prevPlatformError?.call(err, stack) ?? false;
  };
}

class SepurkuApp extends StatefulWidget {
  const SepurkuApp({super.key});

  @override
  State<SepurkuApp> createState() => _SepurkuAppState();
}

class _SepurkuAppState extends State<SepurkuApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSub;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  @override
  void dispose() {
    _linkSub?.cancel();
    super.dispose();
  }

  Future<void> _initDeepLinks() async {
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) _handleDeepLink(initial);
      _linkSub = _appLinks.uriLinkStream.listen(_handleDeepLink, onError: (_) {});
    } catch (_) {
      // Platform test/desktop tanpa deep link plugin: abaikan.
    }
  }

  void _handleDeepLink(Uri uri) {
    if (uri.scheme != 'sepurku') return;
    final state = AppState.instance;
    final path = uri.path.toLowerCase();
    final host = uri.host.toLowerCase();
    final target = '$host$path';

    if (target.contains('schedule') || target.contains('jadwal')) {
      final st = uri.queryParameters['station']?.trim().toUpperCase();
      if (st != null && st.isNotEmpty) state.setScheduleStation(st);
      if (state.loggedIn && state.onboardingDone) state.setTab(1);
    } else if (target.contains('map') || target.contains('peta')) {
      if (state.loggedIn && state.onboardingDone) state.setTab(2);
    } else if (target.contains('explore') || target.contains('jelajahi')) {
      final st = uri.queryParameters['station']?.trim().toUpperCase();
      if (st != null && st.isNotEmpty) state.setExploreStation(st);
      if (state.loggedIn && state.onboardingDone) state.setTab(3);
    } else if (target.contains('forum')) {
      if (state.loggedIn && state.onboardingDone) state.setTab(4);
    } else if (target.contains('profile') || target.contains('profil')) {
      if (state.loggedIn && state.onboardingDone) state.setTab(5);
    }

    _messengerKey.currentState?.showSnackBar(
      SnackBar(content: Text('Tautan dibuka: $uri')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.instance;
    return AppStateScope(
      state: state,
      child: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          return MaterialApp(
            title: 'Sepurku',
            scaffoldMessengerKey: _messengerKey,
            debugShowCheckedModeBanner: false,
            themeMode: state.themeMode,
            theme: SkTheme.build(state.paletteId, Brightness.light),
            darkTheme: SkTheme.build(state.paletteId, Brightness.dark),
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(textScaler: TextScaler.linear(state.textScale)),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: !state.loggedIn
                ? const LoginPage()
                : (!state.onboardingDone ? const OnboardingPage() : const MainShell()),
          );
        },
      ),
    );
  }
}
