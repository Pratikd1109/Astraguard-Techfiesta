import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../api_client.dart';
import '../models/profile_response.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class ReceiveMoneyScreen extends StatefulWidget {
  const ReceiveMoneyScreen({super.key});

  @override
  State<ReceiveMoneyScreen> createState() => _ReceiveMoneyScreenState();
}

class _ReceiveMoneyScreenState extends State<ReceiveMoneyScreen> {
  String? userUpiId;
  String? userName;
  bool isLoading = true;
  bool hasError = false;

  @override
  void initState() {
    super.initState();
    fetchProfileAndGenerateQR();
  }

  Future<void> fetchProfileAndGenerateQR() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      final response = await ApiClient.get('/profile');
      if (!mounted) return;

      if (response.statusCode == 200) {
        ProfileResponse profile =
            ProfileResponse.fromJson(jsonDecode(response.body));

        setState(() {
          userUpiId = profile.upiId;
          userName = profile.name;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          hasError = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not fetch user identity')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        hasError = true;
      });
    }
  }

  void shareUpiId() {
    if (userUpiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UPI ID not ready yet')),
      );
      return;
    }

    Share.share('Pay me using my UPI ID: $userUpiId');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    String qrContent = '';
    if (userUpiId != null && userName != null) {
      qrContent = 'UPI:\nID=$userUpiId;\nNAME=$userName;';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receive Money'),
      ),
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : hasError
                  ? AppStateView(
                      icon: Icons.qr_code_2_rounded,
                      title: 'Could not load your QR code',
                      subtitle: 'Check your connection and try again.',
                      actionLabel: 'Retry',
                      isError: true,
                      onAction: fetchProfileAndGenerateQR,
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AppStaggeredEntrance(
                                delayMs: 0,
                                child: AppCard(
                                  padding: const EdgeInsets.all(AppSpacing.lg),
                                  child: Column(
                                    children: [
                                      if (userName != null &&
                                          userName!.isNotEmpty) ...[
                                        Text(
                                          userName!,
                                          style: textTheme.titleLarge,
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: AppSpacing.xxs),
                                      ],
                                      Text(
                                        userUpiId ?? 'Loading...',
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: AppSpacing.lg),
                                      if (qrContent.isNotEmpty)
                                        Semantics(
                                          label:
                                              'UPI QR code for $userUpiId',
                                          child: Container(
                                            padding: const EdgeInsets.all(
                                              AppSpacing.md,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: AppRadius.card,
                                              border: Border.all(
                                                color:
                                                    colorScheme.outlineVariant,
                                              ),
                                            ),
                                            child: QrImageView(
                                              data: qrContent,
                                              size: 220,
                                              backgroundColor: Colors.white,
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: AppSpacing.md),
                                      Text(
                                        'Scan with any UPI app to pay',
                                        style: textTheme.labelMedium,
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppSpacing.lg),
                              AppStaggeredEntrance(
                                delayMs: 90,
                                child: AppPrimaryButton(
                                  label: 'Share UPI ID',
                                  icon: Icons.share_rounded,
                                  onPressed: shareUpiId,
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
