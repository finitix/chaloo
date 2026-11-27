import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/airpool.dart';
import '../../data/models/travel_group.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';
import 'airpool_widgets.dart';

class AirpoolHomeScreen extends StatelessWidget {
  const AirpoolHomeScreen({super.key});

  Future<void> _connect(
    BuildContext context,
    AppController app,
    AirpoolRequest request,
  ) async {
    final result = await app.connectAirpool(request);
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final mine = app.myAirpoolRequest;
        final others = app.airpoolRequests
            .where((request) => !request.isMine(app.meId))
            .toList();
        if (mine != null) {
          others.sort(
            (a, b) => app
                .airpoolCompatibility(mine, b)
                .compareTo(app.airpoolCompatibility(mine, a)),
          );
        }
        final preview = others.take(mine == null ? 3 : 4).toList();
        final airpoolGroups =
            app.groups.where((group) => group.kind == GroupKind.airpool).toList();

        return ChalooPage(
          bottomBar: BottomCta(
            child: PrimaryButton(
              label: mine == null
                  ? 'Create Airpool request'
                  : 'Find compatible travellers',
              icon: mine == null
                  ? Icons.add_road_rounded
                  : Icons.auto_awesome_rounded,
              onPressed: () => context.push(
                mine == null ? AppRoutes.airpoolCreate : AppRoutes.airpoolFind,
              ),
            ),
            note: 'Match scores are local estimates, not verified compatibility.',
          ),
          child: Column(
            children: [
              const ChalooAppBar(
                title: 'Airpool',
                subtitle: 'Share the airport cab',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 28),
                  children: [
                    if (mine != null)
                      _MyRequestCard(request: mine, app: app)
                    else
                      const _AirpoolIntro(),
                    const SizedBox(height: 26),
                    SectionTitle(
                      title: mine == null
                          ? 'Landing soon'
                          : 'Compatible travellers',
                      subtitle: mine == null
                          ? 'Travellers looking to share a cab from the airport'
                          : 'Ranked by flight, destination and timing',
                      actionLabel: 'See all',
                      onAction: () => context.push(AppRoutes.airpoolFind),
                    ),
                    const SizedBox(height: 10),
                    if (preview.isEmpty)
                      const ChalooCard(
                        child: EmptyState(
                          compact: true,
                          icon: Icons.flight_land_rounded,
                          title: 'No airport pools yet',
                          message:
                              'Create a request so other travellers can find you.',
                        ),
                      )
                    else
                      for (final request in preview) ...[
                        AirpoolRequestCard(
                          request: request,
                          mine: request.isMine(app.meId),
                          compatibility: mine == null
                              ? null
                              : app.airpoolCompatibility(mine, request),
                          status: app.airpoolStatus(request.id),
                          onTap: () => context.push(
                            AppRoutes.airpoolDetails(request.id),
                          ),
                          onConnect: () => _connect(context, app, request),
                          dense: true,
                        ),
                        const SizedBox(height: 9),
                      ],
                    if (airpoolGroups.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      SectionTitle(
                        title: 'Your Airpool groups',
                        actionLabel: 'All groups',
                        onAction: () => context.push(AppRoutes.myGroups),
                      ),
                      const SizedBox(height: 10),
                      for (final group in airpoolGroups)
                        _GroupRow(
                          group: group,
                          onTap: () =>
                              context.push(AppRoutes.groupDetails(group.id)),
                        ),
                    ],
                    const SizedBox(height: 28),
                    const SectionTitle(title: 'How Airpool works'),
                    const SizedBox(height: 12),
                    const _HowItWorks(),
                    const SizedBox(height: 18),
                    const InfoBanner(
                      icon: Icons.shield_outlined,
                      message:
                          'Meet at a public arrivals gate, confirm the flight number in person, and never share OTPs, UPI PINs or banking details. Chaloo does not verify government IDs.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AirpoolIntro extends StatelessWidget {
  const _AirpoolIntro();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1808), Color(0xFF120F0A)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.flight_takeoff_rounded,
                  color: AppColors.orange,
                  size: 23,
                ),
              ),
              const Spacer(),
              const TagPill(label: 'Airport pools'),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Same flight?\nSame cab.',
            style: AppTextStyles.h1.copyWith(fontSize: 27),
          ),
          const SizedBox(height: 8),
          Text(
            'Share your arrival details and find travellers landing around the same time. Split the cab, not the hassle.',
            style: AppTextStyles.body.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Create request',
                  icon: Icons.add_rounded,
                  height: 46,
                  onPressed: () => context.push(AppRoutes.airpoolCreate),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SecondaryButton(
                  label: 'Browse',
                  icon: Icons.search_rounded,
                  height: 46,
                  onPressed: () => context.push(AppRoutes.airpoolFind),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MyRequestCard extends StatelessWidget {
  final AirpoolRequest request;
  final AppController app;

  const _MyRequestCard({required this.request, required this.app});

  @override
  Widget build(BuildContext context) {
    final matches = app.airpoolRequests
        .where((other) => !other.isMine(app.meId))
        .where((other) => app.airpoolCompatibility(request, other) >= 70)
        .length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.orangeGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withValues(alpha: 0.16),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'YOUR AIRPOOL REQUEST',
                style: AppTextStyles.label.copyWith(
                  color: AppColors.black.withValues(alpha: 0.62),
                ),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.black.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  request.id,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.black,
                    fontSize: 8.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${request.flightNumber} • ${Formatters.dayMonth(request.travelDate)}',
                  style: AppTextStyles.title.copyWith(
                    color: AppColors.black,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                request.arrivalTime,
                style: AppTextStyles.captionStrong.copyWith(
                  color: AppColors.black.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${request.airport} → ${request.finalDestination}',
            style: AppTextStyles.captionStrong.copyWith(
              color: AppColors.black.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _OnOrangeStat(
                label: 'Passengers',
                value: '${request.passengers}',
              ),
              const SizedBox(width: 8),
              _OnOrangeStat(
                label: 'Matches',
                value: '$matches',
              ),
              const SizedBox(width: 8),
              _OnOrangeStat(
                label: 'Budget',
                value: Formatters.rupees(request.budget),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: Material(
              color: AppColors.black,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: () => context.push(AppRoutes.airpoolFind),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        size: 16,
                        color: AppColors.orange,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'View $matches compatible travellers',
                        style: AppTextStyles.captionStrong.copyWith(
                          color: AppColors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnOrangeStat extends StatelessWidget {
  final String label;
  final String value;

  const _OnOrangeStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.black.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: AppTextStyles.label.copyWith(
                fontSize: 7.5,
                color: AppColors.black.withValues(alpha: 0.55),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyStrong.copyWith(
                color: AppColors.black,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupRow extends StatelessWidget {
  final TravelGroup group;
  final VoidCallback onTap;

  const _GroupRow({required this.group, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          AvatarStack(
            names: group.members.map((member) => member.name).toList(),
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  group.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${group.members.length} members • ${Formatters.dayMonth(group.travelDate)} • ${group.time}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
          const StatusBadge(
            label: 'Group chat',
            color: AppColors.success,
            icon: Icons.chat_bubble_outline_rounded,
          ),
        ],
      ),
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    const steps = [
      (
        Icons.flight_land_rounded,
        'Share your arrival',
        'Add flight number, landing time and where you are headed.',
      ),
      (
        Icons.people_alt_rounded,
        'Find your pool',
        'See travellers with matching flights, destinations and timing.',
      ),
      (
        Icons.forum_rounded,
        'Plan together',
        'Connect, create a group and agree on one cab in group chat.',
      ),
    ];

    return ChalooCard(
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.orange.withValues(alpha: 0.24),
                    ),
                  ),
                  child: Icon(
                    steps[i].$1,
                    size: 16,
                    color: AppColors.orange,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Step ${i + 1}',
                            style: AppTextStyles.label.copyWith(
                              fontSize: 8.5,
                              color: AppColors.orange,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            steps[i].$2,
                            style: AppTextStyles.bodyStrong.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        steps[i].$3,
                        style: AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (i != steps.length - 1) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}
