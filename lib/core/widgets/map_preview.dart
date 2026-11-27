import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// A lightweight decorative route sketch for cards and headers.
class RouteSketch extends StatelessWidget {
  final double height;
  final BorderRadius borderRadius;
  final String? fromLabel;
  final String? toLabel;
  final bool showLabels;

  const RouteSketch({
    super.key,
    this.height = 120,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.fromLabel,
    this.toLabel,
    this.showLabels = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _RouteSketchPainter()),
            if (showLabels) ...[
              if (fromLabel != null)
                Positioned(
                  left: 10,
                  top: 10,
                  child: _SketchLabel(text: fromLabel!, isStart: true),
                ),
              if (toLabel != null)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: _SketchLabel(text: toLabel!, isStart: false),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SketchLabel extends StatelessWidget {
  final String text;
  final bool isStart;

  const _SketchLabel({required this.text, required this.isStart});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: isStart ? AppColors.white : AppColors.orange,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteSketchPainter extends CustomPainter {
  const _RouteSketchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0D0D0D),
    );

    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 26) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final roadPaint = Paint()
      ..color = const Color(0xFF202020)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-20, size.height * 0.22),
      Offset(size.width + 20, size.height * 0.78),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.28, -10),
      Offset(size.width * 0.62, size.height + 10),
      roadPaint..strokeWidth = 4,
    );

    final start = Offset(size.width * 0.16, size.height * 0.7);
    final end = Offset(size.width * 0.84, size.height * 0.3);
    final route = ui.Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.74,
        size.width * 0.55,
        size.height * 0.2,
        end.dx,
        end.dy,
      );

    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.orange.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      route,
      Paint()
        ..color = AppColors.orange
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(start, 8, Paint()..color = AppColors.background);
    canvas.drawCircle(
      start,
      6,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(start, 2.4, Paint()..color = AppColors.orange);

    canvas.drawCircle(end, 10, Paint()..color = AppColors.background);
    canvas.drawCircle(end, 7, Paint()..color = AppColors.orange);
    canvas.drawCircle(end, 2.6, Paint()..color = AppColors.background);

    final carAngle = math.atan2(end.dy - start.dy, end.dx - start.dx);
    final carCenter = Offset(
      (start.dx + end.dx) / 2 + 10 * math.cos(carAngle + math.pi / 2),
      (start.dy + end.dy) / 2 + 8 * math.sin(carAngle + math.pi / 2),
    );
    canvas.save();
    canvas.translate(carCenter.dx, carCenter.dy);
    canvas.rotate(carAngle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: 16, height: 9),
        const Radius.circular(3),
      ),
      Paint()..color = AppColors.cardElevated,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(2, 0), width: 5, height: 7),
        const Radius.circular(2),
      ),
      Paint()..color = AppColors.orange,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A non-interactive OpenStreetMap preview with route polyline and markers.
class MapPreview extends StatefulWidget {
  final LatLng from;
  final LatLng to;
  final double height;
  final bool interactive;
  final String fromLabel;
  final String toLabel;
  final List<LatLng>? points;
  final bool approximate;

  const MapPreview({
    super.key,
    required this.from,
    required this.to,
    this.height = 180,
    this.interactive = false,
    this.fromLabel = 'Pickup',
    this.toLabel = 'Destination',
    this.points,
    this.approximate = true,
  });

  @override
  State<MapPreview> createState() => _MapPreviewState();
}

class _MapPreviewState extends State<MapPreview> {
  final MapController _controller = MapController();
  bool _tileError = false;
  bool _mapReady = false;

  List<LatLng> get _routePoints {
    final points = widget.points;
    if (points != null && points.length > 1) return points;
    return [widget.from, widget.to];
  }

  LatLngBounds get _bounds {
    final from = widget.from;
    final to = widget.to;
    if (from == to) {
      return LatLngBounds(
        LatLng(from.latitude - 0.01, from.longitude - 0.01),
        LatLng(from.latitude + 0.01, from.longitude + 0.01),
      );
    }
    return LatLngBounds.fromPoints(_routePoints);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                backgroundColor: const Color(0xFF0B0B0B),
                initialCameraFit: CameraFit.bounds(
                  bounds: _bounds,
                  padding: const EdgeInsets.all(48),
                ),
                interactionOptions: InteractionOptions(
                  flags: widget.interactive
                      ? InteractiveFlag.all
                      : InteractiveFlag.none,
                ),
                onMapReady: () {
                  if (mounted) setState(() => _mapReady = true);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: AppConstants.osmTileUrl,
                  userAgentPackageName: AppConstants.userAgentPackageName,
                  errorTileCallback: (tile, error, stackTrace) {
                    if (!_tileError && mounted) {
                      setState(() => _tileError = true);
                    }
                  },
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 9,
                      color: AppColors.orange.withValues(alpha: 0.16),
                    ),
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 3.5,
                      color: AppColors.orange,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: widget.from,
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      child: const _MapPin(
                        label: 'A',
                        color: AppColors.white,
                        textColor: AppColors.black,
                      ),
                    ),
                    Marker(
                      point: widget.to,
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      child: const _MapPin(
                        label: 'B',
                        color: AppColors.orange,
                        textColor: AppColors.black,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (!_mapReady)
              const ColoredBox(
                color: Color(0xFF0B0B0B),
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            if (_tileError)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 12,
                        color: AppColors.warning,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Map tiles unavailable — estimated route',
                        style: AppTextStyles.caption.copyWith(fontSize: 9.5),
                      ),
                    ],
                  ),
                ),
              ),
            if (!_tileError)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.background.withValues(alpha: 0.82),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: widget.approximate
                          ? AppColors.border
                          : AppColors.orange.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.approximate
                            ? Icons.timeline_rounded
                            : Icons.alt_route_rounded,
                        size: 11,
                        color: widget.approximate
                            ? AppColors.textMuted
                            : AppColors.orange,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.approximate ? 'ESTIMATED' : 'LIVE ROUTE',
                        style: AppTextStyles.caption.copyWith(
                          fontSize: 8.5,
                          letterSpacing: 0.4,
                          color: widget.approximate
                              ? AppColors.textMuted
                              : AppColors.orange,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Positioned(
              right: 6,
              bottom: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                color: AppColors.background.withValues(alpha: 0.72),
                child: Text(
                  AppConstants.osmAttribution,
                  style: AppTextStyles.caption.copyWith(fontSize: 8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;

  const _MapPin({
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.background, width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 6,
          ),
        ],
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: textColor,
          fontWeight: FontWeight.w700,
          fontSize: 11,
        ),
      ),
    );
  }
}
