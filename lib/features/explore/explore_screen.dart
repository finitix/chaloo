import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/airpool.dart';
import '../../data/models/buddy.dart';
import '../../data/models/exchange.dart';
import '../../data/models/travel_group.dart';
import '../../state/app_controller.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final airpools = app.airpoolRequests.take(2).toList();
    final buddies = app.buddies.take(3).toList();
    final groups = app.groups.take(3).toList();
    final exchanges = app.nearbyExchangeRequests.take(2).toList();
    final train = app.trainProfile;
    final trainCount = app.trainFriends.length;

    return ChalooPage(
      glow: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
        children: [
          Text(
            'THE COMMUNITY',
            style: AppTextStyles.label.copyWith(color: AppColors.orange),
          ),
          const SizedBox(height: 5),
          Text('Explore together', style: AppTextStyles.h1),
          const SizedBox(height: 8),
          Text(
            'Share airport cabs, find travel companions and exchange cash safely — all inside Chaloo.',
            style: AppTextStyles.body.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _HubTile(
                  title: 'Airpool',
                  subtitle: '${app.airpoolRequests.length} open pools',
                  icon: Icons.flight_takeoff_rounded,
                  onTap: () => context.push(AppRoutes.airpool),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HubTile(
                  title: 'Buddies',
                  subtitle: '${app.buddies.length} nearby',
                  icon: Icons.people_alt_outlined,
                  onTap: () => context.push(AppRoutes.buddies),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _HubTile(
                  title: 'Train Friends',
                  subtitle: train == null ? 'Set up a journey' : '${train.trainNumber} • $trainCount matches',
                  icon: Icons.train_rounded,
                  onTap: () => context.push(AppRoutes.train),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HubTile(
                  title: 'Cash Exchange',
                  subtitle: '${app.nearbyExchangeRequests.length} nearby',
                  icon: Icons.currency_rupee_rounded,
                  onTap: () => context.push(AppRoutes.exchange),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              Expanded(
                child: Text('Airport pools', style: AppTextStyles.h3),
              ),
              GhostButton(
                label: 'View all',
                onPressed: () => context.push(AppRoutes.airpool),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (airpools.isEmpty)
            _EmptyLine(
              icon: Icons.flight_takeoff_rounded,
              message: 'No airport pools yet. Create one for your next flight.',
              onTap: () => context.push(AppRoutes.airpool),
            )
          else
            for (final request in airpools) ...[
              _AirpoolRow(
                request: request,
                onTap: () => context.push(AppRoutes.airpoolDetails(request.id)),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text('Travel buddies', style: AppTextStyles.h3),
              ),
              GhostButton(
                label: 'View all',
                onPressed: () => context.push(AppRoutes.buddies),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final buddy in buddies) ...[
            _BuddyRow(
              buddy: buddy,
              connected: app.isBuddyConnected(buddy.id),
              onTap: () => context.push(AppRoutes.buddyDetails(buddy.id)),
            ),
            const SizedBox(height: 9),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text('Your travel groups', style: AppTextStyles.h3),
              ),
              GhostButton(
                label: 'All groups',
                onPressed: () => context.push(AppRoutes.myGroups),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (groups.isEmpty)
            _EmptyLine(
              icon: Icons.groups_outlined,
              message: 'Groups you create from Airpool or buddies will appear here.',
              onTap: () => context.push(AppRoutes.myGroups),
            )
          else
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: groups.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final group = groups[index];
                  return _GroupCard(
                    group: group,
                    onTap: () => context.push(AppRoutes.groupDetails(group.id)),
                  );
                },
              ),
            ),
          if (exchanges.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text('Cash nearby', style: AppTextStyles.h3),
                ),
                GhostButton(
                  label: 'View all',
                  onPressed: () => context.push(AppRoutes.exchange),
                ),
              ],
            ),
            const SizedBox(height: 4),
            for (final request in exchanges) ...[
              _ExchangeRow(
                request: request,
                onTap: () => context.push(AppRoutes.exchangeDetails(request.id)),
              ),
              const SizedBox(height: 9),
            ],
          ],
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.privacy_tip_outlined,
                  size: 17,
                  color: AppColors.orange,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Phone numbers and train seat details are never shown publicly. '
                    'Cash exchange happens in person — Chaloo never asks for UPI PINs, card details or banking passwords.',
                    style: AppTextStyles.caption.copyWith(height: 1.5),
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

class _HubTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _HubTile({
    required this.title,
    required this.subtitle,
    required this.icon,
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
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: AppColors.orange),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _AirpoolRow extends StatelessWidget {
  final AirpoolRequest request;
  final VoidCallback onTap;

  const _AirpoolRow({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ProfileAvatar(
            name: request.creatorName,
            seed: request.avatarSeed,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        request.creatorName,
                        style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                      ),
                    ),
                    StatusBadge(
                      label: request.flightNumber,
                      color: AppColors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${request.airport} → ${request.finalDestination}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Formatters.dayMonth(request.travelDate)} • ${request.arrivalTime} • ${request.passengers} pax',
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _BuddyRow extends StatelessWidget {
  final TravelBuddy buddy;
  final bool connected;
  final VoidCallback onTap;

  const _BuddyRow({
    required this.buddy,
    required this.connected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          ProfileAvatar(
            name: buddy.name,
            seed: buddy.avatarSeed,
            size: 40,
            online: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${buddy.name}, ${buddy.age}',
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(width: 7),
                    TagPill(
                      label: connected ? 'Connected' : '${buddy.compatibility}% match',
                      color: connected ? AppColors.success : AppColors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${buddy.from} → ${buddy.to}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            '${Formatters.dayMonth(buddy.date)}\n${buddy.time}',
            textAlign: TextAlign.right,
            style: AppTextStyles.caption.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final TravelGroup group;
  final VoidCallback onTap;

  const _GroupCard({required this.group, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 196,
      child: ChalooCard(
        onTap: onTap,
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TagPill(
                  label: group.kind == GroupKind.airpool ? 'AIRPOOL' : 'BUDDIES',
                  color: AppColors.orange,
                ),
                const Spacer(),
                Text(
                  '${group.members.length} members',
                  style: AppTextStyles.caption.copyWith(fontSize: 9.5),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              group.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: 3),
            Text(
              '${group.source} → ${group.destination}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(fontSize: 10.5),
            ),
            const Spacer(),
            Row(
              children: [
                AvatarStack(
                  names: group.members.map((m) => m.name).toList(),
                  size: 22,
                ),
                const Spacer(),
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 13,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExchangeRow extends StatelessWidget {
  final ExchangeRequest request;
  final VoidCallback onTap;

  const _ExchangeRow({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              request.direction == ExchangeDirection.cashToOnline
                  ? Icons.smartphone_rounded
                  : Icons.payments_outlined,
              size: 19,
              color: AppColors.orange,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${Formatters.rupees(request.amount)} • ${request.direction.shortLabel}',
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  '${request.userName} • ${request.location}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback onTap;

  const _EmptyLine({
    required this.icon,
    required this.message,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: AppTextStyles.caption),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
