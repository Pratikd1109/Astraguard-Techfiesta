import 'dart:convert';
import 'package:http/http.dart' as http;
import '../utils/secure_pref_manager.dart';

class ApiClient {

  // 🔥 CHANGE THIS BASED ON DEVICE
  // 👉 REAL DEVICE → your laptop IP
  // 👉 EMULATOR → 10.0.2.2

  //static const String baseUrl = "http://10.0.2.2:8083";
  static const String baseUrl = "http://10.154.231.96:8083";

  static Future<Map<String, String>> _getHeaders() async {
    final securePrefs = SecurePrefManager();
    String? token = await securePrefs.getToken();

    Map<String, String> headers = {
      "Content-Type": "application/json",
    };

    if (token != null) {
      headers["Authorization"] = "Bearer $token";
    }

    return headers;
  }

  static Future<http.Response> get(String endpoint) async {
    final headers = await _getHeaders();

    print("GET → $baseUrl$endpoint"); // 🔥 DEBUG

    return await http.get(
      Uri.parse("$baseUrl$endpoint"),
      headers: headers,
    );
  }

  static Future<http.Response> post(String endpoint, dynamic body) async {
    final headers = await _getHeaders();

    print("POST → $baseUrl$endpoint"); // 🔥 DEBUG
    print("BODY → ${jsonEncode(body)}");

    return await http.post(
      Uri.parse("$baseUrl$endpoint"),
      headers: headers,
      body: jsonEncode(body),
    );
  }
}