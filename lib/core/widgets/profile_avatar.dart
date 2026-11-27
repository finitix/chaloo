import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

const List<List<Color>> _avatarGradients = [
  [Color(0xFFFF8A1F), Color(0xFFB83A00)],
  [Color(0xFFE0B15A), Color(0xFF7A4A00)],
  [Color(0xFFD08C77), Color(0xFF6E3126)],
  [Color(0xFFB7BFA6), Color(0xFF4E5740)],
  [Color(0xFFC9A9A6), Color(0xFF5C3A37)],
  [Color(0xFFF2A65A), Color(0xFF8A3C00)],
];

List<Color> avatarGradient(int seed) =>
    _avatarGradients[seed.abs() % _avatarGradients.length];

class ProfileAvatar extends StatelessWidget {
  final String name;
  final int seed;
  final double size;
  final Uint8List? imageBytes;
  final bool showRing;
  final bool online;

  const ProfileAvatar({
    super.key,
    required this.name,
    this.seed = 0,
    this.size = 44,
    this.imageBytes,
    this.showRing = false,
    this.online = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = avatarGradient(seed);
    final initials = _initials(name);
    Widget avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: showRing
            ? Border.all(color: AppColors.orange, width: 2)
            : Border.all(color: AppColors.border, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageBytes != null
          ? Image.memory(imageBytes!, fit: BoxFit.cover)
          : Center(
              child: Text(
                initials,
                style: AppTextStyles.title.copyWith(
                  fontSize: size * 0.34,
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
    );

    if (!online) return avatar;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        avatar,
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: size * 0.28,
            height: size * 0.28,
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.background, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}
