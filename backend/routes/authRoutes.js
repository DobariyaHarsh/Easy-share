/**
 * =============================================================================
 * AUTHENTICATION ROUTES
 * =============================================================================
 * 
 * This file defines the authentication API endpoints.
 * 
 * ENDPOINTS:
 * - POST /api/auth/register - Create new user account
 * - POST /api/auth/login - Authenticate existing user
 * 
 * ROUTE STRUCTURE:
 * Router → Validation Middleware → Controller Function
 * 
 * EXPRESS ROUTER:
 * Router is a mini Express application that handles routes.
 * It can be mounted on the main app at a specific path.
 * 
 * USAGE IN VIVA:
 * Q: Why separate routes from controller logic?
 * A: Separation of concerns. Routes define endpoints and validation,
 *    controllers contain business logic. This makes code more
 *    maintainable and testable.
 * =============================================================================
 */

const express = require('express');
const { body } = require('express-validator');
const authController = require('../controllers/authController');

const router = express.Router();

/**
 * =============================================================================
 * POST /api/auth/register
 * =============================================================================
 * 
 * Creates a new user account.
 * 
 * REQUEST BODY:
 * {
 *   "name": "John Doe",
 *   "email": "john@example.com",
 *   "password": "password123"
 * }
 * 
 * RESPONSE (Success - 201):
 * {
 *   "success": true,
 *   "message": "User registered successfully",
 *   "token": "jwt_token_here",
 *   "user": { "id": "...", "name": "...", "email": "..." }
 * }
 * 
 * VALIDATION:
 * - name: Required, 2-50 characters
 * - email: Required, valid email format
 * - password: Required, minimum 6 characters
 */
router.post(
  '/register',
  [
    // Validation middleware using express-validator
    body('name')
      .trim()
      .notEmpty()
      .withMessage('Name is required')
      .isLength({ min: 2, max: 50 })
      .withMessage('Name must be between 2 and 50 characters'),
    
    body('email')
      .trim()
      .notEmpty()
      .withMessage('Email is required')
      .isEmail()
      .withMessage('Please enter a valid email')
      .normalizeEmail(),
    
    body('password')
      .notEmpty()
      .withMessage('Password is required')
      .isLength({ min: 6 })
      .withMessage('Password must be at least 6 characters'),
  ],
  authController.register
);

/**
 * =============================================================================
 * POST /api/auth/login
 * =============================================================================
 * 
 * Authenticates an existing user.
 * 
 * REQUEST BODY:
 * {
 *   "email": "john@example.com",
 *   "password": "password123"
 * }
 * 
 * RESPONSE (Success - 200):
 * {
 *   "success": true,
 *   "message": "Login successful",
 *   "token": "jwt_token_here",
 *   "user": { "id": "...", "name": "...", "email": "..." }
 * }
 * 
 * VALIDATION:
 * - email: Required, valid email format
 * - password: Required
 */
router.post(
  '/login',
  [
    body('email')
      .trim()
      .notEmpty()
      .withMessage('Email is required')
      .isEmail()
      .withMessage('Please enter a valid email')
      .normalizeEmail(),
    
    body('password')
      .notEmpty()
      .withMessage('Password is required'),
  ],
  authController.login
);

/**
 * =============================================================================
 * POST /api/auth/forgot-password
 * =============================================================================
 * 
 * Initiates password reset by generating a reset token.
 * In production, this would send an email with reset link.
 * For demo, it returns the token directly.
 */
router.post(
  '/forgot-password',
  [
    body('email')
      .trim()
      .notEmpty()
      .withMessage('Email is required')
      .isEmail()
      .withMessage('Please enter a valid email')
      .normalizeEmail(),
  ],
  authController.forgotPassword
);

/**
 * =============================================================================
 * POST /api/auth/reset-password
 * =============================================================================
 * 
 * Resets password using the reset token.
 */
router.post(
  '/reset-password',
  [
    body('token')
      .notEmpty()
      .withMessage('Reset token is required'),
    body('newPassword')
      .notEmpty()
      .withMessage('New password is required')
      .isLength({ min: 6 })
      .withMessage('Password must be at least 6 characters'),
  ],
  authController.resetPassword
);

module.exports = router;
