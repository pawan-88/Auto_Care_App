import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user.dart';
import '../models/booking.dart';
import '../utils/constants.dart';
import 'dart:io';
import 'dart:async';

class ApiService {
  // ---------------------------------------------------
  // Send OTP
  // ---------------------------------------------------
  static Future<Map<String, dynamic>> sendOtp(String mobile) async {
    try {
      final cleanMobile = mobile.replaceAll(RegExp(r'[^\d]'), '');

      // 🔍 DEBUG: Print what we're sending
      print('🔵 Sending OTP to: $cleanMobile');
      print('🔵 API URL: ${ApiConstants.sendOtp}');
      print('🔵 Request Body: ${jsonEncode({'mobile_number': cleanMobile})}');

      final response = await http
          .post(
            Uri.parse(ApiConstants.sendOtp),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'mobile_number': cleanMobile}),
          )
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw TimeoutException('Connection timeout');
            },
          );

      // 🔍 DEBUG: Print response
      print('🔵 Status Code: ${response.statusCode}');
      print('🔵 Response: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ OTP Sent Successfully');
        return data;
      } else if (response.statusCode == 429) {
        final data = jsonDecode(response.body);
        return {'error': data['error'] ?? 'Too many requests'};
      } else {
        final data = jsonDecode(response.body);
        return {'error': data['error'] ?? 'Failed to send OTP'};
      }
    } on TimeoutException catch (e) {
      print('❌ Timeout: $e');
      return {
        'error':
            'Connection timeout. Make sure backend is running with:\npython manage.py runserver 0.0.0.0:8000',
      };
    } on SocketException catch (e) {
      print('❌ Socket Exception: $e');
      return {
        'error':
            'Cannot connect to server. Check:\n1. Backend is running\n2. Using http://10.0.2.2:8000 for emulator',
      };
    } on FormatException catch (e) {
      print('❌ Format Exception: $e');
      return {'error': 'Invalid response from server'};
    } catch (e) {
      print('❌ Unexpected Error: $e');
      return {'error': 'Network error: $e'};
    }
  }

  // ---------------------------------------------------
  // Verify OTP
  // ---------------------------------------------------
  static Future<Map<String, dynamic>> verifyOtp(
    String mobile,
    String otp,
  ) async {
    try {
      final cleanMobile = mobile.replaceAll(RegExp(r'[^\d]'), '');

      final response = await http.post(
        Uri.parse(ApiConstants.verifyOtp),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'mobile_number': cleanMobile, 'otp': otp}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Save tokens
        await User.saveTokens(
          accessToken: data['access'],
          refreshToken: data['refresh'],
        );

        // Save user data if available
        if (data['user'] != null) {
          final user = User.fromJson(data['user']);
          await User.saveUserData(user);
        }

        return data;
      } else if (response.statusCode == 429) {
        final errorData = jsonDecode(response.body);
        return {
          'error': errorData['error'] ?? 'Too many attempts. Request new OTP.',
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {'error': errorData['error'] ?? 'OTP verification failed'};
      }
    } catch (e) {
      return {'error': 'Network error: $e'};
    }
  }

  // ---------------------------------------------------
  // Refresh Access Token
  // ---------------------------------------------------
  static Future<String?> refreshAccessToken() async {
    try {
      final refreshToken = await User.getRefreshToken();
      if (refreshToken == null) return null;

      final response = await http.post(
        Uri.parse(ApiConstants.refreshToken),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh': refreshToken}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newAccessToken = data['access'];
        final newRefreshToken = data['refresh'];

        await User.saveTokens(
          accessToken: newAccessToken,
          refreshToken: newRefreshToken,
        );

        return newAccessToken;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // ---------------------------------------------------
  // Authenticated Request Helper
  // ---------------------------------------------------
  static Future<http.Response> _authenticatedRequest({
    required String method,
    required String url,
    Map<String, dynamic>? body,
  }) async {
    String? token = await User.getAccessToken();
    if (token == null) {
      throw Exception('No access token found. Please login again.');
    }

    Future<http.Response> makeRequest(String t) {
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $t',
      };

      switch (method.toUpperCase()) {
        case 'GET':
          return http.get(Uri.parse(url), headers: headers);
        case 'POST':
          return http.post(
            Uri.parse(url),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          );
        case 'PUT':
          return http.put(
            Uri.parse(url),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          );
        case 'PATCH':
          return http.patch(
            Uri.parse(url),
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          );
        case 'DELETE':
          return http.delete(Uri.parse(url), headers: headers);
        default:
          throw Exception('Unsupported HTTP method: $method');
      }
    }

    var response = await makeRequest(token);

    // If unauthorized, try refreshing token
    if (response.statusCode == 401) {
      final newToken = await refreshAccessToken();
      if (newToken != null) {
        response = await makeRequest(newToken);
      }
    }

    return response;
  }

  // ---------------------------------------------------
  // Get User Profile
  // ---------------------------------------------------
  static Future<User?> getUserProfile() async {
    try {
      final response = await _authenticatedRequest(
        method: 'GET',
        url: ApiConstants.userProfile,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = User.fromJson(data);
        await User.saveUserData(user);
        return user;
      }
      return null;
    } catch (e) {
      print('Error getting profile: $e');
      return null;
    }
  }

  // ---------------------------------------------------
  // Update User Profile
  // ---------------------------------------------------
  static Future<User?> updateUserProfile(Map<String, dynamic> userData) async {
    try {
      final response = await _authenticatedRequest(
        method: 'PUT',
        url: ApiConstants.userProfile,
        body: userData,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final user = User.fromJson(data);
        await User.saveUserData(user);
        return user;
      }
      return null;
    } catch (e) {
      print('Error updating profile: $e');
      return null;
    }
  }

  // ---------------------------------------------------
  // Create Booking
  // ---------------------------------------------------
  static Future<Map<String, dynamic>> createBooking(
    Map<String, dynamic> bookingData,
  ) async {
    try {
      final response = await _authenticatedRequest(
        method: 'POST',
        url: ApiConstants.bookings,
        body: bookingData,
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'error':
              errorData['detail'] ?? errorData['error'] ?? 'Booking failed',
        };
      }
    } catch (e) {
      return {'error': 'Network error: $e'};
    }
  }

  // ---------------------------------------------------
  // Get All Bookings
  // ---------------------------------------------------
  static Future<List<Booking>> getBookings() async {
    try {
      final response = await _authenticatedRequest(
        method: 'GET',
        url: ApiConstants.bookings,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Booking.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('Error getting bookings: $e');
      return [];
    }
  }

  // ---------------------------------------------------
  // Get Single Booking
  // ---------------------------------------------------
  static Future<Booking?> getBooking(int bookingId) async {
    try {
      final response = await _authenticatedRequest(
        method: 'GET',
        url: '${ApiConstants.bookings}$bookingId/',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Booking.fromJson(data);
      }
      return null;
    } catch (e) {
      print('Error getting booking: $e');
      return null;
    }
  }

  // ---------------------------------------------------
  // Cancel Booking
  // ---------------------------------------------------
  static Future<bool> cancelBooking(int bookingId) async {
    try {
      final response = await _authenticatedRequest(
        method: 'DELETE',
        url: '${ApiConstants.bookings}$bookingId/',
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error cancelling booking: $e');
      return false;
    }
  }

  // ---------------------------------------------------
  // Logout
  // ---------------------------------------------------
  static Future<void> logout() async {
    await User.clearData();
  }
}
