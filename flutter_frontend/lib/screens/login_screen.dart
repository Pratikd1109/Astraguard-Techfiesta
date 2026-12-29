import 'dart:convert';
import 'package:flutter/material.dart';

import '../api_client.dart';
import '../models/login_request.dart';
import '../models/login_response.dart';
import '../theme/app_theme.dart';
import '../utils/secure_pref_manager.dart';
import '../widgets/app_widgets.dart';
import 'main_screen.dart';
import 'set_pin_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoginEnabled = false;
  bool isLoading = false;
  bool obscurePassword = true;

  @override
  void initState() {
    super.initState();
    usernameController.addListener(checkFields);
    passwordController.addListener(checkFields);
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void checkFields() {
    final enabled = usernameController.text.trim().isNotEmpty &&
        passwordController.text.trim().isNotEmpty;
    if (enabled != isLoginEnabled) {
      setState(() {
        isLoginEnabled = enabled;
      });
    }
  }

  Future<void> performLogin() async {
    setState(() => isLoading = true);
    try {
      String username = usernameController.text.trim();
      String password = passwordController.text.trim();

      // TEMPORARY DEMO CREDENTIALS FOR UI TESTING (revert before release)
      if (username == 'demo@mockupi' && password == 'password123') {
        await SecurePrefManager().saveToken('demo-token');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Demo Login Successful')),
        );
        Navigator.pushReplacement(
          context,
          appPageRoute(const MainScreen()),
        );
        return;
      }

      LoginRequest request = LoginRequest(upiId: username, password: password);
      final response = await ApiClient.post('/auth/login', request.toJson());

      if (!mounted) return;

      if (response.statusCode == 200) {
        LoginResponse loginData =
            LoginResponse.fromJson(jsonDecode(response.body));

        String token = loginData.token;
        SecurePrefManager prefManager = SecurePrefManager();
        await prefManager.saveToken(token);

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login Successful')),
        );

        Navigator.pushReplacement(
          context,
          appPageRoute(const SetPinScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login Failed')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Scaffold(
      body: AnimatedGradientBackground(
        strong: true,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppStaggeredEntrance(
                      delayMs: 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: AppRadius.input,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              size: 28,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Welcome back',
                            style: textTheme.headlineMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            'Sign in with your UPI ID to continue',
                            style: textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppStaggeredEntrance(
                      delayMs: 90,
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              controller: usernameController,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'UPI ID',
                                hintText: 'name@mockupi',
                                prefixIcon: Icon(Icons.alternate_email_rounded),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextField(
                              controller: passwordController,
                              obscureText: obscurePassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) {
                                if (isLoginEnabled && !isLoading) performLogin();
                              },
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon:
                                    const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  tooltip: obscurePassword
                                      ? 'Show password'
                                      : 'Hide password',
                                  onPressed: () {
                                    setState(() {
                                      obscurePassword = !obscurePassword;
                                    });
                                  },
                                  icon: Icon(
                                    obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppPrimaryButton(
                              label: 'Login',
                              isLoading: isLoading,
                              onPressed: isLoginEnabled ? performLogin : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppStaggeredEntrance(
                      delayMs: 160,
                      child: Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              appPageRoute(const SignupScreen()),
                            );
                          },
                          child: Text(
                            'Create a new account',
                            style: textTheme.labelLarge?.copyWith(
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
