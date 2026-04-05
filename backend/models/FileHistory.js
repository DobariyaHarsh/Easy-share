/**
 * =============================================================================
 * FILE HISTORY MODEL (MONGOOSE SCHEMA)
 * =============================================================================
 * 
 * Stores metadata about file transfers (NOT actual files).
 * 
 * PURPOSE:
 * - Track file transfer history for each user
 * - Store only metadata to optimize database storage
 * - Enable users to view their transfer history
 * 
 * FIELDS:
 * - userId: Reference to the user who made the transfer
 * - fileName: Name of the transferred file
 * - fileSize: Size of the file in bytes
 * - transferType: 'send' or 'receive'
 * - transferDateTime: When the transfer occurred
 * - status: 'success', 'failed', or 'pending'
 * - peerDevice: Name/ID of the other device (optional)
 * 
 * NOTE: No actual file content is stored in the database.
 * =============================================================================
 */

const mongoose = require('mongoose');

const fileHistorySchema = new mongoose.Schema({
  /**
   * Reference to the user who made this transfer
   */
  userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: [true, 'User ID is required'],
    index: true, // Index for faster queries
  },
  
  /**
   * Name of the transferred file
   */
  fileName: {
    type: String,
    required: [true, 'File name is required'],
    trim: true,
    maxlength: [255, 'File name too long'],
  },
  
  /**
   * Size of the file in bytes
   */
  fileSize: {
    type: Number,
    required: [true, 'File size is required'],
    min: [0, 'File size cannot be negative'],
  },
  
  /**
   * Type of file (extension category)
   * e.g., 'image', 'video', 'audio', 'document', 'other'
   */
  fileType: {
    type: String,
    enum: ['image', 'video', 'audio', 'document', 'apk', 'other'],
    default: 'other',
  },
  
  /**
   * Transfer type: send or receive
   */
  transferType: {
    type: String,
    enum: ['send', 'receive'],
    required: [true, 'Transfer type is required'],
  },
  
  /**
   * When the transfer occurred
   */
  transferDateTime: {
    type: Date,
    default: Date.now,
  },
  
  /**
   * Status of the transfer
   */
  status: {
    type: String,
    enum: ['success', 'failed', 'pending'],
    default: 'success',
  },
  
  /**
   * Name or identifier of the peer device (optional)
   */
  peerDevice: {
    type: String,
    trim: true,
    default: 'Unknown Device',
  },
});

/**
 * Index for efficient queries by user and date
 */
fileHistorySchema.index({ userId: 1, transferDateTime: -1 });

/**
 * Virtual for formatted file size
 */
fileHistorySchema.virtual('formattedSize').get(function() {
  const bytes = this.fileSize;
  if (bytes < 1024) return bytes + ' B';
  if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(2) + ' KB';
  if (bytes < 1024 * 1024 * 1024) return (bytes / (1024 * 1024)).toFixed(2) + ' MB';
  return (bytes / (1024 * 1024 * 1024)).toFixed(2) + ' GB';
});

/**
 * Ensure virtuals are included in JSON output
 */
fileHistorySchema.set('toJSON', { virtuals: true });
fileHistorySchema.set('toObject', { virtuals: true });

const FileHistory = mongoose.model('FileHistory', fileHistorySchema);

module.exports = FileHistory;
