import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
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
import '../../data/models/buddy.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';

class BuddiesScreen extends StatefulWidget {
  const BuddiesScreen({super.key});

  @override
  State<BuddiesScreen> createState() => _BuddiesScreenState();
}

class _BuddiesScreenState extends State<BuddiesScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String _interest = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final buddies = app.buddies.where((buddy) {
          if (_interest != 'All' && !buddy.interests.contains(_interest)) {
            return false;
          }
          if (_query.trim().isEmpty) return true;
          return buddy.name.toLowerCase().contains(_query) ||
              buddy.from.toLowerCase().contains(_query) ||
              buddy.to.toLowerCase().contains(_query) ||
              buddy.interests.any(
                (interest) => interest.toLowerCase().contains(_query),
              );
        }).toList();

        return ChalooPage(
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Travel buddies',
                subtitle: 'Find people heading your way',
                actions: [
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.buddyPost),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppColors.orangeGradient,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.add_rounded,
                            size: 15,
                            color: AppColors.black,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Post',
                            style: AppTextStyles.captionStrong.copyWith(
                              color: AppColors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.myBuddies),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.people_alt_rounded,
                            size: 14,
                            color: AppColors.orange,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${app.connectedBuddies.length}',
                            style: AppTextStyles.captionStrong.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
                child: SearchInput(
                  controller: _search,
                  hint: 'Search name, route or interest',
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                ),
              ),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final interest in ['All', ...AppConstants.interests])
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoicePills<String>(
                          options: [interest],
                          selected: _interest,
                          labelFor: (value) => value,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          onSelected: (value) =>
                              setState(() => _interest = value),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: buddies.isEmpty
                    ? EmptyState(
                        icon: Icons.person_search_rounded,
                        title: 'No buddies found',
                        message:
                            'Try a different route, name or interest filter.',
                        actionLabel: _query.isEmpty && _interest == 'All'
                            ? null
                            : 'Clear filters',
                        onAction: _query.isEmpty && _interest == 'All'
                            ? null
                            : () {
                                _search.clear();
                                setState(() {
                                  _query = '';
                                  _interest = 'All';
                                });
                              },
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: [
                          for (final buddy in buddies) ...[
                            _BuddyCard(buddy: buddy, app: app),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 6),
                          const InfoBanner(
                            icon: Icons.lock_outline_rounded,
                            message:
                                'Profiles show first name, age band, route and interests only. Phone numbers are never exposed by default.',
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

class _BuddyCard extends StatelessWidget {
  final TravelBuddy buddy;
  final AppController app;

  const _BuddyCard({required this.buddy, required this.app});

  @override
  Widget build(BuildContext context) {
    final connected = app.isBuddyConnected(buddy.id);

    return ChalooCard(
      onTap: () => context.push(AppRoutes.buddyDetails(buddy.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ProfileAvatar(
                name: buddy.name,
                seed: buddy.avatarSeed,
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
                            buddy.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.title.copyWith(fontSize: 14.5),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${buddy.age}',
                          style: AppTextStyles.caption.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${Formatters.dayMonth(buddy.date)} • ${buddy.time}',
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ],
                ),
              ),
              CompatibilityBadge(score: buddy.compatibility, compact: true),
            ],
          ),
          const SizedBox(height: 12),
          RouteSummary(
            from: buddy.from,
            to: buddy.to,
            trailing: Formatters.rupees(buddy.budget),
          ),
          const SizedBox(height: 10),
          InterestTags(interests: buddy.interests, limit: 3),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.people_alt_outlined,
                size: 13,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Text(
                '${buddy.passengers} traveller${buddy.passengers == 1 ? '' : 's'}',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
              const Spacer(),
              if (connected)
                SizedBox(
                  height: 38,
                  child: PrimaryButton(
                    label: 'Message',
                    icon: Icons.chat_bubble_outline_rounded,
                    expand: false,
                    height: 38,
                    onPressed: () {
                      final conversation = app.conversationWithBuddy(buddy);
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
                  height: 38,
                  child: PrimaryButton(
                    label: 'Connect',
                    icon: Icons.person_add_alt_1_rounded,
                    expand: false,
                    height: 38,
                    onPressed: () async {
                      final result = await app.connectBuddy(buddy);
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
