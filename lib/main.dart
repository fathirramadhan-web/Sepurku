import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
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

  // Muat dataset GAPEKA 2026 ke core Rust FFI.
  try {
    final tk = TkCore.instance();
    final assetStr = await rootBundle.loadString('assets/intercity/intercity_v2.json');
    final dir = await getApplicationDocumentsDirectory();
    final tablePath = '${dir.path}/intercity_v2.json';
    final f = File(tablePath);
    if (!await f.exists() || await f.length() != assetStr.length) {
      await f.writeAsString(assetStr, flush: true);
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
    await SentryFlutter.init(
      (options) {
        options.dsn = dsn;
        options.tracesSampleRate = 0.2;
        options.sendDefaultPii = false;
      },
      appRunner: () => runApp(const SepurkuApp()),
    );
  } else {
    runApp(const SepurkuApp());
  }
}

class SepurkuApp extends StatelessWidget {
  const SepurkuApp({super.key});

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
