/// =============================================================================
/// USER SERVICE - Profile Management API Calls
/// =============================================================================
///
/// Handles all user profile-related API requests:
/// - Get user profile
/// - Update username
/// - Change password
/// - Forgot password
/// - Reset password
///
/// VIVA QUESTIONS:
/// Q: Why separate user service from auth service?
/// A: Single Responsibility Principle - each service handles one concern.
///    Auth handles authentication, User handles profile management.
///
/// Q: How is the token sent for authenticated requests?
/// A: Via Authorization header with Bearer scheme: "Bearer <token>"
/// =============================================================================
library;

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';
import 'backend_url_service.dart';

class UserService {
  final _storage = const FlutterSecureStorage();
  final BackendUrlService _backendUrlService = BackendUrlService();

  /// Get stored auth token
  Future<String?> _getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  /// Build headers with auth token
  Future<Map<String, String>> _getAuthHeaders() async {
    final token = await _getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<String> _getBaseUrl() async {
    return await _backendUrlService.getBaseUrl(validate: true);
  }

  // ===========================================================================
  // GET USER PROFILE
  // ===========================================================================

  /// Fetches the current user's profile data
  Future<Map<String, dynamic>> getProfile() async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/api/user/profile'),
        headers: headers,
      );

      final data = json.decode(response.body);
      return data;
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  // ===========================================================================
  // UPDATE USERNAME
  // ===========================================================================

  /// Updates the user's display name
  ///
  /// [name] - New display name (2-50 characters)
  Future<Map<String, dynamic>> updateName(String name) async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http
          .put(
            Uri.parse('$baseUrl/api/user/update-name'),
            headers: headers,
            body: json.encode({'name': name}),
          )
          .timeout(const Duration(seconds: 10));

      final data = json.decode(response.body);
      return data;
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  // ===========================================================================
  // CHANGE PASSWORD
  // ===========================================================================

  /// Changes the user's password
  ///
  /// [currentPassword] - Current password for verification
  /// [newPassword] - New password (min 6 characters)
  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http.put(
        Uri.parse('$baseUrl/api/user/change-password'),
        headers: headers,
        body: json.encode({
          'oldPassword': currentPassword,
          'newPassword': newPassword,
        }),
      );

      final data = json.decode(response.body);
      return data;
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  // ===========================================================================
  // FORGOT PASSWORD
  // ===========================================================================

  /// Requests a password reset token for the given email
  ///
  /// [email] - Email address of the account
  Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      final baseUrl = await _getBaseUrl();
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'email': email}),
      );

      final data = json.decode(response.body);
      return data;
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  // ===========================================================================
  // RESET PASSWORD
  // ===========================================================================

  /// Resets password using the reset token
  ///
  /// [token] - Reset token received via email/SMS
  /// [newPassword] - New password (min 6 characters)
  Future<Map<String, dynamic>> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      final baseUrl = await _getBaseUrl();
      final response = await http.post(
        Uri.parse('$baseUrl/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'token': token, 'newPassword': newPassword}),
      );

      final data = json.decode(response.body);
      return data;
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error. Please check your connection.',
      };
    }
  }
}
