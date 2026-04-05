/**
 * =============================================================================
 * USER ROUTES
 * =============================================================================
 * 
 * API endpoints for user profile management.
 * All routes require authentication.
 * 
 * ENDPOINTS:
 * - GET /api/user/profile - Get user profile
 * - PUT /api/user/update-name - Update display name
 * - PUT /api/user/change-password - Change password
 * =============================================================================
 */

const express = require('express');
const { body } = require('express-validator');
const userController = require('../controllers/userController');
const authMiddleware = require('../middleware/authMiddleware');

const router = express.Router();

// All routes require authentication
router.use(authMiddleware);

/**
 * GET /api/user/profile
 * Get current user's profile
 */
router.get('/profile', userController.getProfile);

/**
 * PUT /api/user/update-name
 * Update user's display name
 */
router.put(
  '/update-name',
  [
    body('name')
      .trim()
      .notEmpty()
      .withMessage('Name is required')
      .isLength({ min: 2, max: 50 })
      .withMessage('Name must be between 2 and 50 characters'),
  ],
  userController.updateName
);

/**
 * PUT /api/user/change-password
 * Change user's password
 */
router.put(
  '/change-password',
  [
    body('oldPassword')
      .notEmpty()
      .withMessage('Current password is required'),
    body('newPassword')
      .notEmpty()
      .withMessage('New password is required')
      .isLength({ min: 6 })
      .withMessage('New password must be at least 6 characters'),
  ],
  userController.changePassword
);

module.exports = router;
