import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_helpers.dart';
import '../../services/media_service.dart';

/// Full-screen front-camera capture. The selfie step never opens the gallery,
/// and the lens is chosen by the app so the photo is a front-facing capture.
class SelfieCameraScreen extends StatefulWidget {
  const SelfieCameraScreen({super.key});

  @override
  State<SelfieCameraScreen> createState() => _SelfieCameraScreenState();
}

class _SelfieCameraScreenState extends State<SelfieCameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  bool _starting = true;
  bool _capturing = false;
  String? _error;
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (controller != null) {
        _controller = null;
        controller.dispose();
        if (mounted) setState(() => _starting = true);
      }
      return;
    }
    if (state == AppLifecycleState.resumed && _controller == null && mounted) {
      _start();
    }
  }

  Future<void> _start() async {
    if (mounted) {
      setState(() {
        _starting = true;
        _error = null;
        _blocked = false;
      });
    }
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _starting = false;
          _error =
              'No camera was found on this phone. A live selfie is required, so try a device with a front camera.';
        });
        return;
      }

      final front = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _starting = false;
      });
    } on CameraException {
      final denied = await Permission.camera.isPermanentlyDenied;
      if (!mounted) return;
      setState(() {
        _starting = false;
        _blocked = denied;
        _error = denied
            ? 'Camera access is blocked. Allow it in Settings to take your live selfie.'
            : 'Camera access is needed for the selfie step. Allow the camera and try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _starting = false;
        _error =
            'The camera could not be started. Close any other camera app and try again.';
      });
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _capturing || _starting) return;
    setState(() => _capturing = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      Navigator.of(context).pop(
        PickedMedia(bytes: bytes, name: file.name, path: file.path),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _capturing = false);
      showAppSnack(
        context,
        'The photo could not be taken. Hold still and try again.',
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_controller != null)
            _buildPreview(_controller!)
          else
            const ColoredBox(color: Colors.black),
          if (_controller != null)
            const IgnorePointer(child: CustomPaint(painter: _FaceGuidePainter())),
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                const Spacer(),
                _buildBottomBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(CameraController controller) {
    final preview = controller.value.previewSize;
    if (preview == null) return const ColoredBox(color: Colors.black);
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: preview.height,
          height: preview.width,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: _capturing ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
            style: IconButton.styleFrom(
              backgroundColor: Colors.black.withValues(alpha: 0.45),
              foregroundColor: AppColors.white,
            ),
            tooltip: 'Cancel',
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Live selfie',
                  style: AppTextStyles.h3.copyWith(color: AppColors.white),
                ),
                Text(
                  'Front camera • gallery is disabled',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.white.withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: AppColors.warning,
                size: 26,
              ),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: MediaService.openSystemSettings,
                      child: Text(
                        'Open settings',
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _start,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.orange,
                        foregroundColor: AppColors.black,
                      ),
                      child: Text(
                        _blocked ? 'Try again' : 'Allow camera',
                        style: AppTextStyles.bodyStrong
                            .copyWith(color: AppColors.black),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (_starting) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 56),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: AppColors.orange),
            const SizedBox(height: 14),
            Text(
              'Starting the front camera…',
              style: AppTextStyles.caption.copyWith(color: AppColors.white),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Keep your face inside the oval, look at the lens and tap the shutter.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: AppColors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 18),
          Semantics(
            button: true,
            label: 'Take selfie',
            child: GestureDetector(
              onTap: _capturing ? null : _capture,
              child: Container(
                width: 78,
                height: 78,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.9),
                    width: 3,
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _capturing ? AppColors.textMuted : AppColors.orange,
                  ),
                  child: _capturing
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppColors.black,
                          ),
                        )
                      : const Icon(
                          Icons.camera_alt_rounded,
                          color: AppColors.black,
                          size: 30,
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'The photo is uploaded only when you finish setup.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.white.withValues(alpha: 0.6),
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _FaceGuidePainter extends CustomPainter {
  const _FaceGuidePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final oval = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.42),
      width: size.width * 0.72,
      height: size.height * 0.4,
    );
    final scrim = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addOval(oval),
    );
    canvas.drawPath(
      scrim,
      Paint()..color = Colors.black.withValues(alpha: 0.5),
    );
    canvas.drawOval(
      oval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.orange.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _FaceGuidePainter oldDelegate) => false;
}
