/// =============================================================================
/// TRANSFER FILE MODEL
/// =============================================================================
///
/// Represents a file selected for transfer.
///
/// FIELDS:
/// - name: File name with extension
/// - path: Full file path on device
/// - size: File size in bytes
/// - mimeType: MIME type of the file
/// - extension: File extension
///
/// USAGE:
/// Used by FileTransferService to track files being sent/received.
/// =============================================================================
library;

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;

class TransferFile {
  final String name;
  final String path;
  final int size;
  final String mimeType;
  final String extension;
  final Uint8List? bytes; // For web platform

  TransferFile({
    required this.name,
    required this.path,
    required this.size,
    required this.mimeType,
    required this.extension,
    this.bytes,
  });

  /// Create from file path (non-web only)
  factory TransferFile.fromPath(String filePath) {
    if (kIsWeb) {
      throw UnsupportedError('fromPath is not supported on web');
    }
    final file = File(filePath);
    // Use RegExp to split by both / and \ for cross-platform compatibility
    final name = filePath.split(RegExp(r'[\\/]')).last;
    final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';

    return TransferFile(
      name: name,
      path: filePath,
      size: file.existsSync() ? file.lengthSync() : 0,
      mimeType: _getMimeType(ext),
      extension: ext,
    );
  }

  /// Create from file picker result (works on all platforms)
  factory TransferFile.fromPlatformFile(
    String fileName,
    int fileSize, {
    String? filePath,
    Uint8List? bytes,
  }) {
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';

    return TransferFile(
      name: fileName,
      path: filePath ?? '', // Empty on web
      size: fileSize,
      mimeType: _getMimeType(ext),
      extension: ext,
      bytes: bytes,
    );
  }

  /// Create from JSON (received from sender)
  factory TransferFile.fromJson(Map<String, dynamic> json) {
    return TransferFile(
      name: json['name'] ?? 'unknown',
      path: json['path'] ?? '',
      size: json['size'] ?? 0,
      mimeType: json['mimeType'] ?? 'application/octet-stream',
      extension: json['extension'] ?? '',
    );
  }

  /// Convert to JSON for sending metadata
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'path': path,
      'size': size,
      'mimeType': mimeType,
      'extension': extension,
    };
  }

  /// Get MIME type from file extension
  static String _getMimeType(String ext) {
    final mimeTypes = {
      // Images
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'bmp': 'image/bmp',
      'svg': 'image/svg+xml',
      // Videos
      'mp4': 'video/mp4',
      'avi': 'video/x-msvideo',
      'mkv': 'video/x-matroska',
      'mov': 'video/quicktime',
      'wmv': 'video/x-ms-wmv',
      'flv': 'video/x-flv',
      'webm': 'video/webm',
      // Audio
      'mp3': 'audio/mpeg',
      'wav': 'audio/wav',
      'flac': 'audio/flac',
      'aac': 'audio/aac',
      'ogg': 'audio/ogg',
      'm4a': 'audio/mp4',
      // Documents
      'pdf': 'application/pdf',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx':
          'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'txt': 'text/plain',
      'csv': 'text/csv',
      'json': 'application/json',
      'xml': 'application/xml',
      'html': 'text/html',
      // Archives
      'zip': 'application/zip',
      'rar': 'application/x-rar-compressed',
      '7z': 'application/x-7z-compressed',
      'tar': 'application/x-tar',
      'gz': 'application/gzip',
      // APK
      'apk': 'application/vnd.android.package-archive',
    };

    return mimeTypes[ext.toLowerCase()] ?? 'application/octet-stream';
  }

  /// Get file type category for history
  String get fileTypeCategory {
    if (mimeType.startsWith('image/')) return 'image';
    if (mimeType.startsWith('video/')) return 'video';
    if (mimeType.startsWith('audio/')) return 'audio';
    if (mimeType.contains('pdf') ||
        mimeType.contains('document') ||
        mimeType.contains('word') ||
        mimeType.contains('sheet') ||
        mimeType.contains('presentation') ||
        mimeType.contains('text')) {
      return 'document';
    }
    if (extension == 'apk') return 'apk';
    return 'other';
  }

  /// Get human-readable file size
  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Get icon based on file type
  String get icon {
    if (mimeType.startsWith('image/')) return '🖼️';
    if (mimeType.startsWith('video/')) return '🎬';
    if (mimeType.startsWith('audio/')) return '🎵';
    if (mimeType.contains('pdf')) return '📄';
    if (mimeType.contains('document') || mimeType.contains('word')) return '📝';
    if (mimeType.contains('sheet') || mimeType.contains('excel')) return '📊';
    if (mimeType.contains('presentation') || mimeType.contains('powerpoint')) {
      return '📽️';
    }
    if (mimeType.contains('zip') ||
        mimeType.contains('rar') ||
        mimeType.contains('7z')) {
      return '📦';
    }
    if (extension == 'apk') return '📱';
    return '📁';
  }

  @override
  String toString() {
    return 'TransferFile(name: $name, size: $formattedSize, type: $mimeType)';
  }
}
