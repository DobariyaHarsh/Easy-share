import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/user_model.dart';
import '../models/auth_response.dart';
import 'backend_url_service.dart';

/// =============================================================================
/// AUTHENTICATION SERVICE
/// =============================================================================
///
/// This service handles all authentication-related operations.
///
/// KEY RESPONSIBILITIES:
/// 1. User Login - Authenticate user with email/password
/// 2. User Registration - Create new user account
/// 3. Token Management - Store/retrieve JWT tokens securely
/// 4. Session Management - Check if user is logged in
/// 5. Logout - Clear user session
///
/// DESIGN PATTERN:
/// - Extends ChangeNotifier for state management with Provider
/// - Singleton-like usage through Provider
///
/// SECURITY FEATURES:
/// - JWT tokens stored in FlutterSecureStorage (encrypted)
/// - Passwords never stored locally (only on server, hashed)
/// - Token automatically included in authenticated requests
///
/// USAGE IN VIVA:
/// Q: Why use ChangeNotifier?
/// A: ChangeNotifier allows the service to notify widgets when
///    authentication state changes, enabling automatic UI updates.
///
/// Q: Why use FlutterSecureStorage instead of SharedPreferences?
/// A: FlutterSecureStorage encrypts data using platform-specific
///    encryption (Keychain on iOS, EncryptedSharedPreferences on Android),
///    making it suitable for sensitive data like JWT tokens.
/// =============================================================================

class AuthService extends ChangeNotifier {
  // Secure storage instance for storing JWT token
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final BackendUrlService _backendUrlService = BackendUrlService();

  // Storage keys
  static const String _tokenKey = 'jwt_token';
  static const String _userKey = 'user_data';
  static const Duration _authAttemptTimeout = Duration(seconds: 8);

  // Current user state
  User? _currentUser;
  bool _isLoading = false;
  String? _error;

  // Getters for state
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;

  /// ===========================================================================
  /// CHECK AUTHENTICATION STATUS
  /// ===========================================================================
  /// Called on app startup to check if user is already logged in.
  ///
  /// FLOW:
  /// 1. Check if JWT token exists in secure storage
  /// 2. If exists, load user data from storage
  /// 3. Optionally validate token with server (for production)
  /// 4. Return true if authenticated, false otherwise
  /// ===========================================================================
  Future<bool> checkAuthStatus() async {
    try {
      _isLoading = true;
      notifyListeners();

      // Read token from secure storage
      final token = await _storage.read(key: _tokenKey);

      if (token == null) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Read cached user data
      final userJson = await _storage.read(key: _userKey);
      if (userJson != null) {
        _currentUser = User.fromJson(jsonDecode(userJson));
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = 'Failed to check authentication status';
      notifyListeners();
      return false;
    }
  }

  /// ===========================================================================
  /// USER LOGIN
  /// ===========================================================================
  /// Authenticates user with email and password.
  ///
  /// PARAMETERS:
  /// - email: User's email address
  /// - password: User's password (sent securely, never stored locally)
  ///
  /// FLOW:
  /// 1. Send POST request to /api/auth/login
  /// 2. Server validates credentials against database
  /// 3. If valid, server returns JWT token and user data
  /// 4. Store token securely on device
  /// 5. Update app state with user data
  ///
  /// RETURNS:
  /// - AuthResponse with success status, token, user, or error message
  /// ===========================================================================
  Future<AuthResponse> login(String email, String password) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Prepare request body
      final body = jsonEncode({
        'email': email.trim().toLowerCase(),
        'password': password,
      });

      final candidateBaseUrls = await _backendUrlService.getCandidateBaseUrls();
      AuthResponse? lastAuthResponse;

      for (final baseUrl in candidateBaseUrls) {
        try {
          final response = await http
              .post(
                Uri.parse('$baseUrl${ApiConfig.loginEndpoint}'),
                headers: ApiConfig.headers,
                body: body,
              )
              .timeout(_authAttemptTimeout);

          final data = jsonDecode(response.body);
          final authResponse = AuthResponse.fromJson(data);

          if (response.statusCode == 200 && authResponse.success) {
            // Persist URL only when authentication endpoint is confirmed.
            await _backendUrlService.setActiveBaseUrl(baseUrl);

            if (authResponse.token != null) {
              await _storage.write(key: _tokenKey, value: authResponse.token);
            }

            if (authResponse.user != null) {
              await _storage.write(
                key: _userKey,
                value: jsonEncode(authResponse.user!.toJson()),
              );
              _currentUser = authResponse.user;
            }

            _isLoading = false;
            notifyListeners();
            return authResponse;
          }

          // Try next candidate when route does not exist on this host.
          if (response.statusCode == 404 || response.statusCode == 405) {
            continue;
          }

          // Reached API but credentials/validation failed: return immediately.
          if (response.statusCode >= 400 && response.statusCode < 500) {
            await _backendUrlService.setActiveBaseUrl(baseUrl);
            _isLoading = false;
            _error = authResponse.message ?? 'Login failed';
            notifyListeners();
            return authResponse;
          }

          lastAuthResponse = authResponse;
        } catch (_) {
          continue;
        }
      }

      _isLoading = false;
      _error =
          lastAuthResponse?.message ??
          'Network error. Please check your connection.';
      notifyListeners();
      return lastAuthResponse ?? AuthResponse.error(_error!);
    } catch (e) {
      _isLoading = false;
      _error = 'Network error. Please check your connection.';
      notifyListeners();
      return AuthResponse.error(_error!);
    }
  }

  /// ===========================================================================
  /// USER REGISTRATION
  /// ===========================================================================
  /// Creates a new user account.
  ///
  /// PARAMETERS:
  /// - name: User's full name
  /// - email: User's email address (must be unique)
  /// - password: User's password (will be hashed on server)
  ///
  /// FLOW:
  /// 1. Send POST request to /api/auth/register
  /// 2. Server validates data (email format, password strength)
  /// 3. Server checks if email already exists
  /// 4. If valid, server hashes password and creates user
  /// 5. Server returns JWT token and user data
  /// 6. Auto-login user after successful registration
  ///
  /// RETURNS:
  /// - AuthResponse with success status, token, user, or error message
  /// ===========================================================================
  Future<AuthResponse> register(
    String name,
    String email,
    String password,
  ) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Prepare request body
      final body = jsonEncode({
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      });

      final candidateBaseUrls = await _backendUrlService.getCandidateBaseUrls();
      AuthResponse? lastAuthResponse;

      for (final baseUrl in candidateBaseUrls) {
        try {
          final response = await http
              .post(
                Uri.parse('$baseUrl${ApiConfig.registerEndpoint}'),
                headers: ApiConfig.headers,
                body: body,
              )
              .timeout(_authAttemptTimeout);

          final data = jsonDecode(response.body);
          final authResponse = AuthResponse.fromJson(data);

          if (response.statusCode == 201 && authResponse.success) {
            // Persist URL only when authentication endpoint is confirmed.
            await _backendUrlService.setActiveBaseUrl(baseUrl);

            if (authResponse.token != null) {
              await _storage.write(key: _tokenKey, value: authResponse.token);
            }

            if (authResponse.user != null) {
              await _storage.write(
                key: _userKey,
                value: jsonEncode(authResponse.user!.toJson()),
              );
              _currentUser = authResponse.user;
            }

            _isLoading = false;
            notifyListeners();
            return authResponse;
          }

          // Try next candidate when route does not exist on this host.
          if (response.statusCode == 404 || response.statusCode == 405) {
            continue;
          }

          if (response.statusCode >= 400 && response.statusCode < 500) {
            await _backendUrlService.setActiveBaseUrl(baseUrl);
            _isLoading = false;
            _error = authResponse.message ?? 'Registration failed';
            notifyListeners();
            return authResponse;
          }

          lastAuthResponse = authResponse;
        } catch (_) {
          continue;
        }
      }

      _isLoading = false;
      _error =
          lastAuthResponse?.message ??
          'Network error. Please check your connection.';
      notifyListeners();
      return lastAuthResponse ?? AuthResponse.error(_error!);
    } catch (e) {
      _isLoading = false;
      _error = 'Network error. Please check your connection.';
      notifyListeners();
      return AuthResponse.error(_error!);
    }
  }

  /// ===========================================================================
  /// USER LOGOUT
  /// ===========================================================================
  /// Clears user session and removes stored credentials.
  ///
  /// FLOW:
  /// 1. Clear JWT token from secure storage
  /// 2. Clear cached user data
  /// 3. Reset current user state
  /// 4. Notify listeners to update UI
  /// ===========================================================================
  Future<void> logout() async {
    try {
      // Clear secure storage
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _userKey);

      // Reset state
      _currentUser = null;
      _error = null;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to logout';
      notifyListeners();
    }
  }

  /// ===========================================================================
  /// GET JWT TOKEN
  /// ===========================================================================
  /// Retrieves the stored JWT token for authenticated API calls.
  /// Used when making requests to protected endpoints.
  /// ===========================================================================
  Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  /// Clear any error messages
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
