/// =============================================================================
/// TRANSFER PROGRESS MODEL
/// =============================================================================
///
/// Tracks the state and progress of a file transfer operation.
///
/// FIELDS:
/// - fileId: Unique identifier for the transfer
/// - fileName: Name of the file being transferred
/// - totalBytes: Total file size in bytes
/// - transferredBytes: Bytes transferred so far
/// - status: Current transfer status
/// - speed: Transfer speed in bytes/second
/// - error: Error message if failed
///
/// STATES:
/// - pending: Transfer queued
/// - connecting: Establishing connection
/// - transferring: File data being transferred
/// - completed: Transfer finished successfully
/// - failed: Transfer failed with error
/// - cancelled: Transfer cancelled by user
/// =============================================================================
library;

enum TransferStatus {
  pending,
  connecting,
  transferring,
  completed,
  failed,
  cancelled,
}

class TransferProgress {
  final String fileId;
  final String fileName;
  final int totalBytes;
  int transferredBytes;
  TransferStatus status;
  double speed; // bytes per second
  String? error;
  DateTime startTime;
  DateTime? endTime;
  final String transferType; // 'send' or 'receive'
  final String peerDevice;

  TransferProgress({
    required this.fileId,
    required this.fileName,
    required this.totalBytes,
    this.transferredBytes = 0,
    this.status = TransferStatus.pending,
    this.speed = 0,
    this.error,
    DateTime? startTime,
    this.endTime,
    required this.transferType,
    required this.peerDevice,
  }) : startTime = startTime ?? DateTime.now();

  /// Calculate progress percentage (0.0 to 1.0)
  double get progress {
    if (totalBytes == 0) return 0;
    return transferredBytes / totalBytes;
  }

  /// Get progress as percentage string
  String get progressPercent {
    return '${(progress * 100).toStringAsFixed(1)}%';
  }

  /// Get formatted transferred size
  String get formattedTransferred {
    return _formatBytes(transferredBytes);
  }

  /// Get formatted total size
  String get formattedTotal {
    return _formatBytes(totalBytes);
  }

  /// Get formatted speed
  String get formattedSpeed {
    if (speed < 1024) return '${speed.toStringAsFixed(0)} B/s';
    if (speed < 1024 * 1024) return '${(speed / 1024).toStringAsFixed(1)} KB/s';
    return '${(speed / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  }

  /// Get estimated time remaining
  String get estimatedTimeRemaining {
    if (speed <= 0 || status != TransferStatus.transferring) return '--:--';

    final remainingBytes = totalBytes - transferredBytes;
    final remainingSeconds = remainingBytes / speed;

    if (remainingSeconds < 60) {
      return '${remainingSeconds.toStringAsFixed(0)}s';
    } else if (remainingSeconds < 3600) {
      final minutes = (remainingSeconds / 60).floor();
      final seconds = (remainingSeconds % 60).floor();
      return '${minutes}m ${seconds}s';
    } else {
      final hours = (remainingSeconds / 3600).floor();
      final minutes = ((remainingSeconds % 3600) / 60).floor();
      return '${hours}h ${minutes}m';
    }
  }

  /// Get elapsed time
  Duration get elapsedTime {
    final end = endTime ?? DateTime.now();
    return end.difference(startTime);
  }

  /// Get formatted elapsed time
  String get formattedElapsedTime {
    final elapsed = elapsedTime;
    if (elapsed.inSeconds < 60) {
      return '${elapsed.inSeconds}s';
    } else if (elapsed.inMinutes < 60) {
      return '${elapsed.inMinutes}m ${elapsed.inSeconds % 60}s';
    } else {
      return '${elapsed.inHours}h ${elapsed.inMinutes % 60}m';
    }
  }

  /// Check if transfer is active
  bool get isActive {
    return status == TransferStatus.pending ||
        status == TransferStatus.connecting ||
        status == TransferStatus.transferring;
  }

  /// Check if transfer is complete (success or failure)
  bool get isDone {
    return status == TransferStatus.completed ||
        status == TransferStatus.failed ||
        status == TransferStatus.cancelled;
  }

  /// Get status display text
  String get statusText {
    switch (status) {
      case TransferStatus.pending:
        return 'Waiting...';
      case TransferStatus.connecting:
        return 'Connecting...';
      case TransferStatus.transferring:
        return 'Transferring...';
      case TransferStatus.completed:
        return 'Completed';
      case TransferStatus.failed:
        return 'Failed';
      case TransferStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Get status icon
  String get statusIcon {
    switch (status) {
      case TransferStatus.pending:
        return '⏳';
      case TransferStatus.connecting:
        return '🔗';
      case TransferStatus.transferring:
        return '📤';
      case TransferStatus.completed:
        return '✅';
      case TransferStatus.failed:
        return '❌';
      case TransferStatus.cancelled:
        return '🚫';
    }
  }

  /// Update progress with new bytes
  void updateProgress(int newTransferredBytes, {double? newSpeed}) {
    transferredBytes = newTransferredBytes;
    if (newSpeed != null) {
      speed = newSpeed;
    }
  }

  /// Mark as completed
  void complete() {
    status = TransferStatus.completed;
    transferredBytes = totalBytes;
    endTime = DateTime.now();
  }

  /// Mark as failed
  void fail(String errorMessage) {
    status = TransferStatus.failed;
    error = errorMessage;
    endTime = DateTime.now();
  }

  /// Mark as cancelled
  void cancel() {
    status = TransferStatus.cancelled;
    endTime = DateTime.now();
  }

  /// Format bytes to human-readable string
  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Create a copy with updated fields
  TransferProgress copyWith({
    String? fileId,
    String? fileName,
    int? totalBytes,
    int? transferredBytes,
    TransferStatus? status,
    double? speed,
    String? error,
    DateTime? startTime,
    DateTime? endTime,
    String? transferType,
    String? peerDevice,
  }) {
    return TransferProgress(
      fileId: fileId ?? this.fileId,
      fileName: fileName ?? this.fileName,
      totalBytes: totalBytes ?? this.totalBytes,
      transferredBytes: transferredBytes ?? this.transferredBytes,
      status: status ?? this.status,
      speed: speed ?? this.speed,
      error: error ?? this.error,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      transferType: transferType ?? this.transferType,
      peerDevice: peerDevice ?? this.peerDevice,
    );
  }

  @override
  String toString() {
    return 'TransferProgress(file: $fileName, progress: $progressPercent, status: $statusText)';
  }
}
