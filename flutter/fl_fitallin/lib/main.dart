import 'package:fl_fitallin/providers/diet_provider.dart';
import 'package:fl_fitallin/providers/goals_provider.dart';
import 'package:fl_fitallin/providers/stats_provider.dart';
import 'package:fl_fitallin/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';

// Schermate
import 'screens/onboarding_screen.dart';
import 'screens/home_screen.dart';

// Provider
import 'providers/profile_provider.dart';
import 'providers/records_provider.dart';
import '../../providers/giorno_provider.dart';
import '../../providers/contatore_provider.dart';
import '../../providers/pasto_provider.dart';

Future<void> main() async {
  // Assicura che i servizi del framework (inclusi i binding dei widget) siano inizializzati
  WidgetsFlutterBinding.ensureInitialized();

  // Imposta l'orientamento (-> SOLO verticale)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await initializeDateFormatting('it_IT', null);

  // Controlla se l'onboarding è stato completato
  final prefs = await SharedPreferences.getInstance();
  final bool hasCompletedOnboarding = prefs.getBool('hasCompletedOnboarding') ?? false;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProfileProvider()..loadProfile()),
        ChangeNotifierProvider(create: (_) => RecordsProvider()..loadRecords()),
        ChangeNotifierProxyProvider2<ProfileProvider, RecordsProvider, StatsProvider>(
          create: (_) => StatsProvider(),
          update: (_, profile, records, stats) {
            stats ??= StatsProvider();
            stats.bind(profile: profile, records: records);
            return stats;
          }
        ),
        ChangeNotifierProvider(create: (_) => DietProvider()),
        ChangeNotifierProxyProvider2<ProfileProvider, StatsProvider, GoalsProvider>(create: (_) => GoalsProvider(), update: (_, profile, stats, goals) {
          goals ??= GoalsProvider();
          goals.loadGoals(profile, stats);
          return goals;
        }),
        ChangeNotifierProvider(create: (_) => GiornoProvider()),
        ChangeNotifierProvider(create: (_) => PastoProvider()),
        ChangeNotifierProvider(create: (_) => ContatoreProvider()),
      ],
      child: FitAllInApp(startWithOnboarding: !hasCompletedOnboarding),
    ),
  );
}

class FitAllInApp extends StatelessWidget {
  final bool startWithOnboarding;
  const FitAllInApp({super.key, required this.startWithOnboarding});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FitAllIn',
      builder: (context, child) {
        return ResponsiveBreakpoints.builder(
          child: BouncingScrollWrapper.builder(context, child!),
          breakpoints: const [
            Breakpoint(start: 0, end: 360, name: MOBILE),
            Breakpoint(start: 361, end: 800, name: TABLET),
            Breakpoint(start: 801, end: 1200, name: DESKTOP),
            Breakpoint(start: 1201, end: double.infinity, name: '4K'),
          ],
        );
      },
      theme: ThemeData(
        primaryColor: const Color(0xFFFFF313),
        scaffoldBackgroundColor: const Color(0xFF1F1E1B),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFF313),
          foregroundColor: Color(0xFF1F1E1B),
          centerTitle: true,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF1F1E1B),
          selectedItemColor: Color(0xFFFFF313),
          unselectedItemColor: Color(0xFF737265),
          type: BottomNavigationBarType.fixed,
        ),
        cardTheme: CardThemeData(
          color: Colors.grey.shade900,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        iconTheme: const IconThemeData(
          color: Color(0xFFFFF313),
          size: 22,
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Color(0xFFF5F1D0)),
          titleMedium: TextStyle(color: Color(0xFFF5F1D0), fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(color: Color(0xFFF5F1D0)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF2A2925),
          labelStyle: const TextStyle(color: Color(0xFFF5F1D0)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFFFF313)),
          ),
          focusedBorder: const OutlineInputBorder(
            borderSide: BorderSide(color: Color(0xFFFFF313), width: 2),
          ),
        ),
      ),

      // Splash è la prima schermata di "presentazione", poi naviga automaticamente
      initialRoute: SplashScreen.routeName,
      routes: {
        SplashScreen.routeName: (_) => const SplashScreen(),
        OnboardingScreen.routeName: (_) => const OnboardingScreen(),
        HomeScreen.routeName: (_) => const HomeScreen(),
      },

      locale: const Locale('it', 'IT'),
      supportedLocales: const [Locale('it', 'IT'),],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}

