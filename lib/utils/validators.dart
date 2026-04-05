/// =============================================================================
/// FORM VALIDATORS
/// =============================================================================
/// 
/// This file contains validation functions for form inputs.
/// 
/// PURPOSE:
/// - Validate user input before sending to server
/// - Provide consistent error messages
/// - Prevent invalid API calls
/// 
/// USAGE IN VIVA:
/// Q: Why validate on client-side when server also validates?
/// A: Client-side validation provides immediate feedback to users,
///    reduces unnecessary network requests, and improves UX.
///    Server-side validation is still essential for security.
/// =============================================================================
library;

class Validators {
  // Private constructor to prevent instantiation
  Validators._();

  /// Validate email format
  /// 
  /// Uses regex pattern to check:
  /// - Contains @ symbol
  /// - Has valid domain format
  /// - No spaces or special characters
  static String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }

    // Email regex pattern
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Please enter a valid email address';
    }

    return null; // null means valid
  }

  /// Validate password
  /// 
  /// Requirements:
  /// - Minimum 6 characters
  /// - Not empty
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }

    return null;
  }

  /// Validate confirm password
  /// 
  /// Checks if passwords match
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != password) {
      return 'Passwords do not match';
    }

    return null;
  }

  /// Validate name
  /// 
  /// Requirements:
  /// - Not empty
  /// - At least 2 characters
  static String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name is required';
    }

    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }

    return null;
  }

  /// Validate required field
  static String? validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }
}
