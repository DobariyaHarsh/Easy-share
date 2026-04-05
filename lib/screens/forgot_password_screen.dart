/// =============================================================================
/// FORGOT PASSWORD SCREEN
/// =============================================================================
/// 
/// Screen for requesting a password reset token.
/// User enters their email and receives a reset code.
/// 
/// FLOW:
/// 1. User enters email
/// 2. Request sent to /api/auth/forgot-password
/// 3. Server generates token (in production, sends via email)
/// 4. Navigate to reset password screen with token
/// 
/// VIVA QUESTIONS:
/// Q: Why use a separate screen for forgot password?
/// A: Better UX by breaking down the process into simple steps.
///    Also allows for proper validation at each step.
/// =============================================================================
library;

import 'package:flutter/material.dart';
import '../services/user_service.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';
import 'reset_password_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final UserService _userService = UserService();
  
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  /// Validate email format
  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  /// Request password reset token
  Future<void> _handleForgotPassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await _userService.forgotPassword(
      _emailController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (result['success'] == true) {
      // For demo: show token in dialog and navigate
      // In production: tell user to check email
      if (result['resetToken'] != null) {
        _showTokenDialog(result['resetToken']);
      } else {
        _showSnackBar(
          'If the email exists, a reset link has been sent',
          Colors.green,
        );
      }
    } else {
      setState(() {
        _errorMessage = result['message'] ?? 'Failed to process request';
      });
    }
  }

  /// Show token dialog (for demo purposes)
  void _showTokenDialog(String token) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Token Generated'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'In production, this token would be sent via email.\n\nFor demo purposes, here is your reset token:',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                token,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Valid for 10 minutes',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ResetPasswordScreen(
                    email: _emailController.text.trim(),
                    prefilledToken: token,
                  ),
                ),
              );
            },
            child: const Text('Continue to Reset'),
          ),
        ],
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Forgot Password'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),

                // Icon
                Icon(
                  Icons.lock_reset,
                  size: 80,
                  color: Colors.blue.shade700,
                ),

                const SizedBox(height: 24),

                // Title
                const Text(
                  'Reset Your Password',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 12),

                // Subtitle
                Text(
                  'Enter your email address and we\'ll send you a code to reset your password.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                // Error Message
                if (_errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: Colors.red.shade700),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: Colors.red.shade700),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Email Field
                CustomTextField(
                  controller: _emailController,
                  hintText: 'Enter your email address',
                  prefixIcon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: _validateEmail,
                ),

                const SizedBox(height: 24),

                // Submit Button
                CustomButton(
                  text: 'Send Reset Code',
                  isLoading: _isLoading,
                  onPressed: _handleForgotPassword,
                ),

                const SizedBox(height: 16),

                // Back to Login
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Back to Login'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
