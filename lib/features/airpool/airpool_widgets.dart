import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/airpool.dart';
import '../../data/models/connection_status.dart';
import '../community/widgets/community_widgets.dart';

class AirpoolRequestCard extends StatelessWidget {
  final AirpoolRequest request;
  final bool mine;
  final int? compatibility;
  final ConnectionStatus? status;
  final VoidCallback onTap;
  final VoidCallback? onConnect;
  final bool dense;

  const AirpoolRequestCard({
    super.key,
    required this.request,
    required this.mine,
    required this.onTap,
    this.compatibility,
    this.status,
    this.onConnect,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: EdgeInsets.all(dense ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfileAvatar(
                name: request.creatorName,
                seed: request.avatarSeed,
                size: dense ? 38 : 42,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            request.creatorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.title.copyWith(fontSize: 14),
                          ),
                        ),
                        if (mine) ...[
                          const SizedBox(width: 6),
                          Text(
                            'You',
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 10,
                              color: AppColors.orange,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        TagPill(
                          label: request.flightNumber,
                          icon: Icons.flight_takeoff_rounded,
                          color: AppColors.orange,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            request.arrivalTime,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (compatibility != null && !mine)
                CompatibilityBadge(score: compatibility!, compact: dense)
              else if (status == ConnectionStatus.connected)
                const StatusBadge(
                  label: 'Connected',
                  color: AppColors.success,
                  icon: Icons.link_rounded,
                ),
            ],
          ),
          const SizedBox(height: 13),
          RouteSummary(
            from: request.airport,
            to: request.finalDestination,
            lineHeight: 18,
          ),
          const SizedBox(height: 12),
          const DashedDivider(),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.event_rounded,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 5),
              Text(
                '${Formatters.dayMonth(request.travelDate)} • ${request.arrivalTime}',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
              const Spacer(),
              const Icon(
                Icons.people_alt_outlined,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                '${request.passengers}',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
              const SizedBox(width: 9),
              Text(
                '${Formatters.rupees(request.budget)} budget',
                style: AppTextStyles.captionStrong.copyWith(fontSize: 10.5),
              ),
            ],
          ),
          if (!mine && onConnect != null) ...[
            const SizedBox(height: 11),
            if (status == ConnectionStatus.requested)
              Row(
                children: [
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 13,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Connection request pending',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ],
              )
            else if (status != ConnectionStatus.connected)
              SizedBox(
                width: double.infinity,
                child: SecondaryButton(
                  label: 'Connect',
                  icon: Icons.person_add_alt_1_rounded,
                  height: 42,
                  onPressed: onConnect,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class AirpoolStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const AirpoolStat({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.cardElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: AppColors.orange),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(fontSize: 8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyStrong.copyWith(fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
