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
import '../../core/widgets/map_preview.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/airpool.dart';
import '../../data/models/connection_status.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';
import 'airpool_widgets.dart';

class AirpoolDetailsScreen extends StatelessWidget {
  final String requestId;

  const AirpoolDetailsScreen({super.key, required this.requestId});

  Future<void> _connect(
    BuildContext context,
    AppController app,
    AirpoolRequest request,
  ) async {
    final result = await app.connectAirpool(request);
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  void _openChat(BuildContext context, AppController app, AirpoolRequest request) {
    final conversation = app.conversationWithAirpool(request);
    if (conversation == null) {
      showAppSnack(
        context,
        'Chat is still loading. Try again in a moment.',
        error: true,
      );
      return;
    }
    context.push(AppRoutes.conversation(conversation.id));
  }

  Future<void> _createGroup(
    BuildContext context,
    AppController app,
    AirpoolRequest request,
  ) async {
    final controller = TextEditingController(
      text: 'Airport pool • ${request.finalDestination.split(' ').first}',
    );
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('Create Airpool group', style: AppTextStyles.h3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A shared group chat for this airport cab. Members can plan and book one ride.',
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 40,
              style: AppTextStyles.bodyStrong,
              decoration: const InputDecoration(hintText: 'Group name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Cancel',
              style: AppTextStyles.bodyStrong.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(
              controller.text.trim(),
            ),
            child: Text(
              'Create',
              style: AppTextStyles.bodyStrong.copyWith(
                color: AppColors.orange,
              ),
            ),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !context.mounted) return;
    final outcome = await app.createAirpoolGroup(
      request: request,
      name: name.isEmpty ? 'Airport pool' : name,
    );
    if (!context.mounted) return;
    if (!outcome.ok || outcome.value == null) {
      showAppSnack(context, outcome.message, error: true);
      return;
    }
    context.push(AppRoutes.groupDetails(outcome.value!.id));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final request = app.airpoolById(requestId);
        if (request == null) {
          return ChalooPage(
            child: Column(
              children: [
                const ChalooAppBar(title: 'Airpool request'),
                Expanded(
                  child: EmptyState(
                    icon: Icons.airplanemode_inactive_rounded,
                    title: 'Request not found',
                    message: 'This Airpool request is no longer available.',
                    actionLabel: 'Back to Airpool',
                    onAction: () => context.go(AppRoutes.airpool),
                  ),
                ),
              ],
            ),
          );
        }

        final isMine = request.isMine(app.meId);
        final mine = app.myAirpoolRequest;
        final compatibility = mine != null && !isMine
            ? app.airpoolCompatibility(mine, request)
            : null;
        final status = app.airpoolStatus(request.id);
        final connected = status == ConnectionStatus.connected;

        return ChalooPage(
          bottomBar: _bottomBar(
            context,
            app,
            request,
            isMine: isMine,
            status: status,
            compatibility: compatibility,
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Airpool request',
                subtitle: request.id,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    _Hero(request: request, isMine: isMine),
                    const SizedBox(height: 18),
                    MapPreview(
                      from: request.airportPoint,
                      to: request.destinationPoint,
                      height: 168,
                      fromLabel: request.airport,
                      toLabel: request.finalDestination,
                    ),
                    const SizedBox(height: 18),
                    _CreatorCard(
                      request: request,
                      status: status,
                      compatibility: compatibility,
                    ),
                    const SizedBox(height: 18),
                    ChalooCard(
                      child: Column(
                        children: [
                          LabelValueRow(
                            label: 'Departure city',
                            value: request.departureCity,
                          ),
                          LabelValueRow(
                            label: 'Nearby area',
                            value: request.nearbyArea,
                          ),
                          LabelValueRow(
                            label: 'Passengers',
                            value: '${request.passengers}',
                          ),
                          LabelValueRow(
                            label: 'Luggage',
                            value: request.luggage,
                          ),
                          LabelValueRow(
                            label: 'Preferred pick-up',
                            value: request.preferredTime,
                          ),
                          LabelValueRow(
                            label: 'Budget / person',
                            value: Formatters.rupees(request.budget),
                            valueStyle: AppTextStyles.title.copyWith(
                              color: AppColors.orange,
                            ),
                          ),
                          LabelValueRow(
                            label: 'Posted',
                            value: Formatters.relative(request.createdAt),
                          ),
                        ],
                      ),
                    ),
                    if (request.intro.trim().isNotEmpty) ...[
                      const SizedBox(height: 18),
                      ChalooCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('From ${request.creatorName.split(' ').first}',
                                style: AppTextStyles.h3),
                            const SizedBox(height: 7),
                            Text(
                              request.intro,
                              style: AppTextStyles.body.copyWith(fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (connected) ...[
                      const SizedBox(height: 18),
                      _ConnectedActions(
                        onChat: () => _openChat(context, app, request),
                        onCreateGroup: () =>
                            _createGroup(context, app, request),
                      ),
                    ],
                    if (isMine) ...[
                      const SizedBox(height: 22),
                      _MatchesPreview(app: app, mine: request),
                    ],
                    const SizedBox(height: 20),
                    const InfoBanner(
                      icon: Icons.shield_outlined,
                      message:
                          'Meet in a public arrivals area, confirm the flight and cab in person, and never share OTPs, UPI PINs or banking details. Chaloo does not verify government IDs.',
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

  Widget _bottomBar(
    BuildContext context,
    AppController app,
    AirpoolRequest request, {
    required bool isMine,
    required ConnectionStatus? status,
    required int? compatibility,
  }) {
    if (isMine) {
      return BottomCta(
        child: PrimaryButton(
          label: 'Find compatible travellers',
          icon: Icons.auto_awesome_rounded,
          onPressed: () => context.push(AppRoutes.airpoolFind),
        ),
        note: 'Match scores are local estimates based on your request.',
      );
    }
    if (status == ConnectionStatus.connected) {
      return BottomCta(
        child: Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Group',
                icon: Icons.group_add_rounded,
                onPressed: () => _createGroup(context, app, request),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrimaryButton(
                label: 'Open chat',
                icon: Icons.chat_bubble_outline_rounded,
                onPressed: () => _openChat(context, app, request),
              ),
            ),
          ],
        ),
        note: 'Keep plans inside Chaloo.',
      );
    }
    return BottomCta(
      child: PrimaryButton(
        label: 'Connect with ${request.creatorName.split(' ').first}',
        icon: Icons.person_add_alt_1_rounded,
        onPressed: () => _connect(context, app, request),
      ),
      note: compatibility == null
          ? 'Create your own request to see a compatibility score.'
          : '$compatibility% estimated compatibility with your arrival.',
    );
  }
}

class _Hero extends StatelessWidget {
  final AirpoolRequest request;
  final bool isMine;

  const _Hero({required this.request, required this.isMine});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF261708), Color(0xFF121212)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TagPill(
                label: request.flightNumber,
                icon: Icons.flight_takeoff_rounded,
                color: AppColors.orange,
              ),
              const SizedBox(width: 8),
              TagPill(label: request.airport.split(' ').first),
              const Spacer(),
              StatusBadge(
                label: isMine ? 'Your request' : 'Open',
                color: isMine ? AppColors.orange : AppColors.success,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${request.airport}\n→ ${request.finalDestination}',
            style: AppTextStyles.h2.copyWith(fontSize: 22, height: 1.28),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.event_rounded,
                size: 15,
                color: AppColors.orange,
              ),
              const SizedBox(width: 6),
              Text(
                '${Formatters.weekdayDayMonth(request.travelDate)} • ${request.arrivalTime}',
                style: AppTextStyles.captionStrong,
              ),
              const Spacer(),
              Text(
                'Lands ${request.arrivalTime}',
                style: AppTextStyles.caption.copyWith(fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreatorCard extends StatelessWidget {
  final AirpoolRequest request;
  final ConnectionStatus? status;
  final int? compatibility;

  const _CreatorCard({
    required this.request,
    required this.status,
    required this.compatibility,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      child: Row(
        children: [
          ProfileAvatar(
            name: request.creatorName,
            seed: request.avatarSeed,
            size: 46,
            showRing: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(request.creatorName, style: AppTextStyles.title),
                const SizedBox(height: 2),
                Text(
                  'Flying in from ${request.departureCity}',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 11,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Phone number hidden',
                      style: AppTextStyles.caption.copyWith(fontSize: 9.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (compatibility != null)
            CompatibilityBadge(score: compatibility!)
          else if (status == ConnectionStatus.connected)
            const StatusBadge(
              label: 'Connected',
              color: AppColors.success,
              icon: Icons.link_rounded,
            ),
        ],
      ),
    );
  }
}

class _ConnectedActions extends StatelessWidget {
  final VoidCallback onChat;
  final VoidCallback onCreateGroup;

  const _ConnectedActions({
    required this.onChat,
    required this.onCreateGroup,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 17,
                color: AppColors.success,
              ),
              const SizedBox(width: 7),
              Text(
                'Connected',
                style: AppTextStyles.bodyStrong.copyWith(
                  color: AppColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'You can chat privately and create a group to plan a shared cab together.',
            style: AppTextStyles.caption.copyWith(height: 1.45),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Message',
                  icon: Icons.chat_bubble_outline_rounded,
                  height: 44,
                  onPressed: onChat,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: PrimaryButton(
                  label: 'Create group',
                  icon: Icons.group_add_rounded,
                  height: 44,
                  onPressed: onCreateGroup,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MatchesPreview extends StatelessWidget {
  final AppController app;
  final AirpoolRequest mine;

  const _MatchesPreview({required this.app, required this.mine});

  @override
  Widget build(BuildContext context) {
    final matches = app.airpoolRequests
        .where((request) => !request.isMine(app.meId))
        .toList()
      ..sort(
        (a, b) => app
            .airpoolCompatibility(mine, b)
            .compareTo(app.airpoolCompatibility(mine, a)),
      );
    final top = matches.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          title: 'Compatible travellers',
          subtitle: 'Your request can pool with these arrivals',
          actionLabel: 'See all',
          onAction: () => context.push(AppRoutes.airpoolFind),
        ),
        const SizedBox(height: 10),
        if (top.isEmpty)
          const ChalooCard(
            child: Text(
              'No other requests yet. Share the app with your flight mates.',
              style: AppTextStyles.caption,
            ),
          )
        else
          for (final request in top) ...[
            AirpoolRequestCard(
              request: request,
              mine: false,
              dense: true,
              compatibility: app.airpoolCompatibility(mine, request),
              status: app.airpoolStatus(request.id),
              onTap: () =>
                  context.push(AppRoutes.airpoolDetails(request.id)),
              onConnect: () async {
                final result = await app.connectAirpool(request);
                if (!context.mounted) return;
                showAppSnack(context, result.message, error: !result.ok);
              },
            ),
            const SizedBox(height: 9),
          ],
      ],
    );
  }
}
