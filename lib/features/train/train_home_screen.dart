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
import '../../core/widgets/inputs.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/connection_status.dart';
import '../../data/models/train.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';

class TrainHomeScreen extends StatefulWidget {
  const TrainHomeScreen({super.key});

  @override
  State<TrainHomeScreen> createState() => _TrainHomeScreenState();
}

class _TrainHomeScreenState extends State<TrainHomeScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _myTrainOnly = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final profile = app.trainProfile;
        final all = app.trainFriends;
        final filtered = all.where((friend) {
          if (profile != null && _myTrainOnly) {
            final sameTrain = friend.trainNumber == profile.trainNumber;
            final sameDate = _sameDay(friend.journeyDate, profile.journeyDate);
            if (!sameTrain || !sameDate) return false;
          }
          if (_query.isEmpty) return true;
          return friend.name.toLowerCase().contains(_query) ||
              friend.trainNumber.contains(_query) ||
              friend.trainName.toLowerCase().contains(_query) ||
              friend.boarding.toLowerCase().contains(_query) ||
              friend.destination.toLowerCase().contains(_query);
        }).toList()
          ..sort((a, b) {
            if (profile != null) {
              final byMatch = app
                  .trainCompatibility(b)
                  .compareTo(app.trainCompatibility(a));
              if (byMatch != 0) return byMatch;
            }
            return a.journeyDate.compareTo(b.journeyDate);
          });

        return ChalooPage(
          bottomBar: BottomCta(
            child: PrimaryButton(
              label: profile == null
                  ? 'Add your train journey'
                  : 'Update train journey',
              icon: profile == null
                  ? Icons.add_rounded
                  : Icons.edit_outlined,
              onPressed: () => context.push(AppRoutes.trainCreate),
            ),
            note:
                'Train friends are matched from your saved journey details. Seat numbers and phone numbers are never shown.',
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Train friends',
                subtitle: 'Meet co-passengers on your route',
                actions: [
                  CircleIconButton(
                    icon: profile == null
                        ? Icons.add_rounded
                        : Icons.edit_outlined,
                    filled: true,
                    tooltip: profile == null
                        ? 'Add journey'
                        : 'Edit journey',
                    onPressed: () => context.push(AppRoutes.trainCreate),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                  children: [
                    if (profile == null)
                      _JourneyPrompt(
                        onCreate: () => context.push(AppRoutes.trainCreate),
                      )
                    else
                      _JourneyCard(
                        profile: profile,
                        matches: filtered.length,
                        onEdit: () => context.push(AppRoutes.trainCreate),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SearchInput(
                            controller: _search,
                            hint: 'Search name or train',
                            onChanged: (value) =>
                                setState(() => _query = value.trim()),
                          ),
                        ),
                      ],
                    ),
                    if (profile != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ChoicePills<String>(
                              options: const ['My train', 'All trains'],
                              selected: _myTrainOnly ? 'My train' : 'All trains',
                              labelFor: (value) => value,
                              onSelected: (value) => setState(
                                () => _myTrainOnly = value == 'My train',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${filtered.length} found',
                            style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (filtered.isEmpty)
                      EmptyState(
                        icon: Icons.train_outlined,
                        title: 'No co-passengers found',
                        message: profile == null
                            ? 'Create your train profile to see travellers on the same train.'
                            : 'Try showing all trains or a different search.',
                        actionLabel: profile != null && _myTrainOnly
                            ? 'Show all trains'
                            : null,
                        onAction: profile != null && _myTrainOnly
                            ? () => setState(() => _myTrainOnly = false)
                            : null,
                      )
                    else
                      for (final friend in filtered) ...[
                        _TrainFriendCard(friend: friend, app: app),
                        const SizedBox(height: 10),
                      ],
                    const SizedBox(height: 6),
                    const InfoBanner(
                      icon: Icons.visibility_off_outlined,
                      message:
                          'Your phone number and exact seat are never shown. Chat stays inside Chaloo, and you can block or report anyone.',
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

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _JourneyPrompt extends StatelessWidget {
  final VoidCallback onCreate;

  const _JourneyPrompt({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      gradient: LinearGradient(
        colors: [
          AppColors.orange.withValues(alpha: 0.16),
          AppColors.card,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: AppColors.orange.withValues(alpha: 0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.train_rounded,
                  size: 22,
                  color: AppColors.black,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Add your train journey',
                  style: AppTextStyles.h3.copyWith(fontSize: 17),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Share your train number, route and coach to find co-passengers. Your ID and selfie are never shared.',
            style: AppTextStyles.caption.copyWith(height: 1.5),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'Create train profile',
            icon: Icons.add_rounded,
            height: 46,
            onPressed: onCreate,
          ),
        ],
      ),
    );
  }
}

class _JourneyCard extends StatelessWidget {
  final TrainProfile profile;
  final int matches;
  final VoidCallback onEdit;

  const _JourneyCard({
    required this.profile,
    required this.matches,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.orangeGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'YOUR JOURNEY',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.black.withValues(alpha: 0.7),
                  ),
                ),
              ),
              GestureDetector(
                onTap: onEdit,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.edit_outlined,
                        size: 13,
                        color: AppColors.black,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Edit',
                        style: AppTextStyles.captionStrong.copyWith(
                          color: AppColors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            profile.trainName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.h2.copyWith(
              color: AppColors.black,
              fontSize: 22,
            ),
          ),
          Text(
            'Train ${profile.trainNumber}',
            style: AppTextStyles.captionStrong.copyWith(
              color: AppColors.black.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.black.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        profile.boarding,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: AppColors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.black,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        profile.destination,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: AppColors.black,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 12,
                      color: AppColors.black,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      Formatters.dayMonthYear(profile.journeyDate),
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10.5,
                        color: AppColors.black.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(
                      Icons.event_seat_outlined,
                      size: 12,
                      color: AppColors.black,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      profile.coachType,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 10.5,
                        color: AppColors.black.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.people_alt_rounded,
                size: 15,
                color: AppColors.black,
              ),
              const SizedBox(width: 6),
              Text(
                '$matches co-passenger${matches == 1 ? '' : 's'} on this train',
                style: AppTextStyles.captionStrong.copyWith(
                  color: AppColors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrainFriendCard extends StatelessWidget {
  final TrainFriend friend;
  final AppController app;

  const _TrainFriendCard({required this.friend, required this.app});

  @override
  Widget build(BuildContext context) {
    final status = app.trainFriendStatus(friend.id);
    final connected = status == ConnectionStatus.connected;
    final requested = status == ConnectionStatus.requested;
    final compatibility = app.trainProfile == null
        ? friend.compatibility
        : app.trainCompatibility(friend);

    return ChalooCard(
      onTap: () => context.push(AppRoutes.trainFriendDetails(friend.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfileAvatar(
                name: friend.name,
                seed: friend.avatarSeed,
                size: 44,
                showRing: connected,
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
                            friend.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.title.copyWith(fontSize: 14.5),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${friend.age}',
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${friend.trainName} • ${friend.trainNumber}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              CompatibilityBadge(score: compatibility, compact: true),
            ],
          ),
          const SizedBox(height: 12),
          RouteSummary(
            from: friend.boarding,
            to: friend.destination,
            trailing: Formatters.dayMonth(friend.journeyDate),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              TagPill(
                label: friend.language,
                icon: Icons.translate_rounded,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: InterestTags(
                  interests: friend.interests,
                  limit: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (connected)
                const StatusBadge(label: 'Friends', color: AppColors.success)
              else if (requested)
                const StatusBadge(
                  label: 'Request sent',
                  color: AppColors.warning,
                )
              else
                Text(
                  'Same train route',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
              const Spacer(),
              if (connected)
                SizedBox(
                  height: 36,
                  child: PrimaryButton(
                    label: 'Message',
                    icon: Icons.chat_bubble_outline_rounded,
                    expand: false,
                    height: 36,
                    onPressed: () {
                      final conversation =
                          app.conversationWithTrainFriend(friend);
                      if (conversation == null) {
                        showAppSnack(
                          context,
                          'Chat is still loading. Try again in a moment.',
                          error: true,
                        );
                        return;
                      }
                      context.push(AppRoutes.conversation(conversation.id));
                    },
                  ),
                )
              else
                SizedBox(
                  height: 36,
                  child: PrimaryButton(
                    label: 'Connect',
                    icon: Icons.person_add_alt_1_rounded,
                    expand: false,
                    height: 36,
                    onPressed: () async {
                      final result = await app.requestTrainFriend(friend);
                      if (!context.mounted) return;
                      showAppSnack(
                        context,
                        result.message,
                        error: !result.ok,
                      );
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
