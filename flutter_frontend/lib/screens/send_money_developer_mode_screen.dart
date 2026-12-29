import 'dart:convert';
import 'package:flutter/material.dart';

import '../api_client.dart';
import '../models/transfer_request.dart';
import '../models/transfer_response.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'result_screen.dart';

class SendMoneyDeveloperModeScreen extends StatefulWidget {
  const SendMoneyDeveloperModeScreen({super.key});

  @override
  State<SendMoneyDeveloperModeScreen> createState() =>
      _SendMoneyDeveloperModeScreenState();
}

class _SendMoneyDeveloperModeScreenState
    extends State<SendMoneyDeveloperModeScreen> {
  final TextEditingController jsonController = TextEditingController();

  Map<String, List<double>> cityMap = {
    'Mumbai': [19.0760, 72.8777],
    'Nashik': [19.9975, 73.7898],
    'Pune': [18.5204, 73.8567],
    'Nagpur': [21.1458, 79.0882],
    'Delhi': [28.7041, 77.1025],
    'Bangalore': [12.9716, 77.5946],
    'New York': [40.7128, -74.0060],
    'London': [51.5074, -0.1278],
    'Tokyo': [35.6762, 139.6503],
    'Dubai': [25.2048, 55.2708],
    'Singapore': [1.3521, 103.8198],
    'Sydney': [-33.8688, 151.2093],
  };

  String selectedCity = 'Mumbai';
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    populateSampleJson();
  }

  @override
  void dispose() {
    jsonController.dispose();
    super.dispose();
  }

  void populateSampleJson() {
    TransferRequest sample = TransferRequest(
      toUpi: 'userB@mockupi',
      amount: 500,
      pin: '1234',
      transactionType: 'TRANSFER',
      device: Device(
        deviceId: 'DEV_DEVICE',
        deviceType: 'Flutter Emulator',
      ),
      location: Location(
        city: 'Mumbai',
        country: 'IN',
        latitude: 19.0760,
        longitude: 72.8777,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      ),
    );

    jsonController.text =
        const JsonEncoder.withIndent('  ').convert(sample.toJson());
  }

  void injectCity(String city) {
    try {
      Map<String, dynamic> json = jsonDecode(jsonController.text);
      List<double> coords = cityMap[city]!;

      json['location']['city'] = city;
      json['location']['country'] = 'DEV';
      json['location']['latitude'] = coords[0];
      json['location']['longitude'] = coords[1];
      json['location']['timestamp'] = DateTime.now().millisecondsSinceEpoch;

      jsonController.text = const JsonEncoder.withIndent('  ').convert(json);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid JSON format')),
      );
    }
  }

  Future<void> sendRawJsonRequest() async {
    setState(() => isLoading = true);
    try {
      Map<String, dynamic> json = jsonDecode(jsonController.text);
      final response = await ApiClient.post('/transactions/transfer', json);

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${response.statusCode}')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid JSON format')),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Developer Payment Mode')),
      body: AnimatedGradientBackground(
        strong: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: DropdownButtonFormField<String>(
                    initialValue: selectedCity,
                    decoration: const InputDecoration(
                      labelText: 'Inject Location City',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    items: cityMap.keys
                        .map(
                          (city) => DropdownMenuItem(
                            value: city,
                            child: Text(city),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        selectedCity = value;
                      });
                      injectCity(value);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: TextField(
                      controller: jsonController,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      style: context.textTheme.bodyMedium,
                      decoration: const InputDecoration(
                        labelText: 'JSON Request',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppPrimaryButton(
                  label: 'Initiate Payment',
                  icon: Icons.send_rounded,
                  isLoading: isLoading,
                  onPressed: sendRawJsonRequest,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
