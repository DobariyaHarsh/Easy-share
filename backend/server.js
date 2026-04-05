/**
 * =============================================================================
 * EASYSHARE BACKEND - MAIN SERVER FILE
 * =============================================================================
 * 
 * This is the entry point for the EasyShare backend server.
 * 
 * RESPONSIBILITIES:
 * 1. Load environment variables
 * 2. Initialize Express application
 * 3. Configure middleware (CORS, JSON parsing)
 * 4. Connect to MongoDB database
 * 5. Mount API routes
 * 6. Start HTTP server
 * 
 * MIDDLEWARE EXPLANATION:
 * - express.json(): Parses incoming JSON request bodies
 * - cors(): Enables Cross-Origin Resource Sharing for mobile app
 * 
 * USAGE IN VIVA:
 * Q: What is Express.js?
 * A: Express is a minimal and flexible Node.js web application framework
 *    that provides robust features for building web and mobile APIs.
 * 
 * Q: Why use dotenv?
 * A: dotenv loads environment variables from a .env file, keeping
 *    sensitive data (passwords, API keys) out of source code.
 * =============================================================================
 */

// Load environment variables from .env file
require('dotenv').config();

const express = require('express');
const cors = require('cors');
const connectDB = require('./config/database');
const authRoutes = require('./routes/authRoutes');
const userRoutes = require('./routes/userRoutes');
const historyRoutes = require('./routes/historyRoutes');

// Initialize Express application
const app = express();

// =============================================================================
// MIDDLEWARE CONFIGURATION
// =============================================================================

/**
 * CORS (Cross-Origin Resource Sharing)
 * 
 * Allows the Flutter app to make requests to this server.
 * Without CORS, browsers/apps would block cross-origin requests.
 */
app.use(cors());

/**
 * JSON Body Parser
 * 
 * Parses incoming requests with JSON payloads.
 * Makes request body available at req.body
 */
app.use(express.json());

/**
 * Request Logging Middleware (Development)
 * 
 * Logs all incoming requests for debugging.
 */
if (process.env.NODE_ENV === 'development') {
  app.use((req, res, next) => {
    console.log(`${req.method} ${req.path}`);
    next();
  });
}

// =============================================================================
// DATABASE CONNECTION
// =============================================================================

// Connect to MongoDB
connectDB();

// =============================================================================
// API ROUTES
// =============================================================================

/**
 * Health Check Endpoint
 * 
 * Used to verify server is running.
 * Useful for deployment monitoring.
 */
app.get('/', (req, res) => {
  res.json({
    success: true,
    message: 'EasyShare API Server is running',
    version: '1.0.0',
  });
});

/**
 * Authentication Routes
 * 
 * Mounted at /api/auth
 * Handles: /api/auth/register, /api/auth/login, /api/auth/forgot-password, /api/auth/reset-password
 */
app.use('/api/auth', authRoutes);

/**
 * User Profile Routes
 * 
 * Mounted at /api/user
 * Handles: /api/user/profile, /api/user/update-name, /api/user/change-password
 * All routes are protected (require authentication)
 */
app.use('/api/user', userRoutes);

/**
 * File History Routes
 * 
 * Mounted at /api/history
 * Handles CRUD for file transfer history
 * All routes are protected (require authentication)
 */
app.use('/api/history', historyRoutes);

// =============================================================================
// ERROR HANDLING
// =============================================================================

/**
 * 404 Handler
 * 
 * Catches requests to undefined routes.
 */
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: 'Route not found',
  });
});

/**
 * Global Error Handler
 * 
 * Catches all errors thrown in the application.
 * Returns consistent error response format.
 */
app.use((err, req, res, next) => {
  console.error('Error:', err.message);
  
  res.status(err.statusCode || 500).json({
    success: false,
    message: err.message || 'Internal Server Error',
  });
});

// =============================================================================
// START SERVER
// =============================================================================

const PORT = process.env.PORT || 5000;

app.listen(PORT, () => {
  console.log('='.repeat(50));
  console.log('EASYSHARE BACKEND SERVER');
  console.log('='.repeat(50));
  console.log(`Server running on port ${PORT}`);
  console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
  console.log(`API URL: http://localhost:${PORT}`);
  console.log('='.repeat(50));
});
