/// =============================================================================
/// DISCOVERED DEVICE MODEL
/// =============================================================================
///
/// Represents a device discovered on the local WiFi network.
///
/// FIELDS:
/// - id: Unique device identifier (UUID)
/// - name: Human-readable device name
/// - ipAddress: Device's IP address on local network
/// - port: Port number for file transfer server
/// - platform: Device platform (android/ios)
/// - isOnline: Whether device is currently reachable
///
/// USAGE:
/// Used by DeviceDiscoveryService to track available devices
/// for peer-to-peer file transfer.
/// =============================================================================
library;

class DiscoveredDevice {
  final String id;
  final String name;
  final String ipAddress;
  final int port;
  final String platform;
  final DateTime lastSeen;
  bool isOnline;

  DiscoveredDevice({
    required this.id,
    required this.name,
    required this.ipAddress,
    required this.port,
    required this.platform,
    required this.lastSeen,
    this.isOnline = true,
  });

  /// Create from JSON received via UDP broadcast
  factory DiscoveredDevice.fromJson(Map<String, dynamic> json) {
    return DiscoveredDevice(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown Device',
      ipAddress: json['ipAddress'] ?? '',
      port: json['port'] ?? 8080,
      platform: json['platform'] ?? 'unknown',
      lastSeen: json['lastSeen'] != null
          ? DateTime.parse(json['lastSeen'])
          : DateTime.now(),
      isOnline: json['isOnline'] ?? true,
    );
  }

  /// Convert to JSON for UDP broadcast
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'ipAddress': ipAddress,
      'port': port,
      'platform': platform,
      'lastSeen': lastSeen.toIso8601String(),
      'isOnline': isOnline,
    };
  }

  /// Get platform icon
  String get platformIcon {
    switch (platform.toLowerCase()) {
      case 'android':
        return '🤖';
      case 'ios':
        return '🍎';
      case 'windows':
        return '🪟';
      case 'macos':
        return '💻';
      default:
        return '📱';
    }
  }

  /// Get full address for HTTP connection
  String get fullAddress => 'http://$ipAddress:$port';

  /// Check if device was seen recently (within 10 seconds)
  bool get isRecentlyActive {
    return DateTime.now().difference(lastSeen).inSeconds < 10;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DiscoveredDevice && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'DiscoveredDevice(name: $name, ip: $ipAddress:$port, platform: $platform)';
  }

  /// Create a copy with updated fields
  DiscoveredDevice copyWith({
    String? id,
    String? name,
    String? ipAddress,
    int? port,
    String? platform,
    DateTime? lastSeen,
    bool? isOnline,
  }) {
    return DiscoveredDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
      platform: platform ?? this.platform,
      lastSeen: lastSeen ?? this.lastSeen,
      isOnline: isOnline ?? this.isOnline,
    );
  }
}
