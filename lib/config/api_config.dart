/// =============================================================================
/// API CONFIGURATION
/// =============================================================================
///
/// This file contains all API-related configuration constants.
///
/// PURPOSE:
/// - Centralize API URLs for easy maintenance
/// - Switch between development and production environments
/// - Define API endpoints in one place
///
/// USAGE IN VIVA:
/// Q: Why use a separate config file for API URLs?
/// A: Centralization makes it easy to change URLs when moving from
///    development to production, and ensures consistency across the app.
/// =============================================================================
library;

class ApiConfig {
  // Private constructor to prevent instantiation
  ApiConfig._();

  /// Base URL for the backend server
  ///
  /// For development:
  /// - Android Emulator: Use 10.0.2.2 (localhost alias for emulator)
  /// - Physical Device: Use your computer's IP address (e.g., 192.168.1.100)
  /// - iOS Simulator: Use localhost or 127.0.0.1
  ///
  /// For production: Use actual server URL (e.g., https://api.easyshare.com)
  static const String baseUrl = 'http://192.168.40.204:5000';

  /// Authentication endpoints
  static const String loginEndpoint = '/api/auth/login';
  static const String registerEndpoint = '/api/auth/register';
  static const String profileEndpoint = '/api/user/profile';

  /// File history endpoints
  static const String historyEndpoint = '/api/history';
  static const String historyStatsEndpoint = '/api/history/stats';

  /// Full URLs (convenience getters)
  static String get loginUrl => '$baseUrl$loginEndpoint';
  static String get registerUrl => '$baseUrl$registerEndpoint';
  static String get profileUrl => '$baseUrl$profileEndpoint';
  static String get historyUrl => '$baseUrl$historyEndpoint';
  static String get historyStatsUrl => '$baseUrl$historyStatsEndpoint';

  /// Get history by ID URL
  static String historyByIdUrl(String id) => '$baseUrl$historyEndpoint/$id';

  /// Request timeout duration
  static const Duration requestTimeout = Duration(seconds: 30);

  /// HTTP Headers
  static Map<String, String> get headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Authenticated headers (with JWT token)
  static Map<String, String> authHeaders(String token) => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token',
  };

  /// ==========================================================================
  /// FILE TRANSFER CONFIGURATION
  /// ==========================================================================

  /// Default port for local HTTP file transfer server
  static const int fileTransferPort = 8080;

  /// UDP broadcast port for device discovery
  static const int discoveryPort = 8888;

  /// Maximum file size allowed (500 MB)
  static const int maxFileSize = 500 * 1024 * 1024;

  /// Device discovery broadcast interval (seconds)
  static const int discoveryBroadcastInterval = 2;

  /// Device discovery timeout (seconds)
  static const int discoveryTimeout = 10;

  /// File transfer chunk size (64 KB)
  static const int transferChunkSize = 64 * 1024;
}
