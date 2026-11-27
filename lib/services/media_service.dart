import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

class PickedMedia {
  final Uint8List bytes;
  final String name;
  final String path;

  const PickedMedia({
    required this.bytes,
    required this.name,
    required this.path,
  });
}

class MediaPickResult {
  final PickedMedia? media;
  final String? error;
  final bool cancelled;
  final bool permissionPermanentlyDenied;

  const MediaPickResult._({
    this.media,
    this.error,
    this.cancelled = false,
    this.permissionPermanentlyDenied = false,
  });

  const MediaPickResult.success(PickedMedia media) : this._(media: media);
  const MediaPickResult.cancelled() : this._(cancelled: true);
  const MediaPickResult.failure(
    String error, {
    bool permissionPermanentlyDenied = false,
  }) : this._(
          error: error,
          permissionPermanentlyDenied: permissionPermanentlyDenied,
        );
}

/// Images are read into memory for preview only. Nothing is written to
/// preferences, uploaded here, or logged.
abstract final class MediaService {
  /// Used only for the government ID image. Selfies never use the gallery.
  static Future<MediaPickResult> pickFromGallery() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1440,
      );
      if (file == null) return const MediaPickResult.cancelled();
      return MediaPickResult.success(
        PickedMedia(
          bytes: await file.readAsBytes(),
          name: file.name,
          path: file.path,
        ),
      );
    } catch (_) {
      return const MediaPickResult.failure(
        'Could not open the gallery. Try again.',
      );
    }
  }

  /// Runs face detection on the device. Returns `true` when at least one face
  /// is visible, `false` when none is found, and `null` when the check could
  /// not run (for example on a device without ML Kit support).
  ///
  /// This only checks that a face is present in the frame. It does not prove
  /// liveness or identity, and it never uploads the image.
  static Future<bool?> selfieContainsFace(String path) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.12,
      ),
    );
    try {
      final faces = await detector.processImage(InputImage.fromFilePath(path));
      return faces.isNotEmpty;
    } catch (_) {
      return null;
    } finally {
      await detector.close();
    }
  }

  static Future<void> openSystemSettings() => openAppSettings();
}
