/**
 * =============================================================================
 * AUTHENTICATION MIDDLEWARE
 * =============================================================================
 * 
 * This middleware protects routes that require authentication.
 * 
 * PURPOSE:
 * - Verify JWT token from request headers
 * - Attach user information to request object
 * - Block unauthorized access to protected routes
 * 
 * USAGE:
 * router.get('/protected-route', authMiddleware, controller);
 * 
 * HOW IT WORKS:
 * 1. Extract token from Authorization header (Bearer token)
 * 2. Verify token using JWT secret
 * 3. Find user from token payload (user ID)
 * 4. Attach user to req.user
 * 5. Call next() to proceed to route handler
 * 
 * AUTHORIZATION HEADER FORMAT:
 * Authorization: Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
 * 
 * USAGE IN VIVA:
 * Q: How does this middleware protect routes?
 * A: It intercepts requests before they reach the route handler.
 *    If the token is missing or invalid, it returns an error.
 *    Only requests with valid tokens proceed to the handler.
 * 
 * Q: What happens if the token expires?
 * A: jwt.verify throws an error with name 'TokenExpiredError'.
 *    The middleware catches this and returns a 401 response,
 *    prompting the client to re-authenticate.
 * =============================================================================
 */

const jwt = require('jsonwebtoken');
const User = require('../models/User');

/**
 * Authentication Middleware
 * 
 * Verifies JWT and attaches user to request.
 */
const authMiddleware = async (req, res, next) => {
  try {
    // Get token from header
    const authHeader = req.headers.authorization;
    
    // Check if header exists and has correct format
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        message: 'Access denied. No token provided.',
      });
    }
    
    // Extract token (remove "Bearer " prefix)
    const token = authHeader.split(' ')[1];
    
    if (!token || token === 'null' || token === 'undefined') {
      return res.status(401).json({
        success: false,
        message: 'Access denied. Invalid token format.',
      });
    }
    
    // Verify token
    const decoded = jwt.verify(token, process.env.JWT_SECRET);
    
    // Find user from token
    const user = await User.findById(decoded.id);
    
    if (!user) {
      return res.status(401).json({
        success: false,
        message: 'User not found. Please login again.',
      });
    }
    
    // Attach user to request object
    req.user = user;
    
    // Proceed to next middleware/route handler
    next();
    
  } catch (error) {
    // Handle specific JWT errors
    if (error.name === 'TokenExpiredError') {
      return res.status(401).json({
        success: false,
        message: 'Token expired. Please login again.',
      });
    }
    
    if (error.name === 'JsonWebTokenError') {
      return res.status(401).json({
        success: false,
        message: 'Invalid token. Please login again.',
      });
    }
    
    // Generic error
    return res.status(500).json({
      success: false,
      message: 'Authentication failed.',
    });
  }
};

module.exports = authMiddleware;
