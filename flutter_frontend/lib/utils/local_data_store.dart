import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction.dart';

class LocalDataStore {
  static const String keyUserPin = "user_secure_pin";
  static const String keyLoggedIn = "isLoggedIn";
  static const String keyTransactions = "transactionsList";

  static const String keyUsername = "user_username";
  static const String keyPassword = "user_password";
  static const String keyDisplayName = "user_display_name";
  static const String keyDeveloperMode = "is_developer_mode_enabled";
  static const String keyAuthToken = "AUTH_TOKEN";

  Future<void> savePin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyUserPin, pin);
  }

  Future<String?> getSavedPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyUserPin);
  }

  Future<void> saveAuthToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyAuthToken, token);
  }

  Future<String?> getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyAuthToken);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyLoggedIn) ?? false;
  }

  Future<void> setLoggedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyLoggedIn, value);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyLoggedIn);
  }

  Future<void> saveUserCredentials(
      String username, String password, String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyUsername, username);
    await prefs.setString(keyPassword, password);
    await prefs.setString(keyDisplayName, name);
  }

  Future<String?> getSavedUsername() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyUsername);
  }

  Future<String?> getSavedPassword() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyPassword);
  }

  Future<String> getSavedDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyDisplayName) ?? "Demo User";
  }

  Future<void> setDeveloperMode(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(keyDeveloperMode, enabled);
  }

  Future<bool> isDeveloperModeEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyDeveloperMode) ?? false;
  }

  Future<void> saveTransaction(Transaction transaction) async {
    final prefs = await SharedPreferences.getInstance();
    List<Transaction> transactions = await getTransactions();


    transactions.insert(0, transaction);

    List<String> jsonList =
    transactions.map((t) => jsonEncode(t.toJson())).toList();

    await prefs.setStringList(keyTransactions, jsonList);


  }

  Future<List<Transaction>> getTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    List<String>? jsonList = prefs.getStringList(keyTransactions);


    if (jsonList == null) return [];

    return jsonList
        .map((item) => Transaction.fromJson(jsonDecode(item)))
        .toList();

    }
}
