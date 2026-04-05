/// =============================================================================
/// AUTHENTICATION RESPONSE MODEL
/// =============================================================================
/// 
/// This model represents the response from authentication API calls.
/// 
/// PURPOSE:
/// - Standardize API response handling
/// - Extract user data and JWT token from response
/// - Handle both success and error scenarios
/// 
/// API RESPONSE STRUCTURE:
/// Success: { "success": true, "token": "jwt...", "user": {...} }
/// Error: { "success": false, "message": "Error description" }
/// =============================================================================
library;

import 'user_model.dart';

class AuthResponse {
  final bool success;
  final String? token;
  final User? user;
  final String? message;

  AuthResponse({
    required this.success,
    this.token,
    this.user,
    this.message,
  });

  /// Factory constructor to parse API response
  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] ?? false,
      token: json['token'],
      user: json['user'] != null ? User.fromJson(json['user']) : null,
      message: json['message'],
    );
  }

  /// Create error response
  factory AuthResponse.error(String message) {
    return AuthResponse(
      success: false,
      message: message,
    );
  }
}
