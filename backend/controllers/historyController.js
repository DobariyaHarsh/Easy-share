/**
 * =============================================================================
 * FILE HISTORY CONTROLLER
 * =============================================================================
 * 
 * Handles CRUD operations for file transfer history.
 * 
 * OPERATIONS:
 * - Create: Record new file transfer
 * - Read: Get all transfers / single transfer
 * - Update: Update transfer status
 * - Delete: Remove single record / clear all history
 * =============================================================================
 */

const { validationResult } = require('express-validator');
const FileHistory = require('../models/FileHistory');

/**
 * CREATE - Record a new file transfer
 */
exports.createHistory = async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: errors.array()[0].msg,
      });
    }

    const { fileName, fileSize, fileType, transferType, status, peerDevice } = req.body;

    const history = await FileHistory.create({
      userId: req.user._id,
      fileName,
      fileSize,
      fileType: fileType || 'other',
      transferType,
      status: status || 'success',
      peerDevice: peerDevice || 'Unknown Device',
    });

    res.status(201).json({
      success: true,
      message: 'Transfer recorded successfully',
      history,
    });
  } catch (error) {
    console.error('Create history error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
    });
  }
};

/**
 * READ - Get all transfer history for current user
 * Supports pagination and filtering
 */
exports.getHistory = async (req, res) => {
  try {
    const { page = 1, limit = 20, type, status } = req.query;
    
    // Build filter
    const filter = { userId: req.user._id };
    if (type && ['send', 'receive'].includes(type)) {
      filter.transferType = type;
    }
    if (status && ['success', 'failed', 'pending'].includes(status)) {
      filter.status = status;
    }

    // Get total count
    const total = await FileHistory.countDocuments(filter);

    // Get paginated results
    const history = await FileHistory.find(filter)
      .sort({ transferDateTime: -1 }) // Latest first
      .skip((page - 1) * limit)
      .limit(parseInt(limit));

    res.json({
      success: true,
      history,
      pagination: {
        total,
        page: parseInt(page),
        limit: parseInt(limit),
        pages: Math.ceil(total / limit),
      },
    });
  } catch (error) {
    console.error('Get history error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
    });
  }
};

/**
 * READ - Get single transfer record
 */
exports.getHistoryById = async (req, res) => {
  try {
    const history = await FileHistory.findOne({
      _id: req.params.id,
      userId: req.user._id,
    });

    if (!history) {
      return res.status(404).json({
        success: false,
        message: 'Transfer record not found',
      });
    }

    res.json({
      success: true,
      history,
    });
  } catch (error) {
    console.error('Get history by ID error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
    });
  }
};

/**
 * UPDATE - Update transfer status
 */
exports.updateHistory = async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: errors.array()[0].msg,
      });
    }

    const { status } = req.body;

    const history = await FileHistory.findOneAndUpdate(
      { _id: req.params.id, userId: req.user._id },
      { status },
      { new: true, runValidators: true }
    );

    if (!history) {
      return res.status(404).json({
        success: false,
        message: 'Transfer record not found',
      });
    }

    res.json({
      success: true,
      message: 'Transfer record updated',
      history,
    });
  } catch (error) {
    console.error('Update history error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
    });
  }
};

/**
 * DELETE - Remove single transfer record
 */
exports.deleteHistory = async (req, res) => {
  try {
    const history = await FileHistory.findOneAndDelete({
      _id: req.params.id,
      userId: req.user._id,
    });

    if (!history) {
      return res.status(404).json({
        success: false,
        message: 'Transfer record not found',
      });
    }

    res.json({
      success: true,
      message: 'Transfer record deleted',
    });
  } catch (error) {
    console.error('Delete history error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
    });
  }
};

/**
 * DELETE - Clear all history for current user
 */
exports.clearHistory = async (req, res) => {
  try {
    const result = await FileHistory.deleteMany({ userId: req.user._id });

    res.json({
      success: true,
      message: `Cleared ${result.deletedCount} transfer records`,
      deletedCount: result.deletedCount,
    });
  } catch (error) {
    console.error('Clear history error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
    });
  }
};

/**
 * GET - Transfer statistics for current user
 */
exports.getStats = async (req, res) => {
  try {
    const stats = await FileHistory.aggregate([
      { $match: { userId: req.user._id } },
      {
        $group: {
          _id: null,
          totalTransfers: { $sum: 1 },
          totalSent: {
            $sum: { $cond: [{ $eq: ['$transferType', 'send'] }, 1, 0] }
          },
          totalReceived: {
            $sum: { $cond: [{ $eq: ['$transferType', 'receive'] }, 1, 0] }
          },
          totalBytes: { $sum: '$fileSize' },
          successCount: {
            $sum: { $cond: [{ $eq: ['$status', 'success'] }, 1, 0] }
          },
          failedCount: {
            $sum: { $cond: [{ $eq: ['$status', 'failed'] }, 1, 0] }
          },
        },
      },
    ]);

    res.json({
      success: true,
      stats: stats[0] || {
        totalTransfers: 0,
        totalSent: 0,
        totalReceived: 0,
        totalBytes: 0,
        successCount: 0,
        failedCount: 0,
      },
    });
  } catch (error) {
    console.error('Get stats error:', error);
    res.status(500).json({
      success: false,
      message: 'Server error',
    });
  }
};
