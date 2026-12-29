import 'dart:async';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/local_data_store.dart';
import '../widgets/app_widgets.dart';
import 'login_screen.dart';
import 'main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> scaleAnimation;
  late Animation<double> fadeAnimation;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    scaleAnimation =
        CurvedAnimation(parent: controller, curve: Curves.easeOutBack);

    fadeAnimation = CurvedAnimation(parent: controller, curve: Curves.easeIn);

    controller.forward();
    startNavigation();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void startNavigation() async {
    await Future.delayed(const Duration(seconds: 3));

    LocalDataStore dataStore = LocalDataStore();
    String? username = await dataStore.getSavedUsername();

    if (!mounted) return;

    if (username != null) {
      Navigator.pushReplacement(
        context,
        appPageRoute(const MainScreen()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        appPageRoute(const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final reduceMotion = context.reduceMotion;

    final logo = Semantics(
      label: 'UPI App logo',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.28),
          ),
        ),
        child: const Icon(
          Icons.account_balance_wallet_rounded,
          size: 56,
          color: Colors.white,
        ),
      ),
    );

    return Scaffold(
      body: AnimatedGradientBackground(
        strong: true,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (reduceMotion)
                    logo
                  else
                    ScaleTransition(scale: scaleAnimation, child: logo),
                  const SizedBox(height: AppSpacing.lg),
                  FadeTransition(
                    opacity: reduceMotion
                        ? const AlwaysStoppedAnimation(1.0)
                        : fadeAnimation,
                    child: Column(
                      children: [
                        Text(
                          'UPI Demo',
                          style: textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Secure Digital Payments',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Semantics(
                    label: 'Loading application',
                    child: const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppFintechColors.tealBright,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
