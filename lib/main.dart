import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/expenses/presentation/bloc/expense_bloc.dart';
import 'features/analytics/presentation/bloc/analytics_bloc.dart';
import 'features/theme/presentation/bloc/theme_bloc.dart';
import 'features/theme/presentation/bloc/theme_event.dart';
import 'features/theme/presentation/bloc/theme_state.dart';
import 'features/auth/presentation/bloc/auth_event.dart';

import 'features/auth/data/repositories/auth_repository.dart';
import 'features/expenses/data/repositories/expense_repository.dart';
import 'features/analytics/data/repositories/analytics_repository.dart';
import 'features/settings/presentation/bloc/currency_bloc.dart';
import 'features/settings/presentation/bloc/currency_event.dart';
import 'core/services/settings_service.dart';
import 'core/services/currency_conversion_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Google Admob
  MobileAds.instance.initialize();
  // MobileAds.instance.getRequestConfiguration();
  // final requestConfig = RequestConfiguration(
  //   testDeviceIds: ['D17D270D16D91299830C6496E2F01B36'], // replace with your device ID
  // );
  // MobileAds.instance.updateRequestConfiguration(requestConfig);

  // Option 1: If you updated firebase_auth to 5.3.1+
  // FirebaseAuth.instance.useAppLanguage();

  // Option 2: If keeping firebase_auth 4.15.3
  FirebaseAuth.instance.setLanguageCode('en');


  // Initialize Firebase App Check
  await FirebaseAppCheck.instance.activate(
    // For development/debug builds
    androidProvider: AndroidProvider.debug,
    appleProvider: AppleProvider.debug,

    // For production, change to:
    // androidProvider: AndroidProvider.playIntegrity,
    // appleProvider: AppleProvider.appAttest,
  );

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Make system bars transparent
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent, // Transparent status bar
    systemNavigationBarColor: Colors.transparent, // Transparent nav bar
    statusBarIconBrightness: Brightness.dark, // Light or dark icons based on background
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  // Initialize SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  
  // Initialize Currency Conversion Service
  await CurrencyConversionService.initialize();

  runApp(ExpenseTrackerApp(prefs: prefs));
}

class ExpenseTrackerApp extends StatefulWidget {
  final SharedPreferences prefs;

  const ExpenseTrackerApp({
    super.key,
    required this.prefs,
  });

  @override
  State<ExpenseTrackerApp> createState() => _ExpenseTrackerAppState();
}

class _ExpenseTrackerAppState extends State<ExpenseTrackerApp> {
  GoRouter? _router;

  Size _getDesignSize() {
    try {
      final window = WidgetsBinding.instance.platformDispatcher.views.first;
      final physicalSize = window.physicalSize;
      final devicePixelRatio = window.devicePixelRatio;
      final logicalSize = physicalSize / devicePixelRatio;

      if (logicalSize.shortestSide < 600) {
        debugPrint("📱 Using Mobile design size");
        return const Size(428, 926); // Mobile
      } else {
        debugPrint("💻 Using Tablet design size");
        return const Size(1024, 1366); // Tablet
      }
    } catch (e) {
      debugPrint("⚠️ Failed to detect device size, using default mobile design. Error: $e");
      return const Size(428, 926);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: _getDesignSize(),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MultiRepositoryProvider(
          providers: [
            RepositoryProvider<AuthRepository>(
              create: (context) => AuthRepository(),
            ),
            RepositoryProvider<ExpenseRepository>(
              create: (context) => ExpenseRepository(),
            ),
            RepositoryProvider<AnalyticsRepository>(
              create: (context) => AnalyticsRepository(),
            ),
            RepositoryProvider<SettingsService>(
              create: (context) => SettingsService(prefs: widget.prefs),
            ),
          ],
          child: MultiBlocProvider(
            providers: [
              BlocProvider<ThemeBloc>(
                create: (context) => ThemeBloc(prefs: widget.prefs)..add(ThemeInitialized()),
              ),
              BlocProvider<AuthBloc>(
                create: (context) => AuthBloc(
                  authRepository: context.read<AuthRepository>(),
                )..add(AuthCheckRequested()),
              ),
              BlocProvider<ExpenseBloc>(
                create: (context) => ExpenseBloc(
                  expenseRepository: context.read<ExpenseRepository>(),
                ),
              ),
              BlocProvider<AnalyticsBloc>(
                create: (context) => AnalyticsBloc(
                  analyticsRepository: context.read<AnalyticsRepository>(),
                ),
              ),
              BlocProvider<CurrencyBloc>(
                create: (context) => CurrencyBloc(
                  settingsService: context.read<SettingsService>(),
                )..add(CurrencyLoadRequested()),
              ),
            ],
            child: Builder(
              builder: (context) {
                // Initialize router only once with AuthBloc
                _router ??= AppRouter.createRouter(context.read<AuthBloc>());
                
                return BlocBuilder<ThemeBloc, ThemeState>(
                  builder: (context, themeState) {
                    return MaterialApp.router(
                      title: 'Transaction Tracker',
                      debugShowCheckedModeBanner: false,
                      theme: AppTheme.lightTheme,
                      darkTheme: AppTheme.darkTheme,
                      themeMode: themeState.isDarkMode ? ThemeMode.dark : ThemeMode.light,
                      routerConfig: _router!,
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}