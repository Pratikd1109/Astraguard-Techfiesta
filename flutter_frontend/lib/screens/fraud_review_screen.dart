import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../api_client.dart';
import '../models/override_request.dart';
import '../models/transfer_response.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'result_screen.dart';

class FraudReviewScreen extends StatefulWidget {
  final String transactionId;
  final String receiverId;
  final double amount;
  final String? reason;
  final double? riskScore;

  const FraudReviewScreen({
    super.key,
    required this.transactionId,
    required this.receiverId,
    required this.amount,
    this.reason,
    this.riskScore,
  });

  @override
  State<FraudReviewScreen> createState() => _FraudReviewScreenState();
}

class _FraudReviewScreenState extends State<FraudReviewScreen> {
  final LocalAuthentication auth = LocalAuthentication();

  int failedAttempts = 0;
  static const int maxAttempts = 3;
  bool isVerifying = false;

  Future<void> showBiometric() async {
    setState(() => isVerifying = true);
    try {
      bool authenticated = await auth.authenticate(
        localizedReason: 'Use fingerprint or device password',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );

      if (!mounted) return;

      if (authenticated) {
        failedAttempts = 0;
        await callOverrideApi();
      } else {
        failedAttempts++;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Authentication Failed ($failedAttempts/3)'),
          ),
        );

        if (failedAttempts >= maxAttempts) {
          autoCancelTransaction('Maximum attempts exceeded');
        }
      }
    } catch (e) {
      if (!mounted) return;
      autoCancelTransaction('Authentication Error');
    } finally {
      if (mounted) {
        setState(() => isVerifying = false);
      }
    }
  }

  Future<void> callOverrideApi() async {
    OverrideRequest request =
        OverrideRequest(transactionId: widget.transactionId);

    final response =
        await ApiClient.post('/transactions/override', request.toJson());

    if (!mounted) return;

    if (response.statusCode == 200) {
      TransferResponse res =
          TransferResponse.fromJson(jsonDecode(response.body));

      Navigator.pushReplacement(
        context,
        appPageRoute(
          ResultScreen(
            transactionId: res.transactionId,
            status: res.status,
            riskScore: res.riskScore,
            message: res.message,
          ),
        ),
      );
    } else {
      autoCancelTransaction('Override Failed');
    }
  }

  void autoCancelTransaction(String reason) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(reason)));

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Security Review'),
      ),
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
                    AppStaggeredEntrance(
                      delayMs: 0,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.gpp_maybe_rounded,
                              size: 48,
                              color: colorScheme.onErrorContainer,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Suspicious Transaction Detected',
                            textAlign: TextAlign.center,
                            style: textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Verify your identity before proceeding with this transfer.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppStaggeredEntrance(
                      delayMs: 80,
                      child: AppCard(
                        child: Column(
                          children: [
                            AppInfoRow(
                              label: 'Receiver',
                              value: widget.receiverId,
                            ),
                            const Divider(),
                            AppInfoRow(
                              label: 'Amount',
                              value: '₹${widget.amount.toStringAsFixed(2)}',
                            ),
                            if (widget.reason != null) ...[
                              const Divider(),
                              AppInfoRow(
                                label: 'Flag Reason',
                                value: widget.reason!,
                                valueColor: colorScheme.error,
                              ),
                            ],
                            if (widget.riskScore != null) ...[
                              const Divider(),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xs,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Risk Score',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    AppStatusBadge(
                                      label:
                                          '${(widget.riskScore! * 100).toInt()}%',
                                      tone: AppBadgeTone.error,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppStaggeredEntrance(
                      delayMs: 140,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton.icon(
                            onPressed: isVerifying
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    showBiometric();
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: colorScheme.error,
                              foregroundColor: colorScheme.onError,
                            ),
                            icon: const Icon(Icons.fingerprint_rounded),
                            label: Text(
                              isVerifying
                                  ? 'Verifying...'
                                  : 'Verify & Continue',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            onPressed: () =>
                                autoCancelTransaction('User Cancelled'),
                            child: const Text('Cancel Transaction'),
                          ),
                        ],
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
