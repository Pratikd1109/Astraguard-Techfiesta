import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'main_screen.dart';

class ResultScreen extends StatefulWidget {
  final String transactionId;
  final String status;
  final double riskScore;
  final String message;

  const ResultScreen({
    super.key,
    required this.transactionId,
    required this.status,
    required this.riskScore,
    required this.message,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  late Animation<double> scaleAnimation;

  @override
  void initState() {
    super.initState();

    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    scaleAnimation =
        CurvedAnimation(parent: controller, curve: Curves.easeOutBack);

    controller.forward();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;
    final statusColors = context.statusColors;
    final reduceMotion = context.reduceMotion;

    final (
      Color fg,
      Color bg,
      IconData icon,
      String title,
      AppBadgeTone badgeTone,
    ) = switch (widget.status.toUpperCase()) {
      'APPROVED' || 'SUCCESS' => (
          statusColors.onSuccessContainer,
          statusColors.successContainer,
          Icons.check_circle_rounded,
          'Payment Successful',
          AppBadgeTone.success,
        ),
      'FLAGGED' || 'PENDING' => (
          statusColors.onWarningContainer,
          statusColors.warningContainer,
          Icons.warning_amber_rounded,
          'Suspicious Activity Detected',
          AppBadgeTone.warning,
        ),
      _ => (
          colorScheme.onErrorContainer,
          colorScheme.errorContainer,
          Icons.block_rounded,
          'Transaction Blocked',
          AppBadgeTone.error,
        ),
    };

    final iconWidget = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: AppFintechColors.softShadow(context),
      ),
      child: Icon(
        icon,
        size: 56,
        color: fg,
      ),
    );

    return Scaffold(
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: reduceMotion
                          ? iconWidget
                          : ScaleTransition(
                              scale: scaleAnimation,
                              child: iconWidget,
                            ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppStaggeredEntrance(
                      delayMs: 80,
                      child: Column(
                        children: [
                          AppStatusBadge(
                            label: widget.status,
                            tone: badgeTone,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            title,
                            style: textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            widget.message,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppStaggeredEntrance(
                      delayMs: 140,
                      child: AppCard(
                        child: Column(
                          children: [
                            AppInfoRow(
                              label: 'Transaction ID',
                              value: widget.transactionId,
                            ),
                            const Divider(),
                            AppInfoRow(
                              label: 'Risk Score',
                              value: widget.riskScore.toStringAsFixed(2),
                            ),
                            if (widget.message.isNotEmpty) ...[
                              const Divider(),
                              AppInfoRow(
                                label: 'Reason',
                                value: widget.message,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppStaggeredEntrance(
                      delayMs: 200,
                      child: AppPrimaryButton(
                        label: 'Done',
                        onPressed: () {
                          Navigator.pushAndRemoveUntil(
                            context,
                            appPageRoute(const MainScreen()),
                            (route) => false,
                          );
                        },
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
