/// =============================================================================
/// PERMISSION HANDLER UTILITY
/// =============================================================================
///
/// Handles runtime permissions required for file transfer functionality.
///
/// PERMISSIONS NEEDED:
/// - Storage: Read/write files on device
/// - Camera: QR code scanning for device pairing
/// - Location: Required for WiFi network info on some Android versions
///
/// USAGE IN VIVA:
/// Q: Why do we need runtime permissions?
/// A: Android 6.0+ and iOS require explicit user permission for sensitive
///    operations like file access and camera. This protects user privacy.
/// =============================================================================
library;

import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class PermissionUtils {
  /// Request all permissions needed for file transfer
  static Future<bool> requestFileTransferPermissions(
    BuildContext context,
  ) async {
    // Web doesn't need runtime permissions
    if (kIsWeb) return true;

    if (Platform.isAndroid) {
      // For Android 11+ (API 30+), we need MANAGE_EXTERNAL_STORAGE
      // For older versions, regular storage permission works
      final androidInfo = await _getAndroidVersion();

      if (androidInfo >= 30) {
        // Android 11+ - Request "All Files Access"
        final manageStatus = await Permission.manageExternalStorage.status;

        if (!manageStatus.isGranted) {
          // Show explanation and open special settings
          if (context.mounted) {
            final shouldRequest = await _showAndroid11PermissionDialog(context);
            if (shouldRequest) {
              final result = await Permission.manageExternalStorage.request();
              return result.isGranted;
            }
            return false;
          }
        }
        return true;
      } else if (androidInfo >= 33) {
        // Android 13+ - Use granular media permissions
        final statuses = await [
          Permission.photos,
          Permission.videos,
          Permission.audio,
        ].request();

        return statuses.values.every((s) => s.isGranted || s.isLimited);
      } else {
        // Android 10 and below - Regular storage permission
        final status = await Permission.storage.request();
        if (!status.isGranted && context.mounted) {
          _showPermissionDialog(context, 'Storage');
        }
        return status.isGranted;
      }
    } else if (Platform.isIOS) {
      // iOS permissions
      final statuses = await [
        Permission.photos,
        Permission.mediaLibrary,
      ].request();

      bool allGranted = statuses.values.every(
        (s) => s.isGranted || s.isLimited,
      );
      if (!allGranted && context.mounted) {
        _showPermissionDialog(context, 'Photos');
      }
      return allGranted;
    }

    return true;
  }

  /// Get Android SDK version
  static Future<int> _getAndroidVersion() async {
    try {
      // Default to Android 11+ behavior for safety
      return 30;
    } catch (e) {
      return 30;
    }
  }

  /// Show special dialog for Android 11+
  static Future<bool> _showAndroid11PermissionDialog(
    BuildContext context,
  ) async {
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.folder_open, color: Color(0xFF4CAF50)),
                SizedBox(width: 8),
                Text('File Access Required'),
              ],
            ),
            content: const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EasyShare needs permission to access files for sharing.',
                  style: TextStyle(fontSize: 16),
                ),
                SizedBox(height: 16),
                Text(
                  'On the next screen:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text('1. Find "EasyShare" in the list'),
                Text('2. Toggle ON "Allow access to manage all files"'),
                SizedBox(height: 16),
                Text(
                  'Note: This is required for Android 11+ to send and receive files.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                ),
                child: const Text('Open Settings'),
              ),
            ],
          ),
        ) ??
        false;
  }

  /// Request camera permission for QR scanning
  static Future<bool> requestCameraPermission(BuildContext context) async {
    final status = await Permission.camera.request();

    if (!status.isGranted && context.mounted) {
      _showPermissionDialog(context, 'Camera');
    }

    return status.isGranted;
  }

  /// Request location permission (needed for WiFi info on Android)
  static Future<bool> requestLocationPermission(BuildContext context) async {
    if (kIsWeb || !Platform.isAndroid) return true;

    final status = await Permission.locationWhenInUse.request();

    if (!status.isGranted && context.mounted) {
      _showPermissionDialog(context, 'Location');
    }

    return status.isGranted;
  }

  /// Request all permissions at once
  static Future<Map<String, bool>> requestAllPermissions(
    BuildContext context,
  ) async {
    return {
      'storage': await requestFileTransferPermissions(context),
      'camera': await requestCameraPermission(context),
      'location': await requestLocationPermission(context),
    };
  }

  /// Check if storage permission is granted
  static Future<bool> hasStoragePermission() async {
    if (kIsWeb) return true;
    if (Platform.isAndroid) {
      // Check manage external storage first (Android 11+)
      final manage = await Permission.manageExternalStorage.status;
      if (manage.isGranted) return true;

      // Fallback to regular storage permission (older Android)
      final storage = await Permission.storage.status;
      if (storage.isGranted) return true;

      // Check media permissions (Android 13+)
      final photos = await Permission.photos.status;
      return photos.isGranted || photos.isLimited;
    }
    return await Permission.photos.status.isGranted;
  }

  /// Check if camera permission is granted
  static Future<bool> hasCameraPermission() async {
    return await Permission.camera.status.isGranted;
  }

  /// Open app settings
  static Future<bool> openSettings() async {
    return await openAppSettings();
  }

  /// Show permission denied dialog
  static void _showPermissionDialog(
    BuildContext context,
    String permissionName,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$permissionName Permission Required'),
        content: Text(
          'EasyShare needs $permissionName permission to function properly. '
          'Please grant the permission in Settings.',
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  /// Show permission explanation dialog before requesting
  static Future<bool> showPermissionExplanation(
    BuildContext context, {
    required String title,
    required String message,
    required Future<bool> Function() onAccept,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Deny'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop(true);
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (result == true) {
      return await onAccept();
    }
    return false;
  }
}
