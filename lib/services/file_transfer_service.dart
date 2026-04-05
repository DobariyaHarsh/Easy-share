/// =============================================================================
/// FILE TRANSFER SERVICE
/// =============================================================================
///
/// Handles peer-to-peer file transfer between devices on local network.
///
/// ARCHITECTURE:
/// - Sender: Uses HTTP client to upload files via multipart request
/// - Receiver: Runs lightweight HTTP server to accept incoming files
///
/// FLOW (Send):
/// 1. Select files using file picker
/// 2. Connect to receiver's HTTP server
/// 3. Upload files via multipart POST request
/// 4. Track progress and report completion
/// 5. Save metadata to backend
///
/// FLOW (Receive):
/// 1. Start local HTTP server
/// 2. Broadcast presence for discovery
/// 3. Accept incoming file uploads
/// 4. Save files to local storage
/// 5. Save metadata to backend
///
/// USAGE IN VIVA:
/// Q: Why use HTTP for file transfer instead of raw sockets?
/// A: HTTP provides built-in support for multipart uploads, progress tracking,
///    error handling, and works reliably across different network configurations.
///
/// Q: What is multipart/form-data?
/// A: A MIME type used to upload files via HTTP. It splits the request body
///    into multiple parts, each containing a file or form field.
/// =============================================================================
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shelf/shelf.dart' as shelf;
import 'package:shelf/shelf_io.dart' as shelf_io;
import '../config/api_config.dart';
import '../models/discovered_device.dart';
import '../models/transfer_file.dart';
import '../models/transfer_progress.dart';
import 'history_service.dart';

/// Callback for transfer progress updates
typedef TransferProgressCallback = void Function(TransferProgress progress);

/// Callback for received file
typedef FileReceivedCallback =
    void Function(String filePath, TransferFile fileInfo);

class FileTransferService extends ChangeNotifier {
  // Singleton instance
  static final FileTransferService _instance = FileTransferService._internal();
  factory FileTransferService() => _instance;
  FileTransferService._internal();

  // Server state
  HttpServer? _server;
  bool _isServerRunning = false;
  int _serverPort = ApiConfig.fileTransferPort;

  // Transfer tracking
  final Map<String, TransferProgress> _activeTransfers = {};
  final List<TransferProgress> _transferHistory = [];

  // Callbacks
  TransferProgressCallback? onProgressUpdate;
  FileReceivedCallback? onFileReceived;

  // History service for saving metadata
  final HistoryService _historyService = HistoryService();

  // Getters
  bool get isServerRunning => _isServerRunning;
  int get serverPort => _serverPort;
  List<TransferProgress> get activeTransfers =>
      _activeTransfers.values.toList();
  List<TransferProgress> get transferHistory =>
      List.unmodifiable(_transferHistory);

  // ===========================================================================
  // FILE RECEIVING (HTTP SERVER)
  // ===========================================================================

  /// Start the local HTTP server to receive files
  Future<bool> startServer({int? port}) async {
    if (_isServerRunning) {
      debugPrint('Server already running on port $_serverPort');
      return true;
    }

    _serverPort = port ?? ApiConfig.fileTransferPort;

    try {
      // Create the shelf handler with CORS support
      final handler = const shelf.Pipeline()
          .addMiddleware(_corsHeaders())
          .addMiddleware(shelf.logRequests())
          .addHandler(_handleRequest);

      // Start the server
      _server = await shelf_io.serve(
        handler,
        InternetAddress.anyIPv4,
        _serverPort,
      );

      _isServerRunning = true;
      notifyListeners();

      debugPrint('File transfer server started on port $_serverPort');
      return true;
    } catch (e) {
      debugPrint('Error starting server: $e');

      // Try alternate ports if default fails
      if (_serverPort == ApiConfig.fileTransferPort) {
        for (int p = _serverPort + 1; p < _serverPort + 10; p++) {
          try {
            final handler = const shelf.Pipeline()
                .addMiddleware(shelf.logRequests())
                .addHandler(_handleRequest);

            _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, p);
            _serverPort = p;
            _isServerRunning = true;
            notifyListeners();
            debugPrint('File transfer server started on alternate port $p');
            return true;
          } catch (e2) {
            continue;
          }
        }
      }
      return false;
    }
  }

  /// CORS middleware to allow web browsers to access the server
  static shelf.Middleware _corsHeaders() {
    return shelf.createMiddleware(
      requestHandler: (shelf.Request request) {
        // Handle OPTIONS requests for CORS preflight
        if (request.method == 'OPTIONS') {
          return shelf.Response.ok(
            '',
            headers: {
              'Access-Control-Allow-Origin': '*',
              'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
              'Access-Control-Allow-Headers': 'Content-Type, Authorization',
            },
          );
        }
        return null;
      },
      responseHandler: (shelf.Response response) {
        // Add CORS headers to all responses
        return response.change(
          headers: {
            'Access-Control-Allow-Origin': '*',
            'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
            'Access-Control-Allow-Headers': 'Content-Type, Authorization',
          },
        );
      },
    );
  }

  /// Handle incoming HTTP requests
  Future<shelf.Response> _handleRequest(shelf.Request request) async {
    // Health check endpoint
    if (request.method == 'GET' && request.url.path == 'health') {
      return shelf.Response.ok(
        jsonEncode({'status': 'ready', 'port': _serverPort}),
        headers: {'Content-Type': 'application/json'},
      );
    }

    // File upload endpoint
    if (request.method == 'POST' && request.url.path == 'upload') {
      return _handleFileUpload(request);
    }

    // Transfer status endpoint
    if (request.method == 'GET' && request.url.path.startsWith('status/')) {
      final transferId = request.url.path.substring(7);
      return _handleStatusCheck(transferId);
    }

    return shelf.Response.notFound('Endpoint not found');
  }

  /// Handle incoming file upload
  Future<shelf.Response> _handleFileUpload(shelf.Request request) async {
    try {
      final contentType = request.headers['content-type'] ?? '';

      if (!contentType.contains('multipart/form-data')) {
        return shelf.Response(400, body: 'Expected multipart/form-data');
      }

      // Parse multipart data
      final boundary = _extractBoundary(contentType);
      if (boundary == null) {
        return shelf.Response(400, body: 'Invalid boundary');
      }

      // Read the request body
      final bytes = await request.read().expand((x) => x).toList();
      final bodyBytes = Uint8List.fromList(bytes);

      // Parse multipart parts
      final result = await _parseMultipart(bodyBytes, boundary);

      if (result == null) {
        return shelf.Response(400, body: 'Failed to parse upload');
      }

      final fileName = result['fileName'] as String;
      final fileBytes = result['fileBytes'] as Uint8List;
      final senderDevice = result['senderDevice'] as String? ?? 'Unknown';

      // Validate file
      if (fileBytes.length > ApiConfig.maxFileSize) {
        return shelf.Response(413, body: 'File too large');
      }

      // Generate unique file path
      final savePath = await _getSaveFilePath(fileName);

      // Create transfer progress
      final transferId = DateTime.now().millisecondsSinceEpoch.toString();
      final progress = TransferProgress(
        fileId: transferId,
        fileName: fileName,
        totalBytes: fileBytes.length,
        transferredBytes: 0,
        status: TransferStatus.transferring,
        transferType: 'receive',
        peerDevice: senderDevice,
      );

      _activeTransfers[transferId] = progress;
      notifyListeners();

      // Save file to disk (server only runs on native, not web)
      final file = File(savePath);
      await file.writeAsBytes(fileBytes);

      // Update progress
      progress.transferredBytes = fileBytes.length;
      progress.complete();
      _activeTransfers.remove(transferId);
      _transferHistory.add(progress);
      notifyListeners();

      // Notify callback - create file info from known data
      final fileInfo = TransferFile.fromPlatformFile(
        fileName,
        fileBytes.length,
        filePath: savePath,
      );
      onFileReceived?.call(savePath, fileInfo);
      onProgressUpdate?.call(progress);

      // Save to backend
      await _saveToHistory(progress, fileInfo);

      debugPrint('File received and saved: $savePath');

      return shelf.Response.ok(
        jsonEncode({
          'success': true,
          'message': 'File received successfully',
          'transferId': transferId,
          'fileName': fileName,
          'savedPath': savePath,
        }),
        headers: {'Content-Type': 'application/json'},
      );
    } catch (e) {
      debugPrint('Error handling upload: $e');
      return shelf.Response.internalServerError(body: 'Upload failed: $e');
    }
  }

  /// Extract boundary from content-type header
  String? _extractBoundary(String contentType) {
    final match = RegExp(r'boundary=(.+)').firstMatch(contentType);
    return match?.group(1);
  }

  /// Parse multipart form data
  Future<Map<String, dynamic>?> _parseMultipart(
    Uint8List data,
    String boundary,
  ) async {
    try {
      final boundaryBytes = utf8.encode('--$boundary');
      final parts = <Map<String, dynamic>>[];

      // Simple multipart parser
      final dataStr = utf8.decode(data, allowMalformed: true);
      final partStrings = dataStr.split('--$boundary');

      String? fileName;
      Uint8List? fileBytes;
      String? senderDevice;

      for (final partStr in partStrings) {
        if (partStr.trim().isEmpty || partStr.trim() == '--') continue;

        // Find headers and body separator
        final headerEndIndex = partStr.indexOf('\r\n\r\n');
        if (headerEndIndex == -1) continue;

        final headers = partStr.substring(0, headerEndIndex);

        // Check for file content disposition
        if (headers.contains('name="file"') ||
            headers.contains('name=\"file\"')) {
          // Extract filename
          final filenameMatch = RegExp(
            r'filename="([^"]+)"',
          ).firstMatch(headers);
          fileName = filenameMatch?.group(1) ?? 'received_file';

          // Get file content (binary safe)
          final headerBytes = utf8.encode(
            partStr.substring(0, headerEndIndex + 4),
          );
          final startIndex = _findSequenceIndex(data, headerBytes);
          if (startIndex != -1) {
            final contentStart = startIndex + headerBytes.length;
            final endBoundary = utf8.encode('\r\n--$boundary');
            final contentEnd = _findSequenceIndex(
              data,
              endBoundary,
              contentStart,
            );
            if (contentEnd != -1) {
              fileBytes = data.sublist(contentStart, contentEnd);
            }
          }
        }

        // Check for sender device
        if (headers.contains('name="senderDevice"')) {
          final bodyStart = headerEndIndex + 4;
          final body = partStr.substring(bodyStart).trim();
          senderDevice = body.split('\r\n').first;
        }
      }

      if (fileName != null && fileBytes != null) {
        return {
          'fileName': fileName,
          'fileBytes': fileBytes,
          'senderDevice': senderDevice,
        };
      }

      return null;
    } catch (e) {
      debugPrint('Error parsing multipart: $e');
      return null;
    }
  }

  /// Find byte sequence in data
  int _findSequenceIndex(Uint8List data, List<int> sequence, [int start = 0]) {
    for (int i = start; i <= data.length - sequence.length; i++) {
      bool found = true;
      for (int j = 0; j < sequence.length; j++) {
        if (data[i + j] != sequence[j]) {
          found = false;
          break;
        }
      }
      if (found) return i;
    }
    return -1;
  }

  /// Handle transfer status check
  shelf.Response _handleStatusCheck(String transferId) {
    final progress = _activeTransfers[transferId];
    if (progress != null) {
      return shelf.Response.ok(
        jsonEncode({
          'transferId': transferId,
          'status': progress.status.name,
          'progress': progress.progress,
          'transferredBytes': progress.transferredBytes,
          'totalBytes': progress.totalBytes,
        }),
        headers: {'Content-Type': 'application/json'},
      );
    }
    return shelf.Response.notFound('Transfer not found');
  }

  /// Get unique file path for saving
  Future<String> _getSaveFilePath(String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final easyShareDir = Directory('${directory.path}/EasyShare/Received');

    if (!await easyShareDir.exists()) {
      await easyShareDir.create(recursive: true);
    }

    // Check for existing file and add suffix if needed
    String filePath = '${easyShareDir.path}/$fileName';
    int counter = 1;

    while (await File(filePath).exists()) {
      final nameParts = fileName.split('.');
      if (nameParts.length > 1) {
        final ext = nameParts.removeLast();
        final name = nameParts.join('.');
        filePath = '${easyShareDir.path}/${name}_$counter.$ext';
      } else {
        filePath = '${easyShareDir.path}/${fileName}_$counter';
      }
      counter++;
    }

    return filePath;
  }

  /// Stop the file transfer server
  Future<void> stopServer() async {
    await _server?.close();
    _server = null;
    _isServerRunning = false;
    notifyListeners();
    debugPrint('File transfer server stopped');
  }

  // ===========================================================================
  // FILE SENDING (HTTP CLIENT)
  // ===========================================================================

  /// Send files to a discovered device
  Future<List<TransferProgress>> sendFiles({
    required DiscoveredDevice targetDevice,
    required List<TransferFile> files,
    required String senderName,
  }) async {
    final results = <TransferProgress>[];

    for (final file in files) {
      final progress = await sendFile(
        targetDevice: targetDevice,
        file: file,
        senderName: senderName,
      );
      results.add(progress);
    }

    return results;
  }

  /// Send a single file to a device
  Future<TransferProgress> sendFile({
    required DiscoveredDevice targetDevice,
    required TransferFile file,
    required String senderName,
  }) async {
    final transferId = DateTime.now().millisecondsSinceEpoch.toString();
    final progress = TransferProgress(
      fileId: transferId,
      fileName: file.name,
      totalBytes: file.size,
      transferType: 'send',
      peerDevice: targetDevice.name,
      status: TransferStatus.connecting,
    );

    _activeTransfers[transferId] = progress;
    notifyListeners();
    onProgressUpdate?.call(progress);

    try {
      // Check if target is reachable
      final healthUrl = '${targetDevice.fullAddress}/health';
      final healthResponse = await http
          .get(Uri.parse(healthUrl))
          .timeout(const Duration(seconds: 5));

      if (healthResponse.statusCode != 200) {
        throw Exception('Target device not ready');
      }

      progress.status = TransferStatus.transferring;
      notifyListeners();
      onProgressUpdate?.call(progress);

      // Read file bytes - handle web vs native
      Uint8List fileData;
      if (kIsWeb) {
        // On web, use bytes from TransferFile
        if (file.bytes == null) {
          throw Exception('File bytes not available on web');
        }
        fileData = file.bytes!;
      } else {
        // On native platforms, read from file path
        fileData = await File(file.path).readAsBytes();
      }

      // Validate file size
      if (fileData.length > ApiConfig.maxFileSize) {
        throw Exception('File exceeds maximum size limit');
      }

      // Create multipart request
      final uri = Uri.parse('${targetDevice.fullAddress}/upload');
      final request = http.MultipartRequest('POST', uri);

      // Add file
      request.files.add(
        http.MultipartFile.fromBytes('file', fileData, filename: file.name),
      );

      // Add sender device info
      request.fields['senderDevice'] = senderName;

      // Send with progress tracking
      final streamedResponse = await _sendWithProgress(
        request,
        progress,
        fileData.length,
      );

      // Check response
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        progress.complete();
        debugPrint('File sent successfully: ${file.name}');
      } else {
        throw Exception(
          'Server returned ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      progress.fail(e.toString());
      debugPrint('Error sending file: $e');
    }

    _activeTransfers.remove(transferId);
    _transferHistory.add(progress);
    notifyListeners();
    onProgressUpdate?.call(progress);

    // Save to backend
    await _saveToHistory(progress, file);

    return progress;
  }

  /// Send request with progress tracking
  Future<http.StreamedResponse> _sendWithProgress(
    http.MultipartRequest request,
    TransferProgress progress,
    int totalSize,
  ) async {
    // Note: The http package doesn't support upload progress out of the box
    // For production, consider using dio package for better progress tracking

    final response = await request.send();

    // Simulate progress for now (actual progress requires custom implementation)
    int sent = 0;
    final chunkSize = ApiConfig.transferChunkSize;
    final startTime = DateTime.now();

    while (sent < totalSize) {
      await Future.delayed(const Duration(milliseconds: 50));
      sent = (sent + chunkSize).clamp(0, totalSize);

      final elapsed = DateTime.now().difference(startTime).inMilliseconds;
      final speed = elapsed > 0 ? (sent / elapsed) * 1000.0 : 0.0;

      progress.updateProgress(sent, newSpeed: speed);
      notifyListeners();
      onProgressUpdate?.call(progress);
    }

    return response;
  }

  /// Cancel an active transfer
  void cancelTransfer(String transferId) {
    final progress = _activeTransfers[transferId];
    if (progress != null) {
      progress.cancel();
      _activeTransfers.remove(transferId);
      _transferHistory.add(progress);
      notifyListeners();
      onProgressUpdate?.call(progress);
    }
  }

  // ===========================================================================
  // HISTORY SYNC
  // ===========================================================================

  /// Save transfer to backend history
  Future<void> _saveToHistory(
    TransferProgress progress,
    TransferFile file,
  ) async {
    try {
      final status = progress.status == TransferStatus.completed
          ? 'success'
          : progress.status == TransferStatus.cancelled
          ? 'cancelled'
          : 'failed';

      await _historyService.createHistory(
        fileName: file.name,
        fileSize: file.size,
        fileType: file.fileTypeCategory,
        transferType: progress.transferType,
        status: status,
        peerDevice: progress.peerDevice,
      );

      debugPrint('Transfer saved to history');
    } catch (e) {
      debugPrint('Error saving to history: $e');
    }
  }

  /// Clear transfer history
  void clearHistory() {
    _transferHistory.clear();
    notifyListeners();
  }

  /// Get transfers by status
  List<TransferProgress> getTransfersByStatus(TransferStatus status) {
    return _transferHistory.where((t) => t.status == status).toList();
  }

  @override
  void dispose() {
    stopServer();
    super.dispose();
  }
}
