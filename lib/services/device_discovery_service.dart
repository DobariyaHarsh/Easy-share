/// =============================================================================
/// DEVICE DISCOVERY SERVICE
/// =============================================================================
///
/// Handles discovery of other EasyShare devices on the local WiFi network.
///
/// HOW IT WORKS:
/// 1. Device broadcasts its presence via UDP on a specific port
/// 2. Other devices listen for these broadcasts
/// 3. When a broadcast is received, device info is extracted
/// 4. Devices are added to a list of available peers
///
/// PROTOCOL:
/// - UDP Broadcast on port 8888
/// - JSON payload with device info
/// - Broadcast every 2 seconds while discovering
/// - Device considered offline if not seen for 10 seconds
///
/// USAGE IN VIVA:
/// Q: Why use UDP for discovery instead of TCP?
/// A: UDP supports broadcasting to all devices on the network simultaneously.
///    TCP requires a known address, making it unsuitable for discovery.
///
/// Q: What is a broadcast address?
/// A: A special IP address (e.g., 192.168.1.255) that sends packets to all
///    devices on the local network subnet.
/// =============================================================================
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:uuid/uuid.dart';
import '../config/api_config.dart';
import '../models/discovered_device.dart';

class DeviceDiscoveryService extends ChangeNotifier {
  // Singleton instance
  static final DeviceDiscoveryService _instance =
      DeviceDiscoveryService._internal();
  factory DeviceDiscoveryService() => _instance;
  DeviceDiscoveryService._internal();

  // Device information
  String? _deviceId;
  String _deviceName = 'EasyShare Device';
  String? _localIpAddress;

  // Discovery state
  bool _isDiscovering = false;
  bool _isBroadcasting = false;
  RawDatagramSocket? _broadcastSocket;
  RawDatagramSocket? _listenerSocket;
  RawDatagramSocket? _probeSocket;
  Timer? _broadcastTimer;
  Timer? _cleanupTimer;
  Timer? _probeTimer;
  int? _broadcastServerPort;

  // Discovered devices
  final Map<String, DiscoveredDevice> _discoveredDevices = {};

  // Getters
  String? get deviceId => _deviceId;
  String get deviceName => _deviceName;
  String? get localIpAddress => _localIpAddress;
  bool get isDiscovering => _isDiscovering;
  bool get isBroadcasting => _isBroadcasting;
  List<DiscoveredDevice> get discoveredDevices =>
      _discoveredDevices.values.where((d) => d.isOnline).toList();

  /// Initialize the service
  Future<void> initialize() async {
    // Generate unique device ID if not exists
    _deviceId ??= const Uuid().v4();

    // Get device name
    _deviceName = await _getDeviceName();

    // Get local IP address
    await _refreshLocalIp();
  }

  /// Get device name based on platform
  Future<String> _getDeviceName() async {
    try {
      // Check for web first since Platform doesn't work on web
      if (kIsWeb) {
        return 'Web Browser';
      }
      if (Platform.isAndroid) {
        // On Android, we'll use a combination of manufacturer and model
        return 'Android Device';
      } else if (Platform.isIOS) {
        return 'iPhone';
      } else if (Platform.isWindows) {
        return 'Windows PC';
      } else if (Platform.isMacOS) {
        return 'Mac';
      } else if (Platform.isLinux) {
        return 'Linux PC';
      } else {
        return 'EasyShare Device';
      }
    } catch (e) {
      return 'EasyShare Device';
    }
  }

  /// Get platform name safely (works on web)
  String _getPlatformName() {
    if (kIsWeb) return 'web';
    try {
      return Platform.operatingSystem;
    } catch (e) {
      return 'unknown';
    }
  }

  /// Set custom device name
  void setDeviceName(String name) {
    _deviceName = name;
    notifyListeners();
  }

  /// Refresh local IP address
  Future<void> _refreshLocalIp() async {
    // Try multiple methods to get the IP address

    // Method 1: NetworkInfo (requires location permission on Android)
    try {
      final info = NetworkInfo();
      final wifiIp = await info.getWifiIP();
      if (wifiIp != null &&
          wifiIp.isNotEmpty &&
          !wifiIp.startsWith('0.') &&
          wifiIp != '0.0.0.0') {
        _localIpAddress = wifiIp;
        debugPrint('Local IP (NetworkInfo): $_localIpAddress');
        return;
      }
    } catch (e) {
      debugPrint('NetworkInfo error: $e');
    }

    // Method 2: Get IP from network interfaces
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );

      for (var interface in interfaces) {
        // Skip loopback and docker interfaces
        if (interface.name.toLowerCase().contains('lo') ||
            interface.name.toLowerCase().contains('docker') ||
            interface.name.toLowerCase().contains('veth')) {
          continue;
        }

        for (var addr in interface.addresses) {
          final ip = addr.address;
          // Look for typical local network IPs
          if (ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              ip.startsWith('172.')) {
            _localIpAddress = ip;
            debugPrint(
              'Local IP (Interface ${interface.name}): $_localIpAddress',
            );
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('NetworkInterface error: $e');
    }

    // Method 3: Fallback - try to get any non-loopback address
    try {
      final interfaces = await NetworkInterface.list();
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (!addr.isLoopback && addr.type == InternetAddressType.IPv4) {
            _localIpAddress = addr.address;
            debugPrint('Local IP (Fallback): $_localIpAddress');
            return;
          }
        }
      }
    } catch (e) {
      debugPrint('Fallback IP error: $e');
    }

    debugPrint('Could not determine local IP address');
  }

  /// Get broadcast address from local IP
  String _getBroadcastAddress() {
    if (_localIpAddress == null) return '255.255.255.255';

    // Convert IP like 192.168.1.100 to 192.168.1.255
    final parts = _localIpAddress!.split('.');
    if (parts.length == 4) {
      return '${parts[0]}.${parts[1]}.${parts[2]}.255';
    }
    return '255.255.255.255';
  }

  /// Start broadcasting device presence
  Future<bool> startBroadcasting(int serverPort) async {
    if (_isBroadcasting) return true;

    await _refreshLocalIp();
    if (_localIpAddress == null) {
      debugPrint('Cannot broadcast: No local IP address');
      return false;
    }

    try {
      // Create broadcast socket
      _broadcastSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0, // Bind to any available port for sending
      );
      _broadcastSocket!.broadcastEnabled = true;

      _isBroadcasting = true;
      _broadcastServerPort = serverPort;

      // Start listener too, so this device can respond to discovery requests.
      await startDiscovery();

      // Start periodic broadcast
      _broadcastTimer = Timer.periodic(
        Duration(seconds: ApiConfig.discoveryBroadcastInterval),
        (_) => _sendBroadcast(_buildAnnouncementPayload()),
      );

      // Send initial broadcast
      _sendBroadcast(_buildAnnouncementPayload());

      notifyListeners();
      debugPrint('Started broadcasting on port ${ApiConfig.discoveryPort}');
      return true;
    } catch (e) {
      debugPrint('Error starting broadcast: $e');
      _isBroadcasting = false;
      return false;
    }
  }

  /// Send a single broadcast packet
  void _sendBroadcast(Map<String, dynamic> deviceInfo) {
    if (_broadcastSocket == null) return;

    try {
      final message = utf8.encode(jsonEncode(deviceInfo));
      final broadcastTargets = <String>{
        _getBroadcastAddress(),
        '255.255.255.255',
      };

      for (final address in broadcastTargets) {
        _broadcastSocket!.send(
          message,
          InternetAddress(address),
          ApiConfig.discoveryPort,
        );
      }

      debugPrint('Broadcast sent to ${broadcastTargets.join(',')}');
    } catch (e) {
      debugPrint('Error sending broadcast: $e');
    }
  }

  Map<String, dynamic> _buildAnnouncementPayload() {
    return {
      'type': 'device_announce',
      'id': _deviceId,
      'name': _deviceName,
      'ipAddress': _localIpAddress,
      'port': _broadcastServerPort,
      'platform': _getPlatformName(),
      'lastSeen': DateTime.now().toIso8601String(),
      'isOnline': true,
    };
  }

  /// Stop broadcasting
  void stopBroadcasting() {
    _broadcastTimer?.cancel();
    _broadcastTimer = null;
    _broadcastSocket?.close();
    _broadcastSocket = null;
    _isBroadcasting = false;
    _broadcastServerPort = null;
    notifyListeners();
    debugPrint('Stopped broadcasting');
  }

  /// Start discovering other devices
  Future<bool> startDiscovery() async {
    if (_isDiscovering) return true;

    await _refreshLocalIp();

    try {
      // Create listener socket
      _listenerSocket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        ApiConfig.discoveryPort,
        reuseAddress: true,
        reusePort: true,
      );

      _isDiscovering = true;

      // Listen for incoming broadcasts
      _listenerSocket!.listen((RawSocketEvent event) {
        if (event == RawSocketEvent.read) {
          final datagram = _listenerSocket!.receive();
          if (datagram != null) {
            _handleDiscoveryPacket(datagram);
          }
        }
      });

      // Start cleanup timer to remove stale devices
      _cleanupTimer = Timer.periodic(
        const Duration(seconds: 5),
        (_) => _cleanupStaleDevices(),
      );

      await _startActiveProbe();

      notifyListeners();
      debugPrint('Started discovery on port ${ApiConfig.discoveryPort}');
      return true;
    } catch (e) {
      debugPrint('Error starting discovery: $e');
      _isDiscovering = false;
      return false;
    }
  }

  Future<void> _startActiveProbe() async {
    _probeTimer?.cancel();
    _probeTimer = null;

    _probeSocket?.close();
    _probeSocket = null;

    try {
      _probeSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
      _probeSocket!.broadcastEnabled = true;

      _probeTimer = Timer.periodic(
        Duration(seconds: ApiConfig.discoveryBroadcastInterval),
        (_) => _sendDiscoveryProbe(),
      );

      // Send probe immediately to reduce first-device discovery delay.
      _sendDiscoveryProbe();
    } catch (e) {
      debugPrint('Error starting active probe: $e');
    }
  }

  void _sendDiscoveryProbe() {
    if (_probeSocket == null) return;

    try {
      final probePayload = {
        'type': 'discovery_request',
        'requesterId': _deviceId,
        'requesterName': _deviceName,
        'timestamp': DateTime.now().toIso8601String(),
      };

      final message = utf8.encode(jsonEncode(probePayload));
      final broadcastTargets = <String>{
        _getBroadcastAddress(),
        '255.255.255.255',
      };

      for (final address in broadcastTargets) {
        _probeSocket!.send(
          message,
          InternetAddress(address),
          ApiConfig.discoveryPort,
        );
      }
    } catch (e) {
      debugPrint('Error sending discovery probe: $e');
    }
  }

  void _sendDirectAnnouncement(InternetAddress targetAddress) {
    if (_broadcastSocket == null ||
        !_isBroadcasting ||
        _broadcastServerPort == null) {
      return;
    }

    try {
      final message = utf8.encode(jsonEncode(_buildAnnouncementPayload()));
      _broadcastSocket!.send(message, targetAddress, ApiConfig.discoveryPort);
    } catch (e) {
      debugPrint('Error sending direct announcement: $e');
    }
  }

  /// Handle received discovery packet
  void _handleDiscoveryPacket(Datagram datagram) {
    try {
      final message = utf8.decode(datagram.data);
      final deviceInfo = jsonDecode(message) as Map<String, dynamic>;

      final packetType = (deviceInfo['type'] ?? 'device_announce').toString();

      if (packetType == 'discovery_request') {
        final requesterId = deviceInfo['requesterId']?.toString();
        if (requesterId != null && requesterId == _deviceId) {
          return;
        }

        // If this device is in receive mode, reply directly to requester.
        _sendDirectAnnouncement(datagram.address);
        return;
      }

      // Ignore our own broadcasts
      if (deviceInfo['id'] == _deviceId) return;

      // Create or update device
      final device = DiscoveredDevice.fromJson(deviceInfo);

      // Update the device's IP from the actual packet source if different
      final actualDevice = device.copyWith(
        ipAddress: datagram.address.address,
        lastSeen: DateTime.now(),
        isOnline: true,
      );

      final isNew = !_discoveredDevices.containsKey(actualDevice.id);
      _discoveredDevices[actualDevice.id] = actualDevice;

      if (isNew) {
        debugPrint(
          'Discovered new device: ${actualDevice.name} at ${actualDevice.ipAddress}',
        );
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error parsing discovery packet: $e');
    }
  }

  /// Remove devices that haven't been seen recently
  void _cleanupStaleDevices() {
    final now = DateTime.now();
    bool changed = false;

    _discoveredDevices.forEach((id, device) {
      if (now.difference(device.lastSeen).inSeconds >
          ApiConfig.discoveryTimeout) {
        if (device.isOnline) {
          _discoveredDevices[id] = device.copyWith(isOnline: false);
          changed = true;
          debugPrint('Device went offline: ${device.name}');
        }
      }
    });

    if (changed) notifyListeners();
  }

  /// Stop discovering devices
  void stopDiscovery() {
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
    _probeTimer?.cancel();
    _probeTimer = null;
    _probeSocket?.close();
    _probeSocket = null;
    _listenerSocket?.close();
    _listenerSocket = null;
    _isDiscovering = false;
    notifyListeners();
    debugPrint('Stopped discovery');
  }

  /// Clear all discovered devices
  void clearDevices() {
    _discoveredDevices.clear();
    notifyListeners();
  }

  /// Get device by ID
  DiscoveredDevice? getDevice(String id) {
    return _discoveredDevices[id];
  }

  /// Check if a specific device is reachable
  Future<bool> isDeviceReachable(DiscoveredDevice device) async {
    try {
      final socket = await Socket.connect(
        device.ipAddress,
        device.port,
        timeout: const Duration(seconds: 3),
      );
      socket.destroy();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Generate QR code data for device pairing
  String generateQrData(int serverPort) {
    final data = {
      'id': _deviceId,
      'name': _deviceName,
      'ipAddress': _localIpAddress,
      'port': serverPort,
      'platform': _getPlatformName(),
    };
    return jsonEncode(data);
  }

  /// Parse QR code data and add device
  DiscoveredDevice? parseQrData(String qrData) {
    try {
      final data = jsonDecode(qrData) as Map<String, dynamic>;
      final device = DiscoveredDevice(
        id: data['id'],
        name: data['name'],
        ipAddress: data['ipAddress'],
        port: data['port'],
        platform: data['platform'],
        lastSeen: DateTime.now(),
        isOnline: true,
      );

      _discoveredDevices[device.id] = device;
      notifyListeners();
      return device;
    } catch (e) {
      debugPrint('Error parsing QR data: $e');
      return null;
    }
  }

  /// Dispose resources
  @override
  void dispose() {
    stopBroadcasting();
    stopDiscovery();
    super.dispose();
  }
}
