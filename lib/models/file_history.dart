/// =============================================================================
/// FILE HISTORY MODEL
/// =============================================================================
/// 
/// Data model representing a file transfer history entry.
/// 
/// FIELDS:
/// - id: Unique identifier from MongoDB
/// - fileName: Name of the transferred file
/// - fileSize: Size in bytes
/// - fileType: MIME type or extension
/// - transferType: 'sent' or 'received'
/// - status: 'completed', 'failed', or 'cancelled'
/// - peerDevice: Name of the peer device
/// - transferDateTime: When the transfer occurred
/// 
/// VIVA QUESTIONS:
/// Q: What is a model class in Flutter?
/// A: A model class represents structured data. It typically includes
///    a factory constructor for JSON parsing and a toJson method.
/// =============================================================================
library;

class FileHistory {
  final String id;
  final String fileName;
  final int fileSize;
  final String fileType;
  final String transferType;
  final String status;
  final String? peerDevice;
  final DateTime transferDateTime;

  FileHistory({
    required this.id,
    required this.fileName,
    required this.fileSize,
    required this.fileType,
    required this.transferType,
    required this.status,
    this.peerDevice,
    required this.transferDateTime,
  });

  /// Factory constructor to create FileHistory from JSON
  factory FileHistory.fromJson(Map<String, dynamic> json) {
    return FileHistory(
      id: json['_id'] ?? '',
      fileName: json['fileName'] ?? 'Unknown',
      fileSize: json['fileSize'] ?? 0,
      fileType: json['fileType'] ?? 'unknown',
      transferType: json['transferType'] ?? 'sent',
      status: json['status'] ?? 'completed',
      peerDevice: json['peerDevice'],
      transferDateTime: DateTime.parse(
        json['transferDateTime'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  /// Convert FileHistory to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'fileName': fileName,
      'fileSize': fileSize,
      'fileType': fileType,
      'transferType': transferType,
      'status': status,
      'peerDevice': peerDevice,
    };
  }

  /// Get human-readable file size
  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    if (fileSize < 1024 * 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Get icon based on file type
  String get fileIcon {
    final type = fileType.toLowerCase();
    if (type.contains('image')) return '🖼️';
    if (type.contains('video')) return '🎬';
    if (type.contains('audio')) return '🎵';
    if (type.contains('pdf')) return '📄';
    if (type.contains('document') || type.contains('word')) return '📝';
    if (type.contains('zip') || type.contains('rar')) return '📦';
    return '📁';
  }

  /// Get formatted date string
  String get formattedDate {
    final now = DateTime.now();
    final diff = now.difference(transferDateTime);
    
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    
    return '${transferDateTime.day}/${transferDateTime.month}/${transferDateTime.year}';
  }
}
