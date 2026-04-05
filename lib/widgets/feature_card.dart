import 'package:flutter/material.dart';

/// =============================================================================
/// FEATURE CARD WIDGET
/// =============================================================================
/// 
/// A reusable card widget for displaying action buttons on the dashboard.
/// 
/// PURPOSE:
/// - Display file sharing actions (Send/Receive)
/// - Consistent card styling across the app
/// - Visual representation with icons and colors
/// 
/// PARAMETERS:
/// - title: Main text (e.g., "Send", "Receive")
/// - subtitle: Secondary text (e.g., "Share files")
/// - icon: IconData for visual representation
/// - color: Theme color for the card
/// - onTap: Callback function when card is tapped
/// - isFullWidth: Whether card should take full width
/// 
/// DESIGN:
/// - Uses Material Design Card with elevation
/// - InkWell for ripple effect on tap
/// - Gradient icon background
/// - Rounded corners for modern look
/// 
/// USAGE IN VIVA:
/// Q: Why use InkWell instead of GestureDetector?
/// A: InkWell provides Material Design ripple effect on tap,
///    giving visual feedback to users. GestureDetector doesn't
///    provide any visual feedback by default.
/// =============================================================================

class FeatureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isFullWidth;

  const FeatureCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isFullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shadowColor: color.withOpacity(0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(isFullWidth ? 16 : 20),
          child: isFullWidth
              ? _buildHorizontalLayout()
              : _buildVerticalLayout(),
        ),
      ),
    );
  }

  /// Vertical layout for square cards
  Widget _buildVerticalLayout() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Icon Container
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color,
                color.withOpacity(0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 30,
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Title
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        
        const SizedBox(height: 4),
        
        // Subtitle
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  /// Horizontal layout for full-width cards
  Widget _buildHorizontalLayout() {
    return Row(
      children: [
        // Icon Container
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color,
                color.withOpacity(0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 26,
          ),
        ),
        
        const SizedBox(width: 16),
        
        // Text Content
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        
        // Arrow Icon
        Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey.shade400,
        ),
      ],
    );
  }
}
