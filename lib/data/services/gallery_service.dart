// lib/data/services/gallery_service.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class GalleryService {
  /// Capture a widget and save it to the device gallery.
  /// Returns true if successful, false otherwise.
  static Future<bool> captureAndSave(
    ScreenshotController screenshotController, {
    String fileName = 'eticket',
  }) async {
    try {
      // Request storage permission
      final status = await _requestPermission();
      if (!status) {
        debugPrint('GalleryService: Storage permission denied');
        return false;
      }

      // Capture widget as image bytes
      final Uint8List? imageBytes = await screenshotController.capture(
        pixelRatio: 3.0,
      );

      if (imageBytes == null) {
        debugPrint('GalleryService: Failed to capture screenshot');
        return false;
      }

      // Save to gallery
      final result = await ImageGallerySaverPlus.saveImage(
        imageBytes,
        quality: 95,
        name: '${fileName}_${DateTime.now().millisecondsSinceEpoch}',
      );

      debugPrint('GalleryService: Save result = $result');
      return result['isSuccess'] == true || result['filePath'] != null;
    } catch (e) {
      debugPrint('GalleryService error: $e');
      return false;
    }
  }

  static Future<bool> _requestPermission() async {
    // Android 13+ uses READ_MEDIA_IMAGES, older uses STORAGE
    if (await Permission.photos.isGranted) return true;
    if (await Permission.storage.isGranted) return true;

    final photosStatus = await Permission.photos.request();
    if (photosStatus.isGranted) return true;

    final storageStatus = await Permission.storage.request();
    return storageStatus.isGranted;
  }
}
