import 'dart:convert';
import '../api_client.dart';

import '../models/login_request.dart';
import '../models/login_response.dart';
import '../models/override_request.dart';
import '../models/set_pin_request.dart';
import '../models/signup_request.dart';
import '../models/transaction_history_response.dart';
import '../models/transfer_request.dart';
import '../models/transfer_response.dart';
import '../models/wallet_response.dart';
import '../models/profile_response.dart';

class ApiService {

  Future<void> signup(SignupRequest request) async {
    await ApiClient.post("/auth/signup", request.toJson());
  }

  Future<LoginResponse?> login(LoginRequest request) async {
    final response = await ApiClient.post("/auth/login", request.toJson());

    print("LOGIN RESPONSE → ${response.body}");

    if (response.statusCode == 200) {
      return LoginResponse.fromJson(jsonDecode(response.body));
    }
    return null;
  }

  Future<void> setPin(SetPinRequest request) async {
    await ApiClient.post("/auth/set-pin", request.toJson());
  }

  Future<TransferResponse?> overrideTransaction(OverrideRequest request) async {
    final response =
    await ApiClient.post("/transactions/override", request.toJson());

    if (response.statusCode == 200) {
      return TransferResponse.fromJson(jsonDecode(response.body));
    }
    return null;
  }

  Future<WalletResponse?> getBalance() async {
    final response = await ApiClient.get("/wallet/balance");

    if (response.statusCode == 200) {
      return WalletResponse.fromJson(jsonDecode(response.body));
    }
    return null;
  }

  Future<TransactionHistoryResponse?> getTransactionHistory() async {
    final response = await ApiClient.get("/transactions/history");

    if (response.statusCode == 200) {
      return TransactionHistoryResponse.fromJson(jsonDecode(response.body));
    }
    return null;
  }

  Future<TransferResponse?> transfer(TransferRequest request) async {
    final response =
    await ApiClient.post("/transactions/transfer", request.toJson());

    if (response.statusCode == 200) {
      return TransferResponse.fromJson(jsonDecode(response.body));
    }
    return null;
  }

  Future<ProfileResponse?> getProfile() async {
    final response = await ApiClient.get("/profile");

    if (response.statusCode == 200) {
      return ProfileResponse.fromJson(jsonDecode(response.body));
    }
    return null;
  }
}