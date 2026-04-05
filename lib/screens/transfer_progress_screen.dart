/// =============================================================================
/// TRANSFER PROGRESS SCREEN
/// =============================================================================
///
/// Shows real-time progress of file transfers (send or receive).
///
/// FEATURES:
/// - Progress bar for each file
/// - Transfer speed indicator
/// - Estimated time remaining
/// - Cancel transfer button
/// - Success/failure status
/// - Return to home on completion
///
/// FLOW:
/// 1. Initialize transfer service
/// 2. Start sending/receiving files
/// 3. Update UI with progress
/// 4. Show completion status
/// 5. Save metadata to backend
/// =============================================================================
library;

import 'package:flutter/material.dart';
import '../models/discovered_device.dart';
import '../models/transfer_file.dart';
import '../models/transfer_progress.dart';
import '../services/file_transfer_service.dart';

class TransferProgressScreen extends StatefulWidget {
  final List<TransferFile> files;
  final DiscoveredDevice? targetDevice;
  final String senderName;
  final bool isReceiving;

  const TransferProgressScreen({
    super.key,
    required this.files,
    this.targetDevice,
    required this.senderName,
    required this.isReceiving,
  });

  @override
  State<TransferProgressScreen> createState() => _TransferProgressScreenState();
}

class _TransferProgressScreenState extends State<TransferProgressScreen> {
  final FileTransferService _transferService = FileTransferService();
  final List<TransferProgress> _progressList = [];
  bool _isTransferring = false;
  bool _isCompleted = false;
  int _successCount = 0;
  int _failedCount = 0;

  @override
  void initState() {
    super.initState();
    _startTransfer();
  }

  Future<void> _startTransfer() async {
    setState(() {
      _isTransferring = true;
    });

    // Set up progress callback
    _transferService.onProgressUpdate = (progress) {
      setState(() {
        final index = _progressList.indexWhere(
          (p) => p.fileId == progress.fileId,
        );
        if (index != -1) {
          _progressList[index] = progress;
        }
      });
    };

    if (widget.isReceiving) {
      // For receiving, we just wait for files to arrive
      // The progress is handled by the FileTransferService callbacks
      return;
    }

    // Sending files
    if (widget.targetDevice == null) {
      _showError('No target device specified');
      return;
    }

    try {
      for (final file in widget.files) {
        final progress = TransferProgress(
          fileId: DateTime.now().millisecondsSinceEpoch.toString(),
          fileName: file.name,
          totalBytes: file.size,
          transferType: 'send',
          peerDevice: widget.targetDevice!.name,
          status: TransferStatus.pending,
        );

        setState(() {
          _progressList.add(progress);
        });

        // Send the file
        final result = await _transferService.sendFile(
          targetDevice: widget.targetDevice!,
          file: file,
          senderName: widget.senderName,
        );

        // Update with result
        setState(() {
          final index = _progressList.indexWhere(
            (p) => p.fileId == progress.fileId,
          );
          if (index != -1) {
            _progressList[index] = result;
          }

          if (result.status == TransferStatus.completed) {
            _successCount++;
          } else {
            _failedCount++;
          }
        });
      }
    } catch (e) {
      _showError('Transfer error: $e');
    }

    setState(() {
      _isTransferring = false;
      _isCompleted = true;
    });
  }

  void _cancelTransfer(String transferId) {
    _transferService.cancelTransfer(transferId);

    setState(() {
      final index = _progressList.indexWhere((p) => p.fileId == transferId);
      if (index != -1) {
        _progressList[index].cancel();
        _failedCount++;
      }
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

  void _goBack() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isTransferring,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isTransferring) {
          _showCancelDialog();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: Text(
            widget.isReceiving ? 'Receiving Files' : 'Sending Files',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          backgroundColor: widget.isReceiving
              ? const Color(0xFF2196F3)
              : const Color(0xFF4CAF50),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          automaticallyImplyLeading: !_isTransferring,
        ),
        body: Column(
          children: [
            _buildStatusCard(),
            Expanded(
              child: _progressList.isEmpty
                  ? _buildWaitingState()
                  : _buildProgressList(),
            ),
            if (_isCompleted) _buildCompletionBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    final totalFiles = widget.files.length;
    final completed = _successCount + _failedCount;
    final progress = totalFiles > 0 ? completed / totalFiles : 0.0;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.isReceiving
              ? [const Color(0xFF2196F3), const Color(0xFF1976D2)]
              : [const Color(0xFF4CAF50), const Color(0xFF388E3C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color:
                (widget.isReceiving
                        ? const Color(0xFF2196F3)
                        : const Color(0xFF4CAF50))
                    .withOpacity(0.3),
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
                child: Icon(
                  widget.isReceiving ? Icons.download : Icons.upload,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isCompleted
                          ? 'Transfer Complete'
                          : widget.isReceiving
                          ? 'Receiving...'
                          : 'Sending...',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$completed of $totalFiles files',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isTransferring)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatItem(
                'Success',
                _successCount.toString(),
                Icons.check_circle,
              ),
              _buildStatItem('Failed', _failedCount.toString(), Icons.error),
              _buildStatItem(
                'Pending',
                '${totalFiles - completed}',
                Icons.hourglass_empty,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.8), size: 16),
        const SizedBox(width: 4),
        Text(
          '$label: $value',
          style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildWaitingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Color(0xFF4CAF50)),
          const SizedBox(height: 24),
          Text(
            widget.isReceiving
                ? 'Waiting for files...'
                : 'Preparing transfer...',
            style: const TextStyle(fontSize: 16, color: Color(0xFF333333)),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _progressList.length,
      itemBuilder: (context, index) {
        return _buildProgressItem(_progressList[index]);
      },
    );
  }

  Widget _buildProgressItem(TransferProgress progress) {
    Color statusColor;
    IconData statusIcon;

    switch (progress.status) {
      case TransferStatus.completed:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case TransferStatus.failed:
        statusColor = Colors.red;
        statusIcon = Icons.error;
        break;
      case TransferStatus.cancelled:
        statusColor = Colors.orange;
        statusIcon = Icons.cancel;
        break;
      default:
        statusColor = const Color(0xFF2196F3);
        statusIcon = Icons.sync;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        progress.fileName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${progress.formattedTransferred} / ${progress.formattedTotal}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (progress.isActive)
                  IconButton(
                    onPressed: () => _cancelTransfer(progress.fileId),
                    icon: const Icon(Icons.close, size: 20),
                    color: Colors.grey,
                  ),
              ],
            ),
            if (progress.isActive ||
                progress.status == TransferStatus.transferring)
              Column(
                children: [
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.progress,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        progress.formattedSpeed,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        'ETA: ${progress.estimatedTimeRemaining}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            if (progress.status == TransferStatus.failed &&
                progress.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  progress.error!,
                  style: const TextStyle(fontSize: 12, color: Colors.red),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletionBar() {
    final isSuccess = _failedCount == 0;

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
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.warning,
              color: isSuccess ? Colors.green : Colors.orange,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              isSuccess
                  ? 'All files transferred successfully!'
                  : '$_failedCount file(s) failed to transfer',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isSuccess ? Colors.green : Colors.orange,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _goBack,
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.isReceiving
                      ? const Color(0xFF2196F3)
                      : const Color(0xFF4CAF50),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Transfer?'),
        content: const Text(
          'Are you sure you want to cancel the ongoing transfer? '
          'This action cannot be undone.',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Continue Transfer'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}
