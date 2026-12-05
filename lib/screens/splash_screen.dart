import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/points_provider.dart';
import '../utils/constants.dart';
import '../widgets/greensnap_logo.dart';
import 'login_screen.dart';
import 'main_shell_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
    _startNavigation();
  }

  Future<void> _startNavigation() async {
    await Future<void>.delayed(const Duration(milliseconds: 1900));
    if (!mounted) return;

    final authProvider = context.read<AuthProvider>();
    final pointsProvider = context.read<PointsProvider>();
    final hasSession = await authProvider.restoreSession();

    if (!mounted) return;

    if (hasSession) {
      await pointsProvider.loadForUser(
        authProvider.userKey,
        fallbackBalance: authProvider.currentUser?.pointsBalance,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShellScreen()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryColor =
        isDark ? AppColors.darkTextSecondary : AppColors.secondaryText;
    final bottomTint = isDark
        ? AppColors.darkSurface
        : AppColors.lightGreen.withValues(alpha: 0.65);

    return Scaffold(
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              const Spacer(flex: 2),
              ScaleTransition(
                scale: _scaleAnimation,
                child: Column(
                  children: [
                    const GreenSnapLogo(
                      iconSize: 82,
                      titleFontSize: 32,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppConstants.tagline,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Container(
                    width: double.infinity,
                    color: bottomTint,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
                    child: Image.asset(
                      isDark ? AppAssets.globeDark : AppAssets.globeLight,
                      height: 190,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
