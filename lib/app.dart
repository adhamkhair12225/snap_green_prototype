import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/points_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/splash_screen.dart';
import 'services/auth_service.dart';
import 'services/points_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';
import 'utils/constants.dart';

class GreenSnapApp extends StatelessWidget {
  final StorageService storageService;
  final AuthService? authService;
  final PointsService? pointsService;

  const GreenSnapApp({
    super.key,
    required this.storageService,
    this.authService,
    this.pointsService,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedAuthService =
        authService ?? FirebaseAuthService(storageService);
    final resolvedPointsService =
        pointsService ?? LocalProfilePointsService(storageService);

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(storageService)..loadThemeMode(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsProvider(storageService)..loadSettings(),
        ),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(resolvedAuthService),
        ),
        ChangeNotifierProvider(
          create: (_) => PointsProvider(resolvedPointsService),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
