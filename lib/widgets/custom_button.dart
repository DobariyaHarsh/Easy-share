import 'package:flutter/material.dart';

/// =============================================================================
/// CUSTOM BUTTON WIDGET
/// =============================================================================
/// 
/// A reusable button with loading state and consistent styling.
/// 
/// PURPOSE:
/// - Maintain consistent button styling across the app
/// - Handle loading state with built-in indicator
/// - Prevent multiple taps during loading
/// 
/// PARAMETERS:
/// - text: Button label text
/// - onPressed: Callback function when button is pressed
/// - isLoading: Whether to show loading indicator
/// - backgroundColor: Custom background color (optional)
/// - textColor: Custom text color (optional)
/// 
/// STATES:
/// 1. Normal: Shows text, clickable
/// 2. Loading: Shows CircularProgressIndicator, not clickable
/// 3. Disabled: Greyed out, not clickable
/// 
/// WIDGET COMPOSITION:
/// ElevatedButton
///   └── isLoading ? CircularProgressIndicator : Text
/// 
/// USAGE IN VIVA:
/// Q: Why disable the button during loading?
/// A: To prevent duplicate submissions. If user taps multiple times,
///    it could create multiple API calls, causing issues.
/// =============================================================================

class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color? backgroundColor;
  final Color? textColor;
  final double? width;
  final double height;
  final IconData? icon;

  const CustomButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.backgroundColor,
    this.textColor,
    this.width,
    this.height = 52,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: height,
      child: ElevatedButton(
        // Disable button when loading
        onPressed: isLoading ? null : onPressed,
        
        // Custom styling if provided
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor ?? const Color(0xFF00BCD4),
          foregroundColor: textColor ?? Colors.white,
          disabledBackgroundColor: Colors.grey.shade300,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: isLoading ? 0 : 2,
        ),
        
        // Button content
        child: isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    text,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: textColor ?? Colors.white,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
