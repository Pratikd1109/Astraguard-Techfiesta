import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class TransactionDetailsScreen extends StatelessWidget {
  final String status;
  final String sender;
  final String receiver;
  final String amount;
  final String message;
  final String riskScore;
  final String reason;

  const TransactionDetailsScreen({
    super.key,
    required this.status,
    required this.sender,
    required this.receiver,
    required this.amount,
    required this.message,
    required this.riskScore,
    required this.reason,
  });

  AppBadgeTone _toneForStatus() {
    final upper = status.toUpperCase();
    if (upper == 'SUCCESS' || upper == 'APPROVED') {
      return AppBadgeTone.success;
    } else if (upper == 'PENDING' || upper == 'FLAGGED') {
      return AppBadgeTone.warning;
    }
    return AppBadgeTone.error;
  }

  void shareTransaction() {
    Share.share(
      'Transaction Receipt\n\n'
      'Status: $status\n'
      'Sender: $sender\n'
      'Receiver: $receiver\n'
      'Amount: ₹$amount\n'
      'Message: $message\n'
      'Risk Score: $riskScore\n'
      'Reason: $reason\n',
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;
    final tone = _toneForStatus();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Details'),
        actions: [
          IconButton(
            tooltip: 'Share receipt',
            icon: const Icon(Icons.share_rounded),
            onPressed: shareTransaction,
          ),
        ],
      ),
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppStaggeredEntrance(
                      delayMs: 0,
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          children: [
                            Text(
                              'Amount',
                              style: textTheme.labelMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '₹ $amount',
                              style: textTheme.displaySmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppStatusBadge(
                              label: status,
                              tone: tone,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const AppSectionHeader(title: 'Receipt Details'),
                    const SizedBox(height: AppSpacing.sm),
                    AppStaggeredEntrance(
                      delayMs: 80,
                      child: AppCard(
                        child: Column(
                          children: [
                            AppInfoRow(label: 'Sender', value: sender),
                            const Divider(),
                            AppInfoRow(label: 'Receiver', value: receiver),
                            if (message.isNotEmpty) ...[
                              const Divider(),
                              AppInfoRow(label: 'Message', value: message),
                            ],
                            if (riskScore.isNotEmpty) ...[
                              const Divider(),
                              AppInfoRow(
                                label: 'Risk Score',
                                value: riskScore,
                                valueColor: tone == AppBadgeTone.error
                                    ? colorScheme.error
                                    : null,
                              ),
                            ],
                            if (reason.isNotEmpty) ...[
                              const Divider(),
                              AppInfoRow(label: 'Reason', value: reason),
                            ],
                          ],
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
