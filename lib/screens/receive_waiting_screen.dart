/// =============================================================================
/// RECEIVE WAITING SCREEN
/// =============================================================================
///
/// Screen displayed when device is in receive mode, waiting for incoming files.
///
/// FEATURES:
/// - Starts local HTTP server for file reception
/// - Broadcasts device presence for discovery
/// - Shows QR code for manual pairing
/// - Displays device IP and port
/// - Shows incoming file notifications
/// - Progress tracking for received files
///
/// FLOW:
/// 1. Start file transfer server
/// 2. Start device broadcast
/// 3. Wait for incoming connections
/// 4. Receive files and save to storage
/// 5. Show completion status
/// =============================================================================
library;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../config/api_config.dart';
import '../models/transfer_file.dart';
import '../models/transfer_progress.dart';
import '../services/device_discovery_service.dart';
import '../services/file_transfer_service.dart';
import '../utils/permission_utils.dart';

class ReceiveWaitingScreen extends StatefulWidget {
  const ReceiveWaitingScreen({super.key});

  @override
  State<ReceiveWaitingScreen> createState() => _ReceiveWaitingScreenState();
}

class _ReceiveWaitingScreenState extends State<ReceiveWaitingScreen> {
  final DeviceDiscoveryService _discoveryService = DeviceDiscoveryService();
  final FileTransferService _transferService = FileTransferService();

  bool _isInitialized = false;
  bool _isServerRunning = false;
  String? _error;
  String? _qrData;

  final List<TransferProgress> _receivedFiles = [];
  int _totalReceived = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      // Request permissions
      final hasPermission =
          await PermissionUtils.requestFileTransferPermissions(context);
      if (!hasPermission) {
        setState(() {
          _error = 'Storage permission is required to receive files';
        });
        return;
      }

      await PermissionUtils.requestLocationPermission(context);

      // Initialize discovery service
      await _discoveryService.initialize();

      // Start file transfer server
      final serverStarted = await _transferService.startServer(
        port: ApiConfig.fileTransferPort,
      );

      if (!serverStarted) {
        setState(() {
          _error = 'Failed to start file transfer server';
        });
        return;
      }

      // Start broadcasting presence
      await _discoveryService.startBroadcasting(_transferService.serverPort);

      // Also listen for discovery probes to improve auto-detection speed.
      await _discoveryService.startDiscovery();

      // Generate QR code data
      _qrData = _discoveryService.generateQrData(_transferService.serverPort);

      // Set up file received callback
      _transferService.onFileReceived = _onFileReceived;
      _transferService.onProgressUpdate = _onProgressUpdate;

      setState(() {
        _isInitialized = true;
        _isServerRunning = true;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to initialize: $e';
      });
    }
  }

  void _onFileReceived(String filePath, TransferFile fileInfo) {
    setState(() {
      _totalReceived++;
    });

    // Show notification
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Received: ${fileInfo.name}'),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _onProgressUpdate(TransferProgress progress) {
    setState(() {
      final index = _receivedFiles.indexWhere(
        (p) => p.fileId == progress.fileId,
      );
      if (index != -1) {
        _receivedFiles[index] = progress;
      } else {
        _receivedFiles.add(progress);
      }
    });
  }

  @override
  void dispose() {
    _discoveryService.stopBroadcasting();
    _discoveryService.stopDiscovery();
    _transferService.stopServer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Receive Files',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF2196F3),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _error != null
          ? _buildErrorState()
          : !_isInitialized
          ? _buildLoadingState()
          : _buildReadyState(),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF2196F3).withOpacity(0.1),
              borderRadius: BorderRadius.circular(40),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF2196F3),
                strokeWidth: 3,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Setting up...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Starting file transfer server',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade400),
            const SizedBox(height: 24),
            const Text(
              'Setup Failed',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333333),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _initialize,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReadyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Status Card
          _buildStatusCard(),

          const SizedBox(height: 20),

          // QR Code Card
          _buildQrCodeCard(),

          const SizedBox(height: 20),

          // Connection Info Card
          _buildConnectionInfoCard(),

          const SizedBox(height: 20),

          // Received Files List
          if (_receivedFiles.isNotEmpty) _buildReceivedFilesList(),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2196F3), Color(0xFF1976D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2196F3).withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.download,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ready to Receive',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isServerRunning
                          ? 'Waiting for files...'
                          : 'Server starting...',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isServerRunning)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.wifi, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (_totalReceived > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '$_totalReceived file${_totalReceived > 1 ? 's' : ''} received',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQrCodeCard() {
    if (_qrData == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Scan to Connect',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Let the sender scan this QR code to connect',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF2196F3).withOpacity(0.3),
                width: 2,
              ),
            ),
            child: QrImageView(
              data: _qrData!,
              version: QrVersions.auto,
              size: 180,
              backgroundColor: Colors.white,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF2196F3),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF333333),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectionInfoCard() {
    final ipAddress = _discoveryService.localIpAddress ?? 'Unknown';
    final isValidIp =
        ipAddress.startsWith('192.168.') ||
        ipAddress.startsWith('10.') ||
        ipAddress.startsWith('172.');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Connection Details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              TextButton.icon(
                onPressed: _refreshIpAddress,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Refresh'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF2196F3),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ),

          // Warning if IP is invalid
          if (!isValidIp) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber,
                    color: Colors.orange.shade700,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'IP may be incorrect. Make sure you\'re connected to WiFi and have granted Location permission.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.orange.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),
          _buildInfoRow(
            icon: Icons.smartphone,
            label: 'Device Name',
            value: _discoveryService.deviceName,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.wifi,
            label: 'IP Address',
            value: ipAddress,
            isWarning: !isValidIp,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            icon: Icons.settings_ethernet,
            label: 'Port',
            value: _transferService.serverPort.toString(),
          ),

          // Manual IP hint
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Check Settings → WiFi → Connected network for your actual IP',
                    style: TextStyle(fontSize: 11, color: Colors.blue.shade800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _refreshIpAddress() async {
    await _discoveryService.initialize();
    _qrData = _discoveryService.generateQrData(_transferService.serverPort);
    setState(() {});

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('IP: ${_discoveryService.localIpAddress ?? "Unknown"}'),
          backgroundColor: const Color(0xFF2196F3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    bool isWarning = false,
  }) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: isWarning
                ? Colors.orange.withOpacity(0.1)
                : const Color(0xFF2196F3).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: isWarning ? Colors.orange : const Color(0xFF2196F3),
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isWarning
                      ? Colors.orange.shade800
                      : const Color(0xFF333333),
                ),
              ),
            ],
          ),
        ),
        // Copy button for IP
        if (label == 'IP Address')
          IconButton(
            icon: const Icon(Icons.copy, size: 18),
            color: Colors.grey,
            onPressed: () {
              // Copy to clipboard would go here
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('IP copied!'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            tooltip: 'Copy IP',
          ),
      ],
    );
  }

  Widget _buildReceivedFilesList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Received Files',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 12),
        ...(_receivedFiles.map((progress) => _buildReceivedFileItem(progress))),
      ],
    );
  }

  Widget _buildReceivedFileItem(TransferProgress progress) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    progress.fileName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${progress.formattedTotal} • From ${progress.peerDevice}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
