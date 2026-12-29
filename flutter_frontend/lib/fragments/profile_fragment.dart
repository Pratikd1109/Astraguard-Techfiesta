import 'dart:convert';
import 'package:flutter/material.dart';

import '../api_client.dart';
import '../models/profile_response.dart';
import '../screens/login_screen.dart';
import '../screens/secret_developer_screen.dart';
import '../screens/set_pin_screen.dart';
import '../theme/app_theme.dart';
import '../utils/secure_pref_manager.dart';
import '../widgets/app_widgets.dart';

class ProfileFragment extends StatefulWidget {
  const ProfileFragment({super.key});

  @override
  State<ProfileFragment> createState() => _ProfileFragmentState();
}

class _ProfileFragmentState extends State<ProfileFragment> {
  final SecurePrefManager prefManager = SecurePrefManager();

  String username = '';
  String phone = '';
  String upiId = '';

  bool developerMode = false;
  bool nightMode = false;

  int tapCount = 0;
  int requiredTaps = 7;
  int resetTime = 1000;
  int lastTapTime = 0;

  @override
  void initState() {
    super.initState();
    loadPreferences();
    fetchProfileData();
  }

  void loadPreferences() async {
    developerMode = await prefManager.isDeveloperModeEnabled();
    nightMode = await prefManager.isNightModeEnabled();

    if (!mounted) return;
    setState(() {});
  }

  Future<void> fetchProfileData() async {
    try {
      final response = await ApiClient.get('/profile');
      if (!mounted) return;

      if (response.statusCode == 200) {
        ProfileResponse profile =
            ProfileResponse.fromJson(jsonDecode(response.body));

        setState(() {
          username = profile.name.isNotEmpty ? profile.name : 'N/A';
          phone = profile.mobile.isNotEmpty ? profile.mobile : 'N/A';
          upiId = profile.upiId.isNotEmpty ? profile.upiId : 'N/A';
        });
      }
    } catch (_) {
      // Keep current values if profile fetch fails
    }
  }

  void performLogout() async {
    await prefManager.clearData();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      appPageRoute(const LoginScreen()),
      (route) => false,
    );
  }

  void handleSecretTap() async {
    int currentTime = DateTime.now().millisecondsSinceEpoch;

    if (currentTime - lastTapTime < resetTime) {
      tapCount++;

      if (tapCount == requiredTaps) {
        await prefManager.setDeveloperMode(true);

        if (!mounted) return;

        setState(() {
          developerMode = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Developer mode unlocked')),
        );

        Navigator.push(
          context,
          appPageRoute(const SecretDeveloperScreen()),
        );

        tapCount = 0;
      }
    } else {
      tapCount = 1;
    }

    lastTapTime = currentTime;
  }

  void toggleDeveloperMode(bool value) async {
    await prefManager.setDeveloperMode(value);
    if (!mounted) return;
    setState(() {
      developerMode = value;
    });
  }

  void toggleNightMode(bool value) async {
    await prefManager.setNightMode(value);
    if (!mounted) return;
    setState(() {
      nightMode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
      ),
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              AppStaggeredEntrance(
                delayMs: 0,
                child: GestureDetector(
                  onTap: handleSecretTap,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      gradient: AppFintechColors.heroGradient,
                      borderRadius: AppRadius.card,
                      boxShadow: AppFintechColors.softShadow(context),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.18),
                          child: Text(
                            initial,
                            style: textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                username.isEmpty ? 'User Profile' : username,
                                style: textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              Text(
                                upiId.isEmpty ? 'UPI ID unavailable' : upiId,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.85),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(title: 'Account Details'),
              const SizedBox(height: AppSpacing.sm),
              AppStaggeredEntrance(
                delayMs: 70,
                child: AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  child: Column(
                    children: [
                      AppInfoRow(
                        label: 'Phone Number',
                        value: phone.isEmpty ? '—' : phone,
                      ),
                      const Divider(),
                      AppInfoRow(
                        label: 'UPI ID',
                        value: upiId.isEmpty ? '—' : upiId,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(title: 'Preferences'),
              const SizedBox(height: AppSpacing.sm),
              AppStaggeredEntrance(
                delayMs: 130,
                child: AppCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.dark_mode_outlined),
                        title: const Text('Night Mode'),
                        value: nightMode,
                        onChanged: toggleNightMode,
                      ),
                      if (developerMode) ...[
                        const Divider(),
                        SwitchListTile(
                          secondary: const Icon(Icons.developer_mode_rounded),
                          title: const Text('Developer Mode'),
                          value: developerMode,
                          onChanged: toggleDeveloperMode,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionHeader(title: 'Security & Session'),
              const SizedBox(height: AppSpacing.sm),
              AppStaggeredEntrance(
                delayMs: 180,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          appPageRoute(const SetPinScreen()),
                        );
                      },
                      icon: const Icon(Icons.pin_outlined),
                      label: const Text('Change UPI PIN'),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: performLogout,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colorScheme.error,
                        side: BorderSide(color: colorScheme.error),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Logout'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
