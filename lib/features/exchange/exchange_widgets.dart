import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/exchange.dart';

class ExchangeDirectionIcon extends StatelessWidget {
  final ExchangeDirection direction;
  final double size;

  const ExchangeDirectionIcon({
    super.key,
    required this.direction,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.orange.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.2)),
      ),
      child: Icon(
        direction == ExchangeDirection.cashToOnline
            ? Icons.smartphone_rounded
            : Icons.payments_outlined,
        size: size * 0.48,
        color: AppColors.orange,
      ),
    );
  }
}

Color exchangeStatusColor(ExchangeStatus status) => switch (status) {
      ExchangeStatus.open => AppColors.success,
      ExchangeStatus.matched => AppColors.warning,
      ExchangeStatus.completed => AppColors.info,
      ExchangeStatus.cancelled => AppColors.textMuted,
    };

class ExchangeCard extends StatelessWidget {
  final ExchangeRequest request;
  final bool mine;
  final VoidCallback onTap;

  const ExchangeCard({
    super.key,
    required this.request,
    required this.mine,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExchangeDirectionIcon(direction: request.direction),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          Formatters.rupees(request.amount),
                          style: AppTextStyles.h3.copyWith(fontSize: 18),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            request.direction.shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption.copyWith(
                              fontSize: 10.5,
                              color: AppColors.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mine
                          ? 'Your request • ${request.id}'
                          : '${request.userName} • ${Formatters.distance(request.distanceKm)} away',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: request.status.label,
                color: exchangeStatusColor(request.status),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  request.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 12),
                ),
              ),
              Text(
                request.method,
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: Text(
                  request.availability,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatters.relative(request.createdAt),
                style: AppTextStyles.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
