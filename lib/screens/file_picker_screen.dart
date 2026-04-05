/// =============================================================================
/// FILE PICKER SCREEN
/// =============================================================================
///
/// Allows users to select files to send to another device.
///
/// FEATURES:
/// - File picker integration
/// - Multiple file selection
/// - File preview with name, size, type
/// - File size validation
/// - Send button with progress
///
/// FLOW:
/// 1. User taps "Add Files" button
/// 2. System file picker opens
/// 3. Selected files are displayed in list
/// 4. User taps "Send" to start transfer
/// 5. Navigate to progress screen
/// =============================================================================
library;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../config/api_config.dart';
import '../models/discovered_device.dart';
import '../models/transfer_file.dart';
import '../services/device_discovery_service.dart';
import '../utils/permission_utils.dart';
import 'transfer_progress_screen.dart';

class FilePickerScreen extends StatefulWidget {
  final DiscoveredDevice targetDevice;

  const FilePickerScreen({super.key, required this.targetDevice});

  @override
  State<FilePickerScreen> createState() => _FilePickerScreenState();
}

class _FilePickerScreenState extends State<FilePickerScreen> {
  final List<TransferFile> _selectedFiles = [];
  bool _isPickingFiles = false;
  String? _error;

  int get _totalSize => _selectedFiles.fold(0, (sum, f) => sum + f.size);

  String get _formattedTotalSize {
    final size = _totalSize;
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  Future<void> _pickFiles() async {
    setState(() {
      _isPickingFiles = true;
      _error = null;
    });

    try {
      // Request storage permission
      final hasPermission =
          await PermissionUtils.requestFileTransferPermissions(context);
      if (!hasPermission) {
        setState(() {
          _error = 'Storage permission is required to select files';
          _isPickingFiles = false;
        });
        return;
      }

      // Open file picker
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.any,
        withData: kIsWeb, // Load bytes on web
        withReadStream: false,
      );

      if (result != null && result.files.isNotEmpty) {
        for (final file in result.files) {
          // On web, path is null - use bytes instead
          if (!kIsWeb && file.path == null) continue;

          // Check file size
          if (file.size > ApiConfig.maxFileSize) {
            _showError('${file.name} exceeds the maximum file size (500 MB)');
            continue;
          }

          // Check for duplicates
          final isDuplicate = _selectedFiles.any((f) => f.name == file.name);
          if (isDuplicate) continue;

          // Add to list - use appropriate factory based on platform
          // On web, don't access file.path at all (it throws an exception)
          final transferFile = TransferFile.fromPlatformFile(
            file.name,
            file.size,
            filePath: kIsWeb ? null : file.path,
            bytes: file.bytes,
          );
          _selectedFiles.add(transferFile);
        }
      }
    } catch (e) {
      _showError('Failed to pick files: $e');
    }

    setState(() {
      _isPickingFiles = false;
    });
  }

  void _removeFile(int index) {
    setState(() {
      _selectedFiles.removeAt(index);
    });
  }

  void _clearAll() {
    setState(() {
      _selectedFiles.clear();
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _startTransfer() {
    if (_selectedFiles.isEmpty) {
      _showError('Please select at least one file');
      return;
    }

    final discoveryService = DeviceDiscoveryService();

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TransferProgressScreen(
          files: _selectedFiles,
          targetDevice: widget.targetDevice,
          senderName: discoveryService.deviceName,
          isReceiving: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'Select Files',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF4CAF50),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_selectedFiles.isNotEmpty)
            TextButton.icon(
              onPressed: _clearAll,
              icon: const Icon(Icons.clear_all, color: Colors.white),
              label: const Text('Clear', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Target device info
          _buildTargetDeviceCard(),

          // File list or empty state
          Expanded(
            child: _selectedFiles.isEmpty
                ? _buildEmptyState()
                : _buildFileList(),
          ),

          // Bottom bar with send button
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildTargetDeviceCard() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                widget.targetDevice.platformIcon,
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sending to',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  widget.targetDevice.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: widget.targetDevice.isOnline ? Colors.green : Colors.grey,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withOpacity(0.1),
              borderRadius: BorderRadius.circular(50),
            ),
            child: const Icon(
              Icons.folder_open,
              size: 48,
              color: Color(0xFF4CAF50),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No files selected',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the button below to select files',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _isPickingFiles ? null : _pickFiles,
            icon: _isPickingFiles
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.add),
            label: Text(_isPickingFiles ? 'Selecting...' : 'Select Files'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _selectedFiles.length + 1, // +1 for add more button
      itemBuilder: (context, index) {
        if (index == _selectedFiles.length) {
          return _buildAddMoreButton();
        }
        return _buildFileItem(_selectedFiles[index], index);
      },
    );
  }

  Widget _buildFileItem(TransferFile file, int index) {
    return Dismissible(
      key: Key('${file.name}_$index'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _removeFile(index),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: Text(file.icon, style: const TextStyle(fontSize: 24)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      file.formattedSize,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _removeFile(index),
                icon: const Icon(Icons.close, size: 20),
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddMoreButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: OutlinedButton.icon(
        onPressed: _isPickingFiles ? null : _pickFiles,
        icon: _isPickingFiles
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
        label: Text(_isPickingFiles ? 'Selecting...' : 'Add More Files'),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF4CAF50),
          side: const BorderSide(color: Color(0xFF4CAF50)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_selectedFiles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_selectedFiles.length} file${_selectedFiles.length > 1 ? 's' : ''} selected',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    Text(
                      'Total: $_formattedTotalSize',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _selectedFiles.isNotEmpty ? _startTransfer : null,
                icon: const Icon(Icons.send),
                label: const Text('Send Files'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  disabledBackgroundColor: Colors.grey.shade300,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
