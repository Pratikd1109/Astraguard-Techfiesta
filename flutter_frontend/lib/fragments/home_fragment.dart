import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../api_client.dart';
import '../models/profile_response.dart';
import '../models/transaction.dart';
import '../models/transaction_history_response.dart';
import '../models/wallet_response.dart';
import '../screens/receive_money_screen.dart';
import '../screens/send_money_developer_mode_screen.dart';
import '../screens/send_money_screen.dart';
import '../screens/transaction_details_screen.dart';
import '../theme/app_theme.dart';
import '../utils/secure_pref_manager.dart';
import '../widgets/app_widgets.dart';

class HomeFragment extends StatefulWidget {
  const HomeFragment({super.key});

  @override
  State<HomeFragment> createState() => _HomeFragmentState();
}

class _HomeFragmentState extends State<HomeFragment> {
  final SecurePrefManager prefManager = SecurePrefManager();

  String? userName;
  String? userUpiId;
  int? walletBalance;
  List<Transaction> recentTransactions = [];
  bool isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    try {
      final profileRes = await ApiClient.get('/profile');
      if (!mounted) return;
      if (profileRes.statusCode == 200) {
        final profile =
            ProfileResponse.fromJson(jsonDecode(profileRes.body));
        setState(() {
          userName = profile.name;
          userUpiId = profile.upiId;
        });
      }
    } catch (_) {
      // Keep null when backend is unavailable; no fake data.
    }

    try {
      final walletRes = await ApiClient.get('/wallet/balance');
      if (!mounted) return;
      if (walletRes.statusCode == 200) {
        final wallet = WalletResponse.fromJson(jsonDecode(walletRes.body));
        setState(() {
          walletBalance = wallet.balance;
        });
      }
    } catch (_) {
      // Keep null when backend is unavailable; no fake data.
    }

    try {
      final historyRes = await ApiClient.get('/transactions/history');
      if (!mounted) return;
      if (historyRes.statusCode == 200) {
        final history =
            TransactionHistoryResponse.fromJson(jsonDecode(historyRes.body));
        setState(() {
          recentTransactions = history.transactions.take(4).toList();
          isLoadingHistory = false;
        });
        return;
      }
    } catch (_) {
      // Keep empty when backend is unavailable; no fake data.
    }

    if (mounted) {
      setState(() => isLoadingHistory = false);
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void openSendMoney() async {
    bool devMode = await prefManager.isDeveloperModeEnabled();
    if (!mounted) return;

    if (devMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dev Mode: Direct JSON Access')),
      );
      Navigator.push(
        context,
        appPageRoute(const SendMoneyDeveloperModeScreen()),
      );
    } else {
      Navigator.push(
        context,
        appPageRoute(const SendMoneyScreen()),
      );
    }
  }

  void openReceiveMoney() {
    Navigator.push(
      context,
      appPageRoute(const ReceiveMoneyScreen()),
    );
  }

  AppBadgeTone _toneForStatus(String status) {
    return switch (status.toUpperCase()) {
      'SUCCESS' || 'APPROVED' => AppBadgeTone.success,
      'PENDING' || 'FLAGGED' => AppBadgeTone.warning,
      _ => AppBadgeTone.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final statusColors = context.statusColors;
    final reduceMotion = context.reduceMotion;

    final heroCard = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppFintechColors.heroGradient,
        borderRadius: AppRadius.card,
        boxShadow: AppFintechColors.heroShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  userName != null && userName!.isNotEmpty
                      ? '${_greeting()}, $userName'
                      : _greeting(),
                  style: textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: AppFintechColors.teal.withValues(alpha: 0.22),
                  borderRadius: AppRadius.chip,
                  border: Border.all(
                    color: AppFintechColors.teal.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Text(
                      'Shield Active',
                      style: textTheme.labelMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (walletBalance != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Available Balance',
              style: textTheme.labelMedium?.copyWith(
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              '₹ $walletBalance',
              style: textTheme.displaySmall?.copyWith(
                color: Colors.white,
              ),
            ),
          ] else
            const SizedBox(height: AppSpacing.md),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: AppRadius.input,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.alternate_email_rounded,
                  size: 16,
                  color: AppFintechColors.teal,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    userUpiId != null && userUpiId!.isNotEmpty
                        ? userUpiId!
                        : 'UPI ID ready on sync',
                    style: textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final animatedHero = reduceMotion
        ? heroCard
        : heroCard
            .animate(
              onPlay: (controller) => controller.repeat(
                period: const Duration(seconds: 5),
              ),
            )
            .shimmer(
              delay: 1200.ms,
              duration: 1400.ms,
              color: Colors.white.withValues(alpha: 0.16),
            );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No new notifications')),
              );
            },
          ),
        ],
      ),
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              96,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppStaggeredEntrance(
                  delayMs: 0,
                  child: animatedHero,
                ),
                const SizedBox(height: AppSpacing.lg),
                const AppSectionHeader(title: 'Quick Actions'),
                const SizedBox(height: AppSpacing.sm),
                AppStaggeredEntrance(
                  delayMs: 80,
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.lg,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _CircularQuickAction(
                          icon: Icons.arrow_upward_rounded,
                          label: 'Send Money',
                          gradient: AppFintechColors.heroGradient,
                          iconColor: Colors.white,
                          onTap: openSendMoney,
                        ),
                        _CircularQuickAction(
                          icon: Icons.qr_code_2_rounded,
                          label: 'Receive Money',
                          backgroundColor: colorScheme.secondaryContainer,
                          iconColor: colorScheme.onSecondaryContainer,
                          onTap: openReceiveMoney,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppStaggeredEntrance(
                  delayMs: 140,
                  child: AppCard(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: colorScheme.secondaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.shield_outlined,
                            color: colorScheme.onSecondaryContainer,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Real-time behavioural fraud screening protects every transfer.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const AppSectionHeader(title: 'Recent Activity'),
                const SizedBox(height: AppSpacing.sm),
                AppStaggeredEntrance(
                  delayMs: 200,
                  child: isLoadingHistory
                      ? const Column(
                          children: [
                            AppShimmerBox(height: 74),
                            SizedBox(height: AppSpacing.xs),
                            AppShimmerBox(height: 74),
                          ],
                        )
                      : recentTransactions.isEmpty
                          ? AppCard(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppSpacing.lg,
                                horizontal: AppSpacing.md,
                              ),
                              child: AppStateView(
                                icon: Icons.receipt_long_rounded,
                                title: 'No recent transactions',
                                subtitle:
                                    'Completed transfers will appear here automatically.',
                                actionLabel: 'Send Money',
                                onAction: openSendMoney,
                              ),
                            )
                          : Column(
                              children: [
                                for (final txn in recentTransactions) ...[
                                  AppCard(
                                    padding: EdgeInsets.zero,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        appPageRoute(
                                          TransactionDetailsScreen(
                                            status: txn.status,
                                            sender: txn.fromUpi,
                                            receiver: txn.toUpi,
                                            amount: txn.amount.toString(),
                                            message: '',
                                            riskScore: '',
                                            reason: '',
                                          ),
                                        ),
                                      );
                                    },
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: txn.toUpi == userUpiId
                                            ? statusColors.successContainer
                                            : colorScheme.surfaceContainerLow,
                                        child: Icon(
                                          txn.toUpi == userUpiId
                                              ? Icons.arrow_downward_rounded
                                              : Icons.arrow_upward_rounded,
                                          size: 20,
                                          color: txn.toUpi == userUpiId
                                              ? statusColors.onSuccessContainer
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                      title: Text(
                                        txn.toUpi == userUpiId
                                            ? txn.fromUpi
                                            : txn.toUpi,
                                        style: textTheme.titleMedium,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(
                                          top: AppSpacing.xxs,
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: AppStatusBadge(
                                            label: txn.status,
                                            tone: _toneForStatus(txn.status),
                                          ),
                                        ),
                                      ),
                                      trailing: Text(
                                        '₹ ${txn.amount}',
                                        style: textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                ],
                              ],
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircularQuickAction extends StatelessWidget {
  const _CircularQuickAction({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.onTap,
    this.gradient,
    this.backgroundColor,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final VoidCallback onTap;
  final Gradient? gradient;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    return Semantics(
      button: true,
      label: label,
      child: AppPressEffect(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: gradient,
                color: backgroundColor,
                shape: BoxShape.circle,
                boxShadow: AppFintechColors.softShadow(context),
              ),
              child: Icon(icon, size: 28, color: iconColor),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              label,
              style: textTheme.labelLarge,
            ),
          ],
        ),
      ),
    );
  }
}
