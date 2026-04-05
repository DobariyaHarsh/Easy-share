import 'package:flutter/material.dart';

/// =============================================================================
/// CUSTOM TEXT FIELD WIDGET
/// =============================================================================
/// 
/// A reusable text input field with consistent styling across the app.
/// 
/// PURPOSE:
/// - Maintain consistent UI for all input fields
/// - Reduce code duplication
/// - Easy to modify styling in one place
/// 
/// PARAMETERS:
/// - controller: TextEditingController for managing input
/// - hintText: Placeholder text
/// - prefixIcon: Icon displayed before input
/// - suffixIcon: Widget displayed after input (e.g., visibility toggle)
/// - obscureText: Whether to hide text (for passwords)
/// - keyboardType: Type of keyboard to display
/// - validator: Validation function
/// - textCapitalization: How text should be capitalized
/// 
/// WIDGET COMPOSITION:
/// TextFormField (with InputDecoration)
///   ├── prefixIcon (Icon)
///   ├── hintText (String)
///   └── suffixIcon (Widget - optional)
/// 
/// USAGE IN VIVA:
/// Q: Why create a custom widget for TextField?
/// A: Custom widgets promote code reusability, maintain consistency,
///    and make it easier to change styling across the entire app.
/// =============================================================================

class CustomTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final bool enabled;
  final void Function(String)? onChanged;

  const CustomTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      enabled: enabled,
      onChanged: onChanged,
      
      // Styling
      style: const TextStyle(
        fontSize: 16,
        color: Color(0xFF333333),
      ),
      
      // Input decoration
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: Colors.grey.shade500,
          fontSize: 16,
        ),
        
        // Prefix icon
        prefixIcon: prefixIcon != null
            ? Icon(
                prefixIcon,
                color: Colors.grey.shade600,
                size: 22,
              )
            : null,
        
        // Suffix icon (e.g., password visibility toggle)
        suffixIcon: suffixIcon,
        
        // Error styling
        errorStyle: const TextStyle(
          fontSize: 12,
          color: Colors.red,
        ),
      ),
      
      // Validation function
      validator: validator,
    );
  }
}
