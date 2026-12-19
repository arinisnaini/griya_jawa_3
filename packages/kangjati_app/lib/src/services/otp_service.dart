import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Talks to the shared Supabase Edge Functions (send-otp / register / login).
/// Same functions used by Warung Jati — `role` decides which app dashboard
/// the account lands on ('customer' or 'worker').
class OTPService {
  static String get _baseUrl {
    final url = dotenv.env['OTP_SERVER_URL'] ?? 'http://localhost:3000';
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  static Map<String, String> get _headers {
    final key = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
    return {
      'Content-Type': 'application/json',
      'apikey': key,
      'Authorization': 'Bearer $key',
    };
  }

  static Future<Map<String, dynamic>> sendOTP(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/send-otp'),
        headers: _headers,
        body: jsonEncode({'email': email}),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': data['success'] ?? false,
        'message': data['message'] ?? '',
      };
    } catch (e) {
      debugPrint('sendOTP error: $e');
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required String otp,
    required String role, // 'customer' or 'worker'
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/register'),
        headers: _headers,
        body: jsonEncode({
          'full_name': fullName,
          'email': email,
          'phone_number': phoneNumber,
          'password': password,
          'otp': otp,
          'role': role,
        }),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': data['success'] ?? false,
        'message': data['message'] ?? '',
        'user': data['user'],
      };
    } catch (e) {
      debugPrint('register error: $e');
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }

  /// Resets a forgotten password: send-otp first, then this with the code.
  static Future<Map<String, dynamic>> forgotPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/forgot-password'),
        headers: _headers,
        body: jsonEncode({'email': email, 'otp': otp, 'newPassword': newPassword}),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': data['success'] ?? false,
        'message': data['message'] ?? '',
      };
    } catch (e) {
      debugPrint('forgotPassword error: $e');
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }

  /// Changes password for a logged-in user (requires the current password).
  static Future<Map<String, dynamic>> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/change-password'),
        headers: _headers,
        body: jsonEncode({'userId': userId, 'oldPassword': oldPassword, 'newPassword': newPassword}),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': data['success'] ?? false,
        'message': data['message'] ?? '',
      };
    } catch (e) {
      debugPrint('changePassword error: $e');
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }

  static Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/login'),
        headers: _headers,
        body: jsonEncode({'identifier': identifier, 'password': password}),
      );
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return {
        'success': data['success'] ?? false,
        'message': data['message'] ?? '',
        'user': data['user'],
      };
    } catch (e) {
      debugPrint('login error: $e');
      return {'success': false, 'message': 'Gagal menghubungi server: $e'};
    }
  }
}
