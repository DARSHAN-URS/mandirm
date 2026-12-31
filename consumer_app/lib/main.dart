import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/constants/app_constants.dart';
import 'core/l10n/locale_service.dart';
import 'core/l10n/google_translate_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'presentation/auth/bloc/auth_bloc.dart';
import 'services/notifications/notification_service.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase (with fallback dev mode if keys are placeholders)
  await SupabaseService().initialize();

  // Initialize locale service (loads saved language preference)
  await LocaleService().initialize();
  await GoogleTranslateService().warmUp();

  // Initialize FCM & local notification tray channel (safe if google-services.json pending)
  await NotificationService().initialize();

  runApp(const ConsumerApp());
}

class ConsumerApp extends StatelessWidget {
  const ConsumerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => AuthBloc(),
      // ValueListenableBuilder ensures entire app rebuilds on language toggle
      child: ValueListenableBuilder<String>(
        valueListenable: LocaleService().locale,
        builder: (context, locale, _) {
          return MaterialApp.router(
            key: ValueKey('mandirm_app_$locale'),
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.light,
            routerConfig: AppRouter.router,
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final clampedScaler = mq.textScaler.clamp(
                minScaleFactor: 0.9,
                maxScaleFactor: 1.12,
              );
              return MediaQuery(
                data: mq.copyWith(textScaler: clampedScaler),
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    );
  }
}
