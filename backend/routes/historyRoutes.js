/**
 * =============================================================================
 * FILE HISTORY ROUTES
 * =============================================================================
 * 
 * API endpoints for file transfer history management.
 * All routes require authentication.
 * 
 * ENDPOINTS:
 * - POST /api/history - Create transfer record
 * - GET /api/history - Get all transfers (paginated)
 * - GET /api/history/stats - Get transfer statistics
 * - GET /api/history/:id - Get single transfer
 * - PUT /api/history/:id - Update transfer status
 * - DELETE /api/history/:id - Delete single transfer
 * - DELETE /api/history - Clear all history
 * =============================================================================
 */

const express = require('express');
const { body } = require('express-validator');
const historyController = require('../controllers/historyController');
const authMiddleware = require('../middleware/authMiddleware');

const router = express.Router();

// All routes require authentication
router.use(authMiddleware);

/**
 * POST /api/history
 * Create a new transfer record
 */
router.post(
  '/',
  [
    body('fileName')
      .trim()
      .notEmpty()
      .withMessage('File name is required'),
    body('fileSize')
      .isInt({ min: 0 })
      .withMessage('File size must be a positive number'),
    body('transferType')
      .isIn(['send', 'receive'])
      .withMessage('Transfer type must be send or receive'),
    body('status')
      .optional()
      .isIn(['success', 'failed', 'pending'])
      .withMessage('Invalid status'),
    body('fileType')
      .optional()
      .isIn(['image', 'video', 'audio', 'document', 'apk', 'other'])
      .withMessage('Invalid file type'),
  ],
  historyController.createHistory
);

/**
 * GET /api/history
 * Get all transfer history (paginated)
 * Query params: page, limit, type (send/receive), status
 */
router.get('/', historyController.getHistory);

/**
 * GET /api/history/stats
 * Get transfer statistics
 */
router.get('/stats', historyController.getStats);

/**
 * GET /api/history/:id
 * Get single transfer record
 */
router.get('/:id', historyController.getHistoryById);

/**
 * PUT /api/history/:id
 * Update transfer status
 */
router.put(
  '/:id',
  [
    body('status')
      .isIn(['success', 'failed', 'pending'])
      .withMessage('Invalid status'),
  ],
  historyController.updateHistory
);

/**
 * DELETE /api/history/:id
 * Delete single transfer record
 */
router.delete('/:id', historyController.deleteHistory);

/**
 * DELETE /api/history
 * Clear all history
 */
router.delete('/', historyController.clearHistory);

module.exports = router;
