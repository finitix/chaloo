import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/models.dart';
import '../../state/app_controller.dart';

class MyPlansScreen extends StatelessWidget {
  const MyPlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final airpool = app.myAirpoolRequest;
    final buddyPost = app.myBuddyPost;
    final train = app.trainProfile;
    final exchanges = app.myExchangeRequests;
    final groups = app.groups;
    final hasAnything = airpool != null ||
        buddyPost != null ||
        train != null ||
        exchanges.isNotEmpty ||
        groups.isNotEmpty;

    return ChalooPage(
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'My Plans',
            subtitle: 'Your live community posts',
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.orange,
              onRefresh: () => app.refreshCommunity(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 26),
                children: [
                  if (app.communityError != null) ...[
                    InfoBanner(
                      icon: Icons.cloud_off_outlined,
                      message: app.communityError!,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (!hasAnything)
                    const _EmptyPlans()
                  else ...[
                    const SectionHeader(
                      title: 'Airpool',
                      padding: EdgeInsets.only(bottom: 10),
                    ),
                    if (airpool == null)
                      _EmptyPlanCard(
                        icon: Icons.flight_takeoff_rounded,
                        title: 'No Airpool request',
                        message:
                            'Share your flight details so co-travellers can find you.',
                        actionLabel: 'Create request',
                        onAction: () => context.push(AppRoutes.airpoolCreate),
                      )
                    else
                      ChalooCard(
                        onTap: () => context.push(
                          AppRoutes.airpoolDetails(airpool.id),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.flight_takeoff_rounded,
                                  size: 18,
                                  color: AppColors.orange,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    airpool.flightNumber,
                                    style: AppTextStyles.title.copyWith(
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                const _StatusPill(label: 'Open'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${airpool.airport} → ${airpool.finalDestination}',
                              style: AppTextStyles.bodyStrong.copyWith(
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${Formatters.dayMonthYear(airpool.travelDate)} • ${airpool.arrivalTime} • ${airpool.passengers} traveller${airpool.passengers == 1 ? '' : 's'}',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    const SectionHeader(
                      title: 'Travel buddy post',
                      padding: EdgeInsets.only(bottom: 10),
                    ),
                    if (buddyPost == null)
                      _EmptyPlanCard(
                        icon: Icons.people_alt_rounded,
                        title: 'No travel buddy post',
                        message:
                            'Post a trip and let people heading the same way find you.',
                        actionLabel: 'Post your trip',
                        onAction: () => context.push(AppRoutes.buddyPost),
                      )
                    else
                      ChalooCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${buddyPost.from} → ${buddyPost.to}',
                              style: AppTextStyles.title.copyWith(fontSize: 14),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${Formatters.dayMonthYear(buddyPost.date)} • ${buddyPost.time} • ${Formatters.rupees(buddyPost.budget)}',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10.5,
                              ),
                            ),
                            if (buddyPost.interests.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                buddyPost.interests.take(4).join(' • '),
                                style: AppTextStyles.caption.copyWith(
                                  fontSize: 10,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () => context.push(AppRoutes.buddies),
                              child: const Text('View travellers'),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),
                    const SectionHeader(
                      title: 'Train journey',
                      padding: EdgeInsets.only(bottom: 10),
                    ),
                    if (train == null)
                      _EmptyPlanCard(
                        icon: Icons.train_rounded,
                        title: 'No train profile',
                        message:
                            'Add your train and journey date to find people in the same coach.',
                        actionLabel: 'Add train profile',
                        onAction: () => context.push(AppRoutes.trainCreate),
                      )
                    else
                      ChalooCard(
                        onTap: () => context.push(AppRoutes.train),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${train.trainName} (${train.trainNumber})',
                              style: AppTextStyles.title.copyWith(fontSize: 14),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${train.boarding} → ${train.destination} • ${Formatters.dayMonthYear(train.journeyDate)}',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10.5,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${train.coachType} · ${train.language} · seat details stay private',
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (exchanges.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      const SectionHeader(
                        title: 'Cash exchange',
                        padding: EdgeInsets.only(bottom: 10),
                      ),
                      for (final request in exchanges) ...[
                        ChalooCard(
                          onTap: () => context.push(
                            AppRoutes.exchangeDetails(request.id),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${request.direction.shortLabel} • ${Formatters.rupees(request.amount)}',
                                      style: AppTextStyles.bodyStrong.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${request.location} • ${request.status.label}',
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                      ],
                    ],
                    if (groups.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      const SectionHeader(
                        title: 'Groups',
                        padding: EdgeInsets.only(bottom: 10),
                      ),
                      for (final group in groups) ...[
                        ChalooCard(
                          onTap: () =>
                              context.push(AppRoutes.groupDetails(group.id)),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      group.name,
                                      style: AppTextStyles.bodyStrong.copyWith(
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${group.source} → ${group.destination} • ${group.members.length} members',
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textMuted,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                      ],
                    ],
                  ],
                  const SizedBox(height: 18),
                  InfoBanner(
                    icon: app.cloudAvailable
                        ? Icons.sync_rounded
                        : Icons.cloud_off_outlined,
                    message: app.cloudAvailable
                        ? 'This list refreshes from Supabase automatically and whenever another traveller makes a change.'
                        : 'Cloud sync is unavailable. Sign in again or check your connection.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyPlans extends StatelessWidget {
  const _EmptyPlans();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 24),
        const EmptyState(
          icon: Icons.map_outlined,
          title: 'Nothing planned yet',
          message:
              'Create an Airpool request, post a trip, add a train journey or ask for a cash exchange. Everything appears here and syncs live.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            _QuickStart(
              icon: Icons.flight_takeoff_rounded,
              label: 'Airpool',
              onTap: () => context.push(AppRoutes.airpoolCreate),
            ),
            _QuickStart(
              icon: Icons.people_alt_rounded,
              label: 'Travel buddy',
              onTap: () => context.push(AppRoutes.buddyPost),
            ),
            _QuickStart(
              icon: Icons.train_rounded,
              label: 'Train journey',
              onTap: () => context.push(AppRoutes.trainCreate),
            ),
            _QuickStart(
              icon: Icons.currency_exchange_rounded,
              label: 'Cash exchange',
              onTap: () => context.push(AppRoutes.exchangeCreate),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickStart extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickStart({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.orange),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.captionStrong.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPlanCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _EmptyPlanCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: AppColors.orange),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: AppTextStyles.caption.copyWith(
                    fontSize: 10.5,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: onAction,
                  child: Text(
                    actionLabel,
                    style: AppTextStyles.captionStrong.copyWith(
                      fontSize: 11.5,
                      color: AppColors.orange,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;

  const _StatusPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: AppColors.success.withValues(alpha: 0.28),
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          fontSize: 10,
          color: AppColors.success,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
