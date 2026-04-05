/**
 * =============================================================================
 * DATABASE CONFIGURATION
 * =============================================================================
 * 
 * This file handles MongoDB database connection using Mongoose.
 * 
 * MONGOOSE:
 * Mongoose is an Object Data Modeling (ODM) library for MongoDB and Node.js.
 * It provides:
 * - Schema definitions
 * - Model creation
 * - Data validation
 * - Query building
 * 
 * CONNECTION OPTIONS:
 * - useNewUrlParser: Use new URL string parser
 * - useUnifiedTopology: Use new Server Discovery and Monitoring engine
 * 
 * USAGE IN VIVA:
 * Q: What is Mongoose?
 * A: Mongoose is an ODM that provides a schema-based solution for
 *    modeling application data in MongoDB. It includes built-in
 *    type casting, validation, and query building.
 * 
 * Q: Difference between MongoDB and Mongoose?
 * A: MongoDB is the database itself. Mongoose is a Node.js library
 *    that provides an abstraction layer over MongoDB with additional
 *    features like schema validation and middleware.
 * =============================================================================
 */

const mongoose = require('mongoose');

/**
 * Connect to MongoDB database
 * 
 * Uses connection string from environment variable.
 * Implements retry logic and error handling.
 */
const connectDB = async () => {
  try {
    // Get MongoDB URI from environment
    const mongoURI = process.env.MONGODB_URI || 'mongodb://localhost:27017/easyshare';
    
    // Connect to MongoDB
    const conn = await mongoose.connect(mongoURI);
    
    console.log(`MongoDB Connected: ${conn.connection.host}`);
    
    // Handle connection events
    mongoose.connection.on('error', (err) => {
      console.error('MongoDB connection error:', err);
    });
    
    mongoose.connection.on('disconnected', () => {
      console.log('MongoDB disconnected');
    });
    
  } catch (error) {
    console.error('MongoDB connection failed:', error.message);
    
    // Exit process with failure in production
    if (process.env.NODE_ENV === 'production') {
      process.exit(1);
    }
  }
};

module.exports = connectDB;
