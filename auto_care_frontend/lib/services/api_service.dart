import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String accountsBase = "http://127.0.0.1:8000/api/accounts";
  static const String apiBase = "http://127.0.0.1:8000/api";

  // ---------------------------------------------------
  // OTP Endpoints
  // ---------------------------------------------------
  static Future<Map<String, dynamic>> sendOtp(String mobile) async {
    try {
      final res = await http.post(
        Uri.parse('$accountsBase/send-otp/'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"mobile_number": mobile}),
      );
      return res.statusCode == 200
          ? jsonDecode(res.body)
          : {"error": jsonDecode(res.body)["error"] ?? "Failed to send OTP"};
    } catch (e) {
      return {"error": "Unable to connect to server: $e"};
    }
  }

  static Future<Map<String, dynamic>> verifyOtp(
    String mobile,
    String otp,
  ) async {
    try {
      final res = await http.post(
        Uri.parse('$accountsBase/verify-otp/'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"mobile_number": mobile, "otp": otp}),
      );
      return res.statusCode == 200
          ? jsonDecode(res.body)
          : {
              "error":
                  jsonDecode(res.body)["error"] ?? "OTP verification failed",
            };
    } catch (e) {
      return {"error": "Unable to connect to server: $e"};
    }
  }

  // ---------------------------------------------------
  // Token helpers
  // ---------------------------------------------------
  static Future<SharedPreferences> _prefs() => SharedPreferences.getInstance();

  static Future<void> saveTokens(String access, String refresh) async {
    final p = await _prefs();
    await p.setString("access_token", access);
    await p.setString("refresh_token", refresh);
  }

  static Future<String?> _getAccess() async {
    final p = await _prefs();
    return p.getString("access_token");
  }

  static Future<String?> _getRefresh() async {
    final p = await _prefs();
    return p.getString("refresh_token");
  }

  /// Refresh the access token when it’s expired
  static Future<String?> _refreshAccessToken() async {
    final refresh = await _getRefresh();
    if (refresh == null) return null;

    final res = await http.post(
      Uri.parse('$accountsBase/token/refresh/'),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"refresh": refresh}),
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final newAccess = data["access"];
      final p = await _prefs();
      await p.setString("access_token", newAccess);
      return newAccess;
    }
    return null;
  }

  // ---------------------------------------------------
  // Authenticated POST with auto-refresh
  // ---------------------------------------------------
  static Future<http.Response> _postWithToken(
    String url,
    Map<String, dynamic> body,
  ) async {
    String? token = await _getAccess();
    if (token == null) throw Exception("No access token stored");

    Future<http.Response> attempt(String t) => http.post(
      Uri.parse(url),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $t",
      },
      body: jsonEncode(body),
    );

    var res = await attempt(token);

    // Refresh if unauthorized
    if (res.statusCode == 401) {
      final newToken = await _refreshAccessToken();
      if (newToken == null) return res;
      res = await attempt(newToken);
    }
    return res;
  }

  // ---------------------------------------------------
  // Create Booking (Protected API)
  // ---------------------------------------------------
  static Future<Map<String, dynamic>> createBooking(
    Map<String, dynamic> bookingData,
  ) async {
    final res = await _postWithToken("$apiBase/bookings/", bookingData);

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw Exception("Booking failed: ${res.statusCode} ${res.body}");
  }
}
