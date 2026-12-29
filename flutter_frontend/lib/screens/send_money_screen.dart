import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/fraud_detection_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'confirm_pin_screen.dart';
import 'fraud_review_screen.dart';

class SendMoneyScreen extends StatefulWidget {
  const SendMoneyScreen({super.key});

  @override
  State<SendMoneyScreen> createState() => _SendMoneyScreenState();
}

class _SendMoneyScreenState extends State<SendMoneyScreen> {
  final TextEditingController receiverController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController messageController = TextEditingController();

  @override
  void dispose() {
    receiverController.dispose();
    amountController.dispose();
    messageController.dispose();
    super.dispose();
  }

  void startQrScanner() {
    Navigator.push(
      context,
      appPageRoute(
        QRScannerScreen(
          onDetected: (upiId) {
            receiverController.text = upiId;
          },
        ),
      ),
    );
  }

  void initiatePaymentFlow() {
    String receiverId = receiverController.text.trim();
    String amountStr = amountController.text.trim();

    if (receiverId.isEmpty || amountStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter UPI ID and amount')),
      );
      return;
    }

    double amount;

    try {
      amount = double.parse(amountStr);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid amount')),
      );
      return;
    }

    Navigator.push(
      context,
      appPageRoute(
        ConfirmPinScreen(
          receiverId: receiverId,
          amount: amount,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;
    final colorScheme = context.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Money'),
      ),
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: SingleChildScrollView(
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Enter Amount',
                              style: textTheme.labelMedium,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            TextField(
                              controller: amountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              textInputAction: TextInputAction.next,
                              style: textTheme.displaySmall,
                              decoration: InputDecoration(
                                hintText: '0.00',
                                hintStyle: textTheme.displaySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.45),
                                ),
                                prefixIcon: Icon(
                                  Icons.currency_rupee_rounded,
                                  size: 28,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppStaggeredEntrance(
                      delayMs: 80,
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Recipient & Note',
                              style: textTheme.labelMedium,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextField(
                              controller: receiverController,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: 'Receiver UPI ID',
                                hintText: 'name@mockupi',
                                prefixIcon:
                                    const Icon(Icons.alternate_email_rounded),
                                suffixIcon: IconButton(
                                  tooltip: 'Scan QR Code',
                                  onPressed: startQrScanner,
                                  icon:
                                      const Icon(Icons.qr_code_scanner_rounded),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextField(
                              controller: messageController,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: 'Message (optional)',
                                hintText: 'Add a note',
                                prefixIcon: Icon(Icons.note_alt_outlined),
                              ),
                            ),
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
                          OutlinedButton.icon(
                            onPressed: startQrScanner,
                            icon: const Icon(Icons.qr_code_scanner_rounded),
                            label: const Text('Scan QR Code'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppPrimaryButton(
                            label: 'Pay',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: initiatePaymentFlow,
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

class QRScannerScreen extends StatelessWidget {
  final Function(String) onDetected;

  const QRScannerScreen({super.key, required this.onDetected});

  String extractUpiId(String qrText) {
    qrText = qrText.replaceAll('UPI:', '').trim();

    List<String> parts = qrText.split(';');

    for (var part in parts) {
      part = part.trim();

      if (part.startsWith('ID=')) {
        return part.replaceAll('ID=', '').trim();
      }
    }

    throw Exception('UPI ID not found');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR Code')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (BarcodeCapture capture) {
              final List<Barcode> barcodes = capture.barcodes;

              for (final barcode in barcodes) {
                final String? code = barcode.rawValue;

                if (code == null) return;

                try {
                  if (code.startsWith('UPI:')) {
                    String upiId = extractUpiId(code);

                    var result = FraudDetectionService.check(upiId);

                    if (result.isFraud) {
                      Navigator.pushReplacement(
                        context,
                        appPageRoute(
                          FraudReviewScreen(
                            transactionId: 'TEMP_TXN',
                            receiverId: upiId,
                            amount: 0,
                            reason: result.reason,
                            riskScore: result.riskScore,
                          ),
                        ),
                      );
                    } else {
                      onDetected(upiId);
                      Navigator.pop(context);
                    }
                  }
                } catch (_) {}
              }
            },
          ),
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.lg,
            child: SafeArea(
              child: AppCard(
                color: colorScheme.surface.withValues(alpha: 0.92),
                child: Row(
                  children: [
                    Icon(
                      Icons.qr_code_rounded,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Align the UPI QR code within the frame',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
