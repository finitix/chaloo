import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/ui_helpers.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/mock_data/mock_data.dart';
import '../../../data/models/location_models.dart';

Future<PlaceSuggestion?> showPlacePicker(
  BuildContext context, {
  String title = 'Choose a place',
}) {
  return showAppSheet<PlaceSuggestion>(
    context,
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SheetHeader(title: title, subtitle: 'Pick from popular local places.'),
        Flexible(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            children: [
              for (final suggestion in MockPlaces.all)
                ListTile(
                  onTap: () => Navigator.of(context).pop(suggestion),
                  leading: const Icon(
                    Icons.place_outlined,
                    color: AppColors.orange,
                    size: 20,
                  ),
                  title: Text(
                    suggestion.name,
                    style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                  ),
                  subtitle: Text(
                    suggestion.address,
                    style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

Color compatibilityColor(int score) {
  if (score >= 85) return AppColors.success;
  if (score >= 70) return AppColors.orange;
  return AppColors.textMuted;
}

class CompatibilityBadge extends StatelessWidget {
  final int score;
  final bool compact;

  const CompatibilityBadge({
    super.key,
    required this.score,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = compatibilityColor(score);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome_rounded, size: compact ? 10 : 12, color: color),
          const SizedBox(width: 4),
          Text(
            '$score% match',
            style: AppTextStyles.caption.copyWith(
              fontSize: compact ? 9.5 : 10.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class InterestTags extends StatelessWidget {
  final List<String> interests;
  final int limit;
  final Color color;

  const InterestTags({
    super.key,
    required this.interests,
    this.limit = 4,
    this.color = AppColors.textSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final shown = interests.take(limit).toList();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final interest in shown) TagPill(label: interest, color: color),
      ],
    );
  }
}

class RouteSummary extends StatelessWidget {
  final String from;
  final String to;
  final String? trailing;
  final double dotSize;
  final double lineHeight;

  const RouteSummary({
    super.key,
    required this.from,
    required this.to,
    this.trailing,
    this.dotSize = 8,
    this.lineHeight = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: dotSize,
              height: dotSize,
              decoration: const BoxDecoration(
                color: AppColors.orange,
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 1.4,
              height: lineHeight,
              margin: const EdgeInsets.symmetric(vertical: 3),
              color: AppColors.border,
            ),
            Container(
              width: dotSize,
              height: dotSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 2),
              ),
            ),
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                from,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
              ),
              SizedBox(height: lineHeight - 6),
              Text(
                to,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Text(trailing!, style: AppTextStyles.captionStrong),
        ],
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.h3),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(subtitle!, style: AppTextStyles.caption),
              ],
            ],
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            onTap: onAction,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Text(
                  actionLabel!,
                  style: AppTextStyles.captionStrong.copyWith(
                    color: AppColors.orange,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 11,
                  color: AppColors.orange,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
