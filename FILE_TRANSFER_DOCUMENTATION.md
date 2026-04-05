# EasyShare File Transfer Implementation

## Overview

This documentation describes the peer-to-peer file transfer functionality implemented in the EasyShare Flutter mobile application. The implementation enables direct device-to-device file transfer over local WiFi networks with metadata-only storage in MongoDB.

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                           EasyShare Architecture                         │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  ┌──────────────────┐                          ┌──────────────────┐     │
│  │   Device A       │                          │   Device B       │     │
│  │   (Sender)       │                          │   (Receiver)     │     │
│  │                  │                          │                  │     │
│  │  ┌────────────┐  │    UDP Broadcast         │  ┌────────────┐  │     │
│  │  │ Discovery  │◄─┼────────────────────────► │  │ Discovery  │  │     │
│  │  │ Service    │  │    Port 8888             │  │ Service    │  │     │
│  │  └────────────┘  │                          │  └────────────┘  │     │
│  │                  │                          │                  │     │
│  │  ┌────────────┐  │    HTTP File Transfer    │  ┌────────────┐  │     │
│  │  │  Transfer  │──┼────────────────────────► │  │   HTTP     │  │     │
│  │  │  Client    │  │    Port 8080             │  │   Server   │  │     │
│  │  └────────────┘  │    (Multipart Upload)    │  └────────────┘  │     │
│  │                  │                          │                  │     │
│  └────────────────┬─┘                          └─────────┬────────┘     │
│                   │                                      │              │
│                   │         ┌─────────────────┐         │              │
│                   │         │    Backend      │         │              │
│                   └────────►│   (Node.js)     │◄────────┘              │
│                             │                 │                         │
│                Metadata     │  ┌───────────┐  │    Metadata            │
│                Only         │  │  MongoDB  │  │    Only                │
│                             │  └───────────┘  │                         │
│                             │                 │                         │
│                             │  POST /history  │                         │
│                             │  GET /history   │                         │
│                             │  PUT /history   │                         │
│                             │  DELETE /history│                         │
│                             └─────────────────┘                         │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

## Data Flow

### 1. Device Discovery
```
1. Receiver: Starts HTTP server on port 8080
2. Receiver: Broadcasts presence via UDP on port 8888
3. Sender: Listens for UDP broadcasts
4. Sender: Displays discovered devices in UI
5. Alternative: Receiver shows QR code, Sender scans it
```

### 2. File Transfer (Send)
```
1. Sender selects files using file picker
2. Sender connects to receiver's HTTP server
3. Sender uploads file via multipart/form-data POST
4. Receiver saves file to local storage
5. Receiver responds with success/failure
6. Both devices save metadata to MongoDB via backend
```

### 3. File Transfer (Receive)
```
1. Receiver opens "Receive" screen
2. HTTP server starts listening on port 8080
3. Device broadcasts presence for discovery
4. Waits for incoming connections
5. Receives file stream and saves to storage
6. Sends confirmation to sender
7. Saves metadata to MongoDB via backend
```

## Project Structure

```
lib/
├── config/
│   └── api_config.dart          # API URLs and file transfer configuration
│
├── models/
│   ├── discovered_device.dart   # Device info for network discovery
│   ├── transfer_file.dart       # File metadata for transfer
│   ├── transfer_progress.dart   # Transfer state tracking
│   └── file_history.dart        # History entry model
│
├── services/
│   ├── device_discovery_service.dart  # UDP broadcast/listen for discovery
│   ├── file_transfer_service.dart     # HTTP server/client for transfer
│   └── history_service.dart           # Backend API for metadata
│
├── screens/
│   ├── home_screen.dart           # Main dashboard with Send/Receive buttons
│   ├── device_list_screen.dart    # Shows discovered devices
│   ├── file_picker_screen.dart    # File selection with preview
│   ├── transfer_progress_screen.dart  # Real-time transfer progress
│   ├── receive_waiting_screen.dart    # Receiver waiting mode
│   ├── qr_scanner_screen.dart     # QR code scanning for pairing
│   └── history_screen.dart        # Transfer history list
│
├── utils/
│   └── permission_utils.dart      # Runtime permission handling
│
└── widgets/
    └── feature_card.dart          # Reusable UI components

backend/
├── controllers/
│   └── historyController.js   # CRUD operations for file history
│
├── models/
│   └── FileHistory.js         # MongoDB schema for metadata
│
├── routes/
│   └── historyRoutes.js       # API endpoints definition
│
└── server.js                  # Express server setup
```

## API Endpoints

### File History (Metadata Only)

| Method | Endpoint | Description |
|--------|----------|-------------|
| POST | /api/history | Create transfer record |
| GET | /api/history | Get all transfers (paginated) |
| GET | /api/history/stats | Get transfer statistics |
| GET | /api/history/:id | Get single transfer |
| PUT | /api/history/:id | Update transfer status |
| DELETE | /api/history/:id | Delete single transfer |
| DELETE | /api/history | Clear all history |

### Request/Response Examples

**Create History Entry:**
```json
POST /api/history
Authorization: Bearer <jwt_token>

{
  "fileName": "photo.jpg",
  "fileSize": 1048576,
  "fileType": "image",
  "transferType": "send",
  "status": "success",
  "peerDevice": "iPhone"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Transfer recorded successfully",
  "history": {
    "_id": "...",
    "userId": "...",
    "fileName": "photo.jpg",
    "fileSize": 1048576,
    "fileType": "image",
    "transferType": "send",
    "status": "success",
    "peerDevice": "iPhone",
    "transferDateTime": "2024-01-15T10:30:00.000Z"
  }
}
```

## MongoDB Schema

```javascript
const fileHistorySchema = new mongoose.Schema({
  userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: true,
    index: true
  },
  fileName: {
    type: String,
    required: true,
    maxlength: 255
  },
  fileSize: {
    type: Number,
    required: true,
    min: 0
  },
  fileType: {
    type: String,
    enum: ['image', 'video', 'audio', 'document', 'apk', 'other'],
    default: 'other'
  },
  transferType: {
    type: String,
    enum: ['send', 'receive'],
    required: true
  },
  transferDateTime: {
    type: Date,
    default: Date.now
  },
  status: {
    type: String,
    enum: ['success', 'failed', 'pending'],
    default: 'success'
  },
  peerDevice: {
    type: String,
    default: 'Unknown Device'
  }
});
```

## Configuration

### API Configuration (api_config.dart)
```dart
static const int fileTransferPort = 8080;      // HTTP server port
static const int discoveryPort = 8888;          // UDP broadcast port
static const int maxFileSize = 500 * 1024 * 1024;  // 500 MB limit
static const int discoveryBroadcastInterval = 2;   // seconds
static const int discoveryTimeout = 10;            // seconds
static const int transferChunkSize = 64 * 1024;    // 64 KB
```

## Permissions Required

### Android (AndroidManifest.xml)
- INTERNET
- ACCESS_NETWORK_STATE
- ACCESS_WIFI_STATE
- CHANGE_WIFI_STATE
- ACCESS_FINE_LOCATION (for WiFi info on Android 10+)
- READ_EXTERNAL_STORAGE
- WRITE_EXTERNAL_STORAGE
- MANAGE_EXTERNAL_STORAGE
- READ_MEDIA_IMAGES/VIDEO/AUDIO (Android 13+)
- CAMERA (for QR scanning)

### iOS (Info.plist)
- NSCameraUsageDescription
- NSPhotoLibraryUsageDescription
- NSPhotoLibraryAddUsageDescription
- NSLocalNetworkUsageDescription
- NSBonjourServices

## Security Features

1. **Authentication**: All history API calls require JWT token
2. **File Size Validation**: Maximum 500 MB per file
3. **No File Overwriting**: Unique naming for received files
4. **Local Network Only**: Files transferred within LAN
5. **User Consent**: Permission dialogs for storage/camera access

## How to Use

### Sending Files:
1. Tap "Send" on home screen
2. Wait for devices to be discovered (or scan QR code)
3. Select target device
4. Choose files to send
5. Monitor progress
6. Done! History saved automatically

### Receiving Files:
1. Tap "Receive" on home screen
2. Server starts automatically
3. Share QR code with sender (optional)
4. Wait for incoming files
5. Files saved to EasyShare/Received folder
6. History saved automatically

## Dependencies Added

```yaml
dependencies:
  file_picker: ^8.0.0+1        # File selection
  path_provider: ^2.1.2        # Local storage paths
  permission_handler: ^11.3.0  # Runtime permissions
  network_info_plus: ^5.0.3    # WiFi information
  connectivity_plus: ^6.0.3    # Network status
  shelf: ^1.4.1                # HTTP server
  shelf_router: ^1.1.4         # Server routing
  mime: ^1.0.5                 # File type detection
  qr_flutter: ^4.1.0           # QR code generation
  mobile_scanner: ^5.1.1       # QR code scanning
  uuid: ^4.4.0                 # Device identification
```

## Error Handling

- Network errors: Graceful UI feedback with retry option
- Permission denied: Explanation dialogs with settings link
- Transfer failures: Automatic retry logic (optional)
- Device offline: Real-time status indicators
- Server port busy: Automatic port fallback (8081-8089)

## Future Improvements

1. **Resume Support**: Continue interrupted transfers
2. **Multiple File Queue**: Batch transfer with queuing
3. **Compression**: Optional zip compression for multiple files
4. **Encryption**: End-to-end encryption for sensitive files
5. **Transfer Speed**: Parallel chunk uploads for faster transfer
6. **Background Transfer**: Continue when app is minimized
