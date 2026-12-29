import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/override_request.dart';
import '../models/transfer_request.dart';
import '../models/transfer_response.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'fraud_review_screen.dart';
import 'result_screen.dart';

class ConfirmPinScreen extends StatefulWidget {
  final String receiverId;
  final double amount;

  const ConfirmPinScreen({
    super.key,
    required this.receiverId,
    required this.amount,
  });

  @override
  State<ConfirmPinScreen> createState() => _ConfirmPinScreenState();
}

class _ConfirmPinScreenState extends State<ConfirmPinScreen> {
  final TextEditingController pinController = TextEditingController();
  bool isProcessing = false;
  bool obscurePin = true;

  @override
  void dispose() {
    pinController.dispose();
    super.dispose();
  }

  Future<void> checkPermissionAndProceed() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      showSnack('Enable location services');
      resetButton();
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      showSnack('Enable location from settings');
      await Geolocator.openAppSettings();
      resetButton();
      return;
    }

    if (permission == LocationPermission.denied) {
      resetButton();
      return;
    }

    initiateFinalTransaction();
  }

  Future<void> initiateFinalTransaction() async {
    String pin = pinController.text.trim();

    if (pin.length != 4) {
      showSnack('Enter 4-digit PIN');
      resetButton();
      return;
    }

    try {
      Position position = await Geolocator.getCurrentPosition();
      sendTransactionWithLocation(pin, position);
    } catch (e) {
      showSnack('Location error');
      resetButton();
    }
  }

  Future<void> sendTransactionWithLocation(
    String pin,
    Position location,
  ) async {
    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;

    TransferRequest request = TransferRequest(
      toUpi: widget.receiverId,
      amount: widget.amount.toInt(),
      pin: pin,
      transactionType: 'TRANSFER',
      device: Device(
        deviceId: androidInfo.id,
        deviceType: '${androidInfo.manufacturer} ${androidInfo.model}',
      ),
      location: Location(
        latitude: location.latitude,
        longitude: location.longitude,
        city: 'Pune',
        country: 'IN',
        timestamp: DateTime.now().millisecondsSinceEpoch,
      ),
    );

    try {
      final api = ApiService();
      final res = await api.transfer(request);

      if (!mounted) return;

      if (res == null) {
        showSnack('Transaction Failed');
        resetButton();
        return;
      }

      if (res.status == 'BLOCKED') {
        Navigator.pushReplacement(
          context,
          appPageRoute(
            FraudReviewScreen(
              transactionId: res.transactionId,
              receiverId: widget.receiverId,
              amount: widget.amount,
              reason: 'High risk transaction',
              riskScore: res.riskScore,
            ),
          ),
        );
        return;
      }

      if (res.status == 'FLAGGED') {
        showSuspiciousDialog(res.transactionId);
        return;
      }

      goToResult(res);
    } catch (e) {
      showSnack('Network Error');
      resetButton();
    }
  }

  void showSuspiciousDialog(String transactionId) {
    final status = context.statusColors;
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          Icons.warning_amber_rounded,
          color: status.warning,
          size: 32,
        ),
        title: const Text('Suspicious Activity'),
        content: const Text(
          'This transaction looks suspicious. Do you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pop(context);
            },
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              callOverrideApi(transactionId);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Future<void> callOverrideApi(String transactionId) async {
    OverrideRequest request = OverrideRequest(transactionId: transactionId);

    try {
      final api = ApiService();
      final res = await api.overrideTransaction(request);

      if (!mounted) return;

      if (res != null) {
        goToResult(res);
      } else {
        showSnack('Override Failed');
        resetButton();
      }
    } catch (e) {
      showSnack('Network Error');
      resetButton();
    }
  }

  void goToResult(TransferResponse res) {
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
  }

  void resetButton() {
    if (!mounted) return;
    setState(() {
      isProcessing = false;
    });
  }

  void showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = context.textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Payment')),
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
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          gradient: AppFintechColors.heroGradient,
                          borderRadius: AppRadius.card,
                          boxShadow: AppFintechColors.softShadow(context),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Paying to ${widget.receiverId}',
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '₹${widget.amount.toStringAsFixed(2)}',
                              style: textTheme.displaySmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AnimatedSwitcher(
                      duration: context.reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 240),
                      child: isProcessing
                          ? const AppShieldScanAnimation(
                              key: ValueKey('scanning'),
                            )
                          : AppCard(
                              key: const ValueKey('pin_form'),
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextField(
                                    controller: pinController,
                                    keyboardType: TextInputType.number,
                                    obscureText: obscurePin,
                                    maxLength: 4,
                                    textInputAction: TextInputAction.done,
                                    decoration: InputDecoration(
                                      labelText: 'Enter 4-Digit UPI PIN',
                                      prefixIcon:
                                          const Icon(Icons.dialpad_rounded),
                                      counterText: '',
                                      suffixIcon: IconButton(
                                        tooltip: obscurePin
                                            ? 'Show PIN'
                                            : 'Hide PIN',
                                        onPressed: () {
                                          setState(() {
                                            obscurePin = !obscurePin;
                                          });
                                        },
                                        icon: Icon(
                                          obscurePin
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.lg),
                                  AppPrimaryButton(
                                    label: 'Confirm Payment',
                                    icon: Icons.lock_rounded,
                                    isLoading: isProcessing,
                                    onPressed: () {
                                      setState(() => isProcessing = true);
                                      checkPermissionAndProceed();
                                    },
                                  ),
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
