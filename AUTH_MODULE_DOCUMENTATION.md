# EasyShare Authentication Module Documentation

## Project Overview

**EasyShare** is a mobile file sharing application that allows users to send and receive files wirelessly. This document covers the complete authentication module implementation.

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Frontend Implementation (Flutter)](#frontend-implementation-flutter)
3. [Backend Implementation (Node.js)](#backend-implementation-nodejs)
4. [Database Schema](#database-schema)
5. [API Documentation](#api-documentation)
6. [Security Features](#security-features)
7. [Setup Instructions](#setup-instructions)
8. [Viva Questions & Answers](#viva-questions--answers)

---

## Architecture Overview

```
┌─────────────────┐         HTTP/REST         ┌─────────────────┐
│                 │ ◄─────────────────────────►│                 │
│  Flutter App    │         JSON               │  Node.js Server │
│  (Frontend)     │                            │  (Backend)      │
│                 │                            │                 │
└─────────────────┘                            └────────┬────────┘
                                                        │
                                                        │ Mongoose ODM
                                                        │
                                               ┌────────▼────────┐
                                               │                 │
                                               │    MongoDB      │
                                               │   (Database)    │
                                               │                 │
                                               └─────────────────┘
```

### Communication Flow

1. **User Action**: User enters credentials and taps Login/Signup
2. **API Request**: Flutter sends POST request with JSON body
3. **Server Processing**: Node.js validates data, interacts with MongoDB
4. **Response**: Server returns JWT token and user data
5. **Token Storage**: Flutter stores token in secure storage
6. **Navigation**: App navigates to Home screen

---

## Frontend Implementation (Flutter)

### Project Structure

```
lib/
├── main.dart                    # App entry point
├── config/
│   └── api_config.dart          # API URLs and configuration
├── models/
│   ├── user_model.dart          # User data model
│   └── auth_response.dart       # API response model
├── services/
│   └── auth_service.dart        # Authentication logic
├── screens/
│   ├── splash_screen.dart       # Loading screen
│   ├── login_screen.dart        # Login UI
│   ├── signup_screen.dart       # Registration UI
│   └── home_screen.dart         # Dashboard
├── widgets/
│   ├── custom_text_field.dart   # Reusable input field
│   ├── custom_button.dart       # Reusable button
│   └── feature_card.dart        # Dashboard card
└── utils/
    └── validators.dart          # Form validation
```

### Key Widgets Explained

| Widget | Purpose | Usage |
|--------|---------|-------|
| `Scaffold` | Basic screen structure | All screens |
| `SafeArea` | Avoid system UI overlap | All screens |
| `SingleChildScrollView` | Scrollable content | Forms |
| `Column` | Vertical layout | Content arrangement |
| `Row` | Horizontal layout | Feature cards |
| `Container` | Styling wrapper | Logo, cards |
| `Form` | Form validation | Login, Signup |
| `TextFormField` | Input with validation | All inputs |
| `ElevatedButton` | Action buttons | Login, Signup |

### State Management

**Provider Pattern** is used for state management:

```dart
// In main.dart
ChangeNotifierProvider(
  create: (_) => AuthService(),
  child: MaterialApp(...),
)

// Access in any widget
final authService = Provider.of<AuthService>(context);
```

### Secure Token Storage

```dart
// Using flutter_secure_storage
final storage = FlutterSecureStorage();

// Store token
await storage.write(key: 'jwt_token', value: token);

// Read token
final token = await storage.read(key: 'jwt_token');

// Delete token (logout)
await storage.delete(key: 'jwt_token');
```

---

## Backend Implementation (Node.js)

### Project Structure

```
backend/
├── server.js                    # Entry point
├── package.json                 # Dependencies
├── .env                         # Environment variables
├── config/
│   └── database.js              # MongoDB connection
├── models/
│   └── User.js                  # User schema
├── routes/
│   └── authRoutes.js            # Auth endpoints
├── controllers/
│   └── authController.js        # Auth logic
└── middleware/
    └── authMiddleware.js        # JWT verification
```

### Key Dependencies

| Package | Purpose |
|---------|---------|
| `express` | Web framework |
| `mongoose` | MongoDB ODM |
| `bcryptjs` | Password hashing |
| `jsonwebtoken` | JWT generation/verification |
| `cors` | Cross-origin requests |
| `dotenv` | Environment variables |
| `express-validator` | Input validation |

---

## Database Schema

### User Collection

```javascript
{
  _id: ObjectId,          // Auto-generated
  name: String,           // Required, 2-50 chars
  email: String,          // Required, unique, lowercase
  password: String,       // Required, hashed, min 6 chars
  createdAt: Date         // Auto-generated
}
```

### Password Hashing Process

```
Original Password: "mypassword123"
        ↓
Generate Salt (10 rounds)
        ↓
Hash = bcrypt(password + salt)
        ↓
Stored: "$2a$10$N9qo8uLOickgx2ZMRZoMy..."
```

---

## API Documentation

### POST /api/auth/register

**Request:**
```json
{
  "name": "John Doe",
  "email": "john@example.com",
  "password": "password123"
}
```

**Response (201 Created):**
```json
{
  "success": true,
  "message": "User registered successfully",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "_id": "65f1a2b3c4d5e6f7g8h9i0j1",
    "name": "John Doe",
    "email": "john@example.com",
    "createdAt": "2024-03-14T10:30:00.000Z"
  }
}
```

### POST /api/auth/login

**Request:**
```json
{
  "email": "john@example.com",
  "password": "password123"
}
```

**Response (200 OK):**
```json
{
  "success": true,
  "message": "Login successful",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "_id": "65f1a2b3c4d5e6f7g8h9i0j1",
    "name": "John Doe",
    "email": "john@example.com",
    "createdAt": "2024-03-14T10:30:00.000Z"
  }
}
```

### Error Response Format

```json
{
  "success": false,
  "message": "Error description here"
}
```

---

## Security Features

### 1. Password Security
- Passwords hashed using bcrypt with 10 salt rounds
- Original passwords never stored
- Rainbow table attack prevention via salting

### 2. JWT Security
- Token signed with secret key
- Contains only user ID (no sensitive data)
- Expiration time enforced
- Transmitted via HTTPS in production

### 3. Input Validation
- Server-side validation using express-validator
- Client-side validation for UX
- SQL injection prevention (MongoDB)
- XSS prevention via input sanitization

### 4. Secure Storage
- JWT stored in encrypted storage (not SharedPreferences)
- iOS: Keychain
- Android: EncryptedSharedPreferences

---

## Setup Instructions

### Prerequisites
- Node.js (v18+)
- MongoDB (local or Atlas)
- Flutter SDK (3.10+)
- Android Studio / VS Code

### Backend Setup

```bash
# Navigate to backend folder
cd backend

# Install dependencies
npm install

# Create .env file (copy from .env.example)
# Update MongoDB URI and JWT_SECRET

# Start server
npm start
# or for development with auto-reload
npm run dev
```

### Frontend Setup

```bash
# Navigate to project root
cd easyshare

# Get Flutter dependencies
flutter pub get

# Update API URL in lib/config/api_config.dart
# Use your computer's IP for physical device testing

# Run app
flutter run
```

### API URL Configuration

For physical device testing, update `api_config.dart`:
```dart
// Find your IP: ipconfig (Windows) or ifconfig (Mac/Linux)
static const String baseUrl = 'http://192.168.1.100:5000';
```

---

## Integration with File Sharing

After authentication, the module enables:

1. **Protected API Calls**: File sharing endpoints require JWT
2. **User Identification**: Track who sends/receives files
3. **Session Management**: Auto-logout on token expiry
4. **Secure Transfer**: Only authenticated users can share

```dart
// Making authenticated API calls
final token = await authService.getToken();
final response = await http.get(
  Uri.parse('$baseUrl/api/files'),
  headers: {'Authorization': 'Bearer $token'},
);
```

---

## Viva Questions & Answers

### Q1: What is JWT and how does it work?
**A:** JWT (JSON Web Token) is a compact, URL-safe token format for securely transmitting information. It has three parts: Header (algorithm), Payload (claims/data), and Signature (verification). The server signs the token with a secret key, and clients include it in subsequent requests for authentication.

### Q2: Why hash passwords instead of encrypting them?
**A:** Hashing is one-way (irreversible), while encryption is two-way (reversible). If encrypted passwords are compromised along with the key, all passwords are exposed. With hashing, even if the database is breached, original passwords cannot be recovered.

### Q3: What is bcrypt salt and why is it important?
**A:** Salt is a random string added to the password before hashing. It ensures that identical passwords produce different hashes, preventing rainbow table attacks and making brute force attacks harder.

### Q4: Why use Provider for state management?
**A:** Provider is Flutter's recommended state management solution. It allows sharing state (like authentication status) across the widget tree without prop drilling, and automatically rebuilds widgets when state changes.

### Q5: What is the purpose of middleware in Express?
**A:** Middleware functions execute during the request-response cycle. They can modify requests, responses, end the cycle, or call the next middleware. Auth middleware verifies JWT tokens before allowing access to protected routes.

### Q6: Why use FlutterSecureStorage instead of SharedPreferences?
**A:** FlutterSecureStorage encrypts data using platform-specific secure storage (iOS Keychain, Android EncryptedSharedPreferences). SharedPreferences stores data in plain text, which is insecure for sensitive data like authentication tokens.

### Q7: What happens if the JWT token expires?
**A:** The server returns a 401 Unauthorized response. The client should detect this, clear the stored token, and redirect the user to the login screen for re-authentication.

### Q8: How does the Splash Screen determine where to navigate?
**A:** It reads the JWT token from secure storage. If a valid token exists, it navigates to the Home screen. If no token is found (or it's invalid), it navigates to the Login screen.

### Q9: Why validate on both client and server side?
**A:** Client-side validation provides immediate feedback and reduces unnecessary network requests. Server-side validation is essential for security since client-side validation can be bypassed.

### Q10: How does this authentication module protect file sharing features?
**A:** File sharing API endpoints require a valid JWT token in the Authorization header. Without authentication, users cannot access send/receive functionality. The token also identifies users for tracking file transfers.

---

## Conclusion

This authentication module provides a secure, scalable foundation for the EasyShare application. It follows industry best practices for:
- Secure password storage
- Stateless authentication via JWT
- Clean code architecture
- Responsive UI design

The module can be extended with additional features like:
- Password reset
- Social login (Google, Facebook)
- Two-factor authentication
- Session management

---

*Document prepared for LAB practical and viva preparation*
