
/**
 * =============================================================================
 * AUTHENTICATION CONTROLLER
 * =============================================================================
 * 
 * This file contains the business logic for authentication operations.
 * 
 * FUNCTIONS:
 * - register: Create new user account
 * - login: Authenticate existing user
 * 
 * JWT (JSON WEB TOKEN):
 * A JWT is a compact, URL-safe token that contains claims (user info).
 * Structure: Header.Payload.Signature
 * 
 * JWT WORKFLOW:
 * 1. User logs in with credentials
 * 2. Server validates credentials
 * 3. Server generates JWT with user ID
 * 4. Client stores token securely
 * 5. Client sends token with subsequent requests
 * 6. Server verifies token for protected routes
 * 
 * USAGE IN VIVA:
 * Q: What is JWT?
 * A: JWT is a stateless authentication mechanism. It contains encoded
 *    user information and a signature. The server can verify the token
 *    without storing session data.
 * 
 * Q: Why use JWT instead of sessions?
 * A: JWT is stateless (server doesn't store sessions), works well with
 *    mobile apps and microservices, and scales easily. Sessions require
 *    server-side storage and are harder to scale.
 * 
 * Q: What's in a JWT payload?
 * A: Typically user ID, issued-at time (iat), expiration time (exp).
 *    Never include sensitive data like passwords.
 * =============================================================================
 */

const { validationResult } = require('express-validator');
const jwt = require('jsonwebtoken');
const User = require('../models/User');

/**
 * Generate JWT Token
 * 
 * Creates a signed JWT containing the user's ID.
 * Token expires based on JWT_EXPIRES_IN environment variable.
 * 
 * @param {string} userId - User's MongoDB _id
 * @returns {string} - Signed JWT token
 */
const generateToken = (userId) => {
  return jwt.sign(
    { id: userId },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '7d' }
  );
};

/**
 * =============================================================================
 * REGISTER CONTROLLER
 * =============================================================================
 * 
 * Creates a new user account.
 * 
 * FLOW:
 * 1. Validate request body
 * 2. Check if email already exists
 * 3. Create new user (password auto-hashed by model)
 * 4. Generate JWT token
 * 5. Return success response with token and user
 * 
 * @param {Request} req - Express request object
 * @param {Response} res - Express response object
 */
exports.register = async (req, res) => {
  try {
    // Check validation errors
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: errors.array()[0].msg,
        errors: errors.array(),
      });
    }

    const { name, email, password } = req.body;

    // Check if user already exists
    const existingUser = await User.findOne({ email });
    if (existingUser) {
      return res.status(400).json({
        success: false,
        message: 'Email already registered. Please login.',
      });
    }

    // Create new user
    const user = await User.create({
      name,
      email,
      password,
    });

    // Generate JWT token
    const token = generateToken(user._id);

    // Send success response
    res.status(201).json({
      success: true,
      message: 'User registered successfully',
      token,
      user: {
        _id: user._id,
        name: user.name,
        email: user.email,
        createdAt: user.createdAt,
      },
    });

  } catch (error) {
    console.error('Register error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error. Please try again.',
    });
  }
};

/**
 * =============================================================================
 * LOGIN CONTROLLER
 * =============================================================================
 * 
 * Authenticates an existing user.
 * 
 * FLOW:
 * 1. Validate request body
 * 2. Find user by email
 * 3. Verify password using bcrypt compare
 * 4. Generate JWT token
 * 5. Return success response with token and user
 * 
 * SECURITY:
 * - Generic error message for invalid credentials
 *   (don't reveal if email exists or password is wrong)
 * - Password comparison using bcrypt (timing-attack safe)
 * 
 * @param {Request} req - Express request object
 * @param {Response} res - Express response object
 */
exports.login = async (req, res) => {
  try {
    // Check validation errors
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: errors.array()[0].msg,
        errors: errors.array(),
      });
    }

    const { email, password } = req.body;

    // Normalize email to lowercase for lookup
    const normalizedEmail = email.toLowerCase().trim();
    
    console.log('Login attempt for:', normalizedEmail);

    // Find user by email (include password field)
    const user = await User.findOne({ email: normalizedEmail }).select('+password');
    
    console.log('User found:', user ? 'Yes' : 'No');
    
    // Check if user exists
    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password',
      });
    }

    // Verify password
    const isPasswordValid = await user.comparePassword(password);
    console.log('Password valid:', isPasswordValid);
    
    if (!isPasswordValid) {
      return res.status(401).json({
        success: false,
        message: 'Invalid email or password',
      });
    }

    // Generate JWT token
    const token = generateToken(user._id);

    // Send success response
    res.status(200).json({
      success: true,
      message: 'Login successful',
      token,
      user: {
        _id: user._id,
        name: user.name,
        email: user.email,
        createdAt: user.createdAt,
      },
    });

  } catch (error) {
    console.error('Login error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error. Please try again.',
    });
  }
};

/**
 * =============================================================================
 * FORGOT PASSWORD CONTROLLER
 * =============================================================================
 * 
 * Generates a password reset token.
 * In production: Send token via email
 * For demo: Return token in response
 */
exports.forgotPassword = async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: errors.array()[0].msg,
      });
    }

    const { email } = req.body;

    // Find user by email
    const user = await User.findOne({ email: email.toLowerCase().trim() });

    if (!user) {
      // Don't reveal if email exists (security)
      return res.status(200).json({
        success: true,
        message: 'If the email exists, a reset token has been generated',
      });
    }

    // Generate reset token (6-digit code for simplicity)
    const resetToken = Math.floor(100000 + Math.random() * 900000).toString();
    
    // Hash token before storing
    const crypto = require('crypto');
    const hashedToken = crypto.createHash('sha256').update(resetToken).digest('hex');

    // Save token and expiry to user
    user.resetPasswordToken = hashedToken;
    user.resetPasswordExpires = Date.now() + 10 * 60 * 1000; // 10 minutes
    await user.save({ validateBeforeSave: false });

    // In production, send email here
    // For demo, return token directly
    res.json({
      success: true,
      message: 'Password reset token generated',
      resetToken, // In production, remove this and send via email
      expiresIn: '10 minutes',
    });

  } catch (error) {
    console.error('Forgot password error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error. Please try again.',
    });
  }
};

/**
 * =============================================================================
 * RESET PASSWORD CONTROLLER
 * =============================================================================
 * 
 * Resets password using the reset token.
 */
exports.resetPassword = async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: errors.array()[0].msg,
      });
    }

    const { token, newPassword } = req.body;

    // Hash the provided token
    const crypto = require('crypto');
    const hashedToken = crypto.createHash('sha256').update(token).digest('hex');

    // Find user with valid token
    const user = await User.findOne({
      resetPasswordToken: hashedToken,
      resetPasswordExpires: { $gt: Date.now() },
    }).select('+password');

    if (!user) {
      return res.status(400).json({
        success: false,
        message: 'Invalid or expired reset token',
      });
    }

    // Update password
    user.password = newPassword;
    user.resetPasswordToken = undefined;
    user.resetPasswordExpires = undefined;
    await user.save();

    res.json({
      success: true,
      message: 'Password reset successful. Please login with your new password.',
    });

  } catch (error) {
    console.error('Reset password error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error. Please try again.',
    });
  }
};
