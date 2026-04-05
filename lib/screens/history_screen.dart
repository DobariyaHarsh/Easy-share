/// =============================================================================
/// FILE HISTORY SCREEN
/// =============================================================================
/// 
/// Displays file transfer history with options to:
/// - View all transfers (sent and received)
/// - Filter by transfer type
/// - Delete individual entries
/// - Clear all history
/// - View transfer statistics
/// 
/// VIVA QUESTIONS:
/// Q: What is a FutureBuilder in Flutter?
/// A: A widget that builds itself based on the latest snapshot of interaction
///    with a Future. Useful for async data loading.
/// 
/// Q: Why use RefreshIndicator?
/// A: Provides pull-to-refresh functionality, a common mobile UX pattern
///    for refreshing data in a list.
/// =============================================================================
library;

import 'package:flutter/material.dart';
import '../services/history_service.dart';
import '../models/file_history.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen>
    with SingleTickerProviderStateMixin {
  final HistoryService _historyService = HistoryService();
  late TabController _tabController;
  
  List<FileHistory> _allHistory = [];
  List<FileHistory> _sentHistory = [];
  List<FileHistory> _receivedHistory = [];
  
  bool _isLoading = true;
  String? _errorMessage;
  
  // Stats
  int _totalSent = 0;
  int _totalReceived = 0;
  int _totalSize = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Load history and stats
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Load all history
      final historyResult = await _historyService.getHistory(limit: 100);
      
      if (historyResult['success'] == true) {
        final List<dynamic> historyData = historyResult['history'] ?? [];
        _allHistory = historyData.map((h) => FileHistory.fromJson(h)).toList();
        _sentHistory = _allHistory.where((h) => h.transferType == 'sent').toList();
        _receivedHistory = _allHistory.where((h) => h.transferType == 'received').toList();
      }

      // Load stats
      final statsResult = await _historyService.getStats();
      if (statsResult['success'] == true) {
        final stats = statsResult['stats'];
        _totalSent = stats['totalSent'] ?? 0;
        _totalReceived = stats['totalReceived'] ?? 0;
        _totalSize = stats['totalSize'] ?? 0;
      }
    } catch (e) {
      _errorMessage = 'Failed to load history';
    }

    setState(() => _isLoading = false);
  }

  /// Delete single history entry
  Future<void> _deleteEntry(FileHistory entry) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Entry'),
        content: Text('Delete "${entry.fileName}" from history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _historyService.deleteHistory(entry.id);
      if (result['success'] == true) {
        _showSnackBar('Entry deleted', Colors.green);
        _loadData();
      } else {
        _showSnackBar(result['message'] ?? 'Failed to delete', Colors.red);
      }
    }
  }

  /// Clear all history
  Future<void> _clearAllHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All History'),
        content: const Text(
          'This will permanently delete all your transfer history.\n\nAre you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await _historyService.clearAllHistory();
      if (result['success'] == true) {
        _showSnackBar('History cleared', Colors.green);
        _loadData();
      } else {
        _showSnackBar(result['message'] ?? 'Failed to clear', Colors.red);
      }
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transfer History'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_allHistory.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear All',
              onPressed: _clearAllHistory,
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'All (${_allHistory.length})'),
            Tab(text: 'Sent (${_sentHistory.length})'),
            Tab(text: 'Received (${_receivedHistory.length})'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Stats Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blue.shade700, Colors.blue.shade500],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                  icon: Icons.upload,
                  label: 'Sent',
                  value: '$_totalSent',
                ),
                Container(height: 40, width: 1, color: Colors.white30),
                _buildStatItem(
                  icon: Icons.download,
                  label: 'Received',
                  value: '$_totalReceived',
                ),
                Container(height: 40, width: 1, color: Colors.white30),
                _buildStatItem(
                  icon: Icons.data_usage,
                  label: 'Total',
                  value: _formatBytes(_totalSize),
                ),
              ],
            ),
          ),

          // History List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadData,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildHistoryList(_allHistory),
                            _buildHistoryList(_sentHistory),
                            _buildHistoryList(_receivedHistory),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryList(List<FileHistory> history) {
    if (history.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No transfer history',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your file transfers will appear here',
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: history.length,
      itemBuilder: (context, index) {
        final entry = history[index];
        return _buildHistoryCard(entry);
      },
    );
  }

  Widget _buildHistoryCard(FileHistory entry) {
    final isSent = entry.transferType == 'sent';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isSent ? Colors.orange.shade50 : Colors.green.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(entry.fileIcon, style: const TextStyle(fontSize: 24)),
          ),
        ),
        title: Text(
          entry.fileName,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  isSent ? Icons.upload : Icons.download,
                  size: 14,
                  color: isSent ? Colors.orange : Colors.green,
                ),
                const SizedBox(width: 4),
                Text(
                  isSent ? 'Sent' : 'Received',
                  style: TextStyle(
                    color: isSent ? Colors.orange : Colors.green,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  entry.formattedSize,
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            if (entry.peerDevice != null) ...[
              const SizedBox(height: 2),
              Text(
                '${isSent ? "To" : "From"}: ${entry.peerDevice}',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
              iconSize: 20,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => _deleteEntry(entry),
            ),
            Text(
              entry.formattedDate,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
