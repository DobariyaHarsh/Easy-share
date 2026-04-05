import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../widgets/feature_card.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'history_screen.dart';
import 'device_list_screen.dart';
import 'receive_waiting_screen.dart';
import 'received_files_screen.dart';

/// =============================================================================
/// HOME SCREEN (DASHBOARD)
/// =============================================================================
///
/// The Home Screen is the main dashboard after user authentication.
///
/// FEATURES:
/// 1. Welcome message with user name
/// 2. Send Files action card
/// 3. Receive Files action card
/// 4. Logout functionality
///
/// PURPOSE:
/// - Central hub for file sharing actions
/// - Protected screen (requires authentication)
/// - Displays user information
///
/// WIDGETS USED:
/// - AppBar: Top navigation bar with title and actions
/// - FeatureCard: Reusable card widget for actions
/// - Column/Row: Layout arrangement
/// - Icon: Visual representation of actions
///
/// INTEGRATION WITH FILE SHARING:
/// This screen will later integrate with file sharing modules:
/// - Send Files → Opens file picker, creates WiFi hotspot
/// - Receive Files → Connects to sender, receives files
///
/// USAGE IN VIVA:
/// Q: How does authentication protect this screen?
/// A: The Splash Screen checks auth status. If not authenticated,
///    user is redirected to Login. Also, API calls to file sharing
///    endpoints require JWT token, which is only available after login.
/// =============================================================================

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Get current user from AuthService
    final authService = Provider.of<AuthService>(context);
    final user = authService.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text(
          'EasyShare',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF00BCD4),
        elevation: 0,
        actions: [
          // Profile Button
          IconButton(
            icon: const Icon(Icons.person_outline, color: Colors.white),
            onPressed: () {
              final currentUser = authService.currentUser;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(
                    user: {
                      'name': currentUser?.name ?? 'User',
                      'email': currentUser?.email ?? '',
                      'createdAt':
                          currentUser?.createdAt.toIso8601String() ?? '',
                    },
                  ),
                ),
              );
            },
            tooltip: 'Profile',
          ),
          // Logout Button
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => _showLogoutDialog(context),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00BCD4), Color(0xFF0097A7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00BCD4).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                            Icons.person,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome,',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                              ),
                              Text(
                                user?.name ?? 'User',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Ready to share files wirelessly?',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              // Quick Actions Title
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),

              const SizedBox(height: 16),

              // Feature Cards
              Row(
                children: [
                  // Send Files Card
                  Expanded(
                    child: FeatureCard(
                      title: 'Send',
                      subtitle: 'Share files',
                      icon: Icons.upload_rounded,
                      color: const Color(0xFF4CAF50),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DeviceListScreen(),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Receive Files Card
                  Expanded(
                    child: FeatureCard(
                      title: 'Receive',
                      subtitle: 'Get files',
                      icon: Icons.download_rounded,
                      color: const Color(0xFF2196F3),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ReceiveWaitingScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Additional Features
              Row(
                children: [
                  Expanded(
                    child: FeatureCard(
                      title: 'File History',
                      subtitle: 'View transfers',
                      icon: Icons.history_rounded,
                      color: const Color(0xFF9C27B0),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const HistoryScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: FeatureCard(
                      title: 'Received',
                      subtitle: 'Open files',
                      icon: Icons.folder_rounded,
                      color: const Color(0xFFFF9800),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ReceivedFilesScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Info Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.grey.shade600),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Connect both devices to the same WiFi network for faster transfers.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Show logout confirmation dialog
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();

              // Perform logout
              final authService = Provider.of<AuthService>(
                context,
                listen: false,
              );
              await authService.logout();

              // Navigate to Login screen
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}
