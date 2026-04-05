/**
 * =============================================================================
 * USER MODEL (MONGOOSE SCHEMA)
 * =============================================================================
 * 
 * This file defines the User schema for MongoDB using Mongoose.
 * 
 * SCHEMA DEFINITION:
 * A schema defines the structure of documents within a collection.
 * It specifies:
 * - Field names and types
 * - Validation rules
 * - Default values
 * - Indexes
 * 
 * SCHEMA FIELDS:
 * - name: User's full name (required)
 * - email: User's email address (required, unique)
 * - password: Hashed password (required, min 6 chars)
 * - createdAt: Account creation timestamp (auto-generated)
 * 
 * SECURITY:
 * - Password is hashed using bcrypt before saving
 * - Password field is excluded from queries by default
 * 
 * USAGE IN VIVA:
 * Q: Why hash passwords?
 * A: Hashing converts passwords into irreversible strings. If the
 *    database is compromised, attackers can't retrieve original
 *    passwords. bcrypt also adds salt to prevent rainbow table attacks.
 * 
 * Q: What is a Mongoose middleware (pre hook)?
 * A: Middleware functions execute during specific stages of the
 *    Mongoose lifecycle (save, validate, remove). Pre hooks run
 *    before the operation, post hooks run after.
 * =============================================================================
 */

const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

/**
 * User Schema Definition
 */
const userSchema = new mongoose.Schema({
  /**
   * User's full name
   * - Required field
   * - Trimmed to remove whitespace
   */
  name: {
    type: String,
    required: [true, 'Name is required'],
    trim: true,
    minlength: [2, 'Name must be at least 2 characters'],
    maxlength: [50, 'Name cannot exceed 50 characters'],
  },
  
  /**
   * User's email address
   * - Required and unique
   * - Stored in lowercase
   * - Validated for email format
   */
  email: {
    type: String,
    required: [true, 'Email is required'],
    unique: true,
    lowercase: true,
    trim: true,
    match: [
      /^\w+([.-]?\w+)*@\w+([.-]?\w+)*(\.\w{2,3})+$/,
      'Please enter a valid email address',
    ],
  },
  
  /**
   * User's password (hashed)
   * - Required field
   * - Minimum 6 characters
   * - Excluded from queries by default (select: false)
   */
  password: {
    type: String,
    required: [true, 'Password is required'],
    minlength: [6, 'Password must be at least 6 characters'],
    select: false, // Don't include in queries by default
  },
  
  /**
   * Account creation timestamp
   * - Automatically set on document creation
   */
  createdAt: {
    type: Date,
    default: Date.now,
  },
  
  /**
   * Password reset token (for forgot password)
   * - Generated when user requests password reset
   * - Stored as hashed value for security
   */
  resetPasswordToken: {
    type: String,
    select: false,
  },
  
  /**
   * Password reset token expiration
   * - Token is valid for limited time only
   */
  resetPasswordExpires: {
    type: Date,
    select: false,
  },
});

/**
 * =============================================================================
 * PRE-SAVE MIDDLEWARE (PASSWORD HASHING)
 * =============================================================================
 * 
 * This middleware runs before saving the document.
 * It hashes the password if it has been modified.
 * 
 * BCRYPT PROCESS:
 * 1. Generate a salt (random string)
 * 2. Combine salt with password
 * 3. Hash the combination
 * 4. Store the hash (includes salt)
 * 
 * SALT ROUNDS (10):
 * Higher rounds = more secure but slower
 * 10 rounds is a good balance for most applications
 */
userSchema.pre('save', async function (next) {
  // Only hash if password was modified (or is new)
  if (!this.isModified('password')) {
    return next();
  }
  
  try {
    // Generate salt with 10 rounds
    const salt = await bcrypt.genSalt(10);
    
    // Hash password with salt
    this.password = await bcrypt.hash(this.password, salt);
    
    next();
  } catch (error) {
    next(error);
  }
});

/**
 * =============================================================================
 * INSTANCE METHOD: COMPARE PASSWORD
 * =============================================================================
 * 
 * Compares a plain text password with the stored hash.
 * Used during login to verify credentials.
 * 
 * @param {string} candidatePassword - Plain text password to verify
 * @returns {Promise<boolean>} - True if password matches
 */
userSchema.methods.comparePassword = async function (candidatePassword) {
  return await bcrypt.compare(candidatePassword, this.password);
};

/**
 * =============================================================================
 * INSTANCE METHOD: TO JSON
 * =============================================================================
 * 
 * Custom JSON representation of user.
 * Removes sensitive fields (password, __v).
 */
userSchema.methods.toJSON = function () {
  const user = this.toObject();
  delete user.password;
  delete user.__v;
  return user;
};

// Create and export User model
const User = mongoose.model('User', userSchema);

module.exports = User;
