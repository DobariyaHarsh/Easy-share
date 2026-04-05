/// =============================================================================
/// HISTORY SERVICE - File Transfer History API Calls
/// =============================================================================
///
/// Handles all file transfer history API requests:
/// - Create new history entry
/// - Get all history entries
/// - Get single history entry
/// - Delete history entry
/// - Clear all history
/// - Get transfer statistics
///
/// VIVA QUESTIONS:
/// Q: Why store file history on server instead of locally?
/// A: Server storage allows syncing across devices, backup, and analytics.
///    Also maintains history when app is reinstalled.
///
/// Q: What is pagination and why use it?
/// A: Pagination limits results per page to improve performance.
///    Large datasets can crash the app or slow down loading.
/// =============================================================================
library;

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';
import '../models/file_history.dart';
import 'backend_url_service.dart';

class HistoryService {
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
  // CREATE HISTORY ENTRY
  // ===========================================================================

  /// Creates a new file transfer history entry
  Future<Map<String, dynamic>> createHistory({
    required String fileName,
    required int fileSize,
    required String fileType,
    required String transferType, // 'sent' or 'received'
    required String status, // 'completed', 'failed', 'cancelled'
    String? peerDevice,
  }) async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http.post(
        Uri.parse('$baseUrl/api/history'),
        headers: headers,
        body: json.encode({
          'fileName': fileName,
          'fileSize': fileSize,
          'fileType': fileType,
          'transferType': transferType,
          'status': status,
          'peerDevice': peerDevice,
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
  // GET ALL HISTORY
  // ===========================================================================

  /// Fetches paginated file transfer history
  ///
  /// [page] - Page number (default: 1)
  /// [limit] - Items per page (default: 20)
  /// [transferType] - Filter by 'sent' or 'received'
  Future<Map<String, dynamic>> getHistory({
    int page = 1,
    int limit = 20,
    String? transferType,
  }) async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      String url = '$baseUrl/api/history?page=$page&limit=$limit';
      if (transferType != null) {
        url += '&transferType=$transferType';
      }

      final response = await http.get(Uri.parse(url), headers: headers);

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
  // GET HISTORY BY ID
  // ===========================================================================

  /// Fetches a single history entry by ID
  Future<Map<String, dynamic>> getHistoryById(String id) async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/api/history/$id'),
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
  // DELETE HISTORY ENTRY
  // ===========================================================================

  /// Deletes a single history entry
  Future<Map<String, dynamic>> deleteHistory(String id) async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http.delete(
        Uri.parse('$baseUrl/api/history/$id'),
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
  // CLEAR ALL HISTORY
  // ===========================================================================

  /// Deletes all history entries for the current user
  Future<Map<String, dynamic>> clearAllHistory() async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http.delete(
        Uri.parse('$baseUrl/api/history'),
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
  // GET TRANSFER STATISTICS
  // ===========================================================================

  /// Gets transfer statistics (total sent, received, data volume)
  Future<Map<String, dynamic>> getStats() async {
    try {
      final baseUrl = await _getBaseUrl();
      final headers = await _getAuthHeaders();

      final response = await http.get(
        Uri.parse('$baseUrl/api/history/stats'),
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
}
