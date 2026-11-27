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
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/payment.dart';
import '../../state/app_controller.dart';
import '../../state/session_controller.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final app = context.watch<AppController>();
    final profile = session.profile;

    return ChalooPage(
      glow: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'YOUR SPACE',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.orange,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text('Profile', style: AppTextStyles.h1),
                  ],
                ),
              ),
              CircleIconButton(
                icon: Icons.settings_outlined,
                filled: true,
                tooltip: 'Settings',
                onPressed: () => context.push(AppRoutes.settings),
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (profile == null)
            const ChalooCard(child: Text('Profile unavailable.'))
          else
            ChalooCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      ProfileAvatar(
                        name: profile.fullName,
                        seed: profile.avatarSeed,
                        size: 64,
                        showRing: true,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(profile.fullName, style: AppTextStyles.h3),
                            const SizedBox(height: 2),
                            Text(
                              '@${profile.username}',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.orange,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              Formatters.maskPhone(profile.phone),
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      const StatusBadge(
                        label: 'Not verified',
                        color: AppColors.warning,
                        icon: Icons.shield_outlined,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: profile.completionPercent / 100,
                      minHeight: 5,
                      backgroundColor: AppColors.cardElevated,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          profile.completionLabel,
                          style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                        ),
                      ),
                      Text(
                        '${profile.completionPercent}%',
                        style: AppTextStyles.captionStrong.copyWith(
                          fontSize: 10.5,
                          color: AppColors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SecondaryButton(
                    label: 'Edit profile',
                    icon: Icons.edit_outlined,
                    height: 46,
                    onPressed: () => context.push(AppRoutes.editProfile),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  value: '${app.conversations.length}',
                  label: 'Chats',
                  icon: Icons.chat_bubble_outline_rounded,
                  onTap: () => context.push(AppRoutes.chats),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _StatTile(
                  value: '${app.connectedBuddies.length}',
                  label: 'Buddies',
                  icon: Icons.people_alt_outlined,
                  onTap: () => context.push(AppRoutes.myBuddies),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _StatTile(
                  value: '${app.groups.length}',
                  label: 'Groups',
                  icon: Icons.groups_outlined,
                  onTap: () => context.push(AppRoutes.myGroups),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  icon: Icons.notifications_none_rounded,
                  label: 'Alerts',
                  badge: app.unreadNotifications,
                  onTap: () => context.push(AppRoutes.notifications),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _QuickAction(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Messages',
                  badge: app.unreadMessageCount,
                  onTap: () => context.push(AppRoutes.chats),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _QuickAction(
                  icon: Icons.bookmark_border_rounded,
                  label: 'Places',
                  onTap: () => context.push(AppRoutes.savedPlaces),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _MenuGroup(
            title: 'Account',
            children: [
              _MenuRow(
                icon: Icons.person_outline_rounded,
                label: 'Edit profile',
                value: 'Name, username, ID type',
                onTap: () => context.push(AppRoutes.editProfile),
              ),
              _MenuRow(
                icon: Icons.place_outlined,
                label: 'Saved places',
                value: '${session.savedPlaces.length} saved',
                onTap: () => context.push(AppRoutes.savedPlaces),
              ),
              _MenuRow(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Payment preferences',
                value: PaymentMethodX.fromName(
                  session.preferredPaymentMethod,
                ).label,
                onTap: () => context.push(AppRoutes.paymentMethods),
              ),
              _MenuRow(
                icon: Icons.health_and_safety_outlined,
                label: 'Emergency contact',
                value: profile?.emergencyContactName.isNotEmpty == true
                    ? profile!.emergencyContactName
                    : 'Not set',
                onTap: () => context.push(AppRoutes.emergencyContact),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MenuGroup(
            title: 'Travel community',
            children: [
              _MenuRow(
                icon: Icons.groups_outlined,
                label: 'My groups',
                value: '${app.groups.length}',
                onTap: () => context.push(AppRoutes.myGroups),
              ),
              _MenuRow(
                icon: Icons.people_outline_rounded,
                label: 'My buddies',
                value: '${app.connectedBuddies.length} connected',
                onTap: () => context.push(AppRoutes.myBuddies),
              ),
              _MenuRow(
                icon: Icons.chat_outlined,
                label: 'Messages',
                value: '${app.conversations.length}',
                onTap: () => context.push(AppRoutes.chats),
              ),
              _MenuRow(
                icon: Icons.flight_takeoff_rounded,
                label: 'My Airpool',
                value: app.myAirpoolRequest == null ? 'No active request' : 'Active',
                onTap: () => context.push(AppRoutes.airpool),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MenuGroup(
            title: 'Preferences',
            children: [
              _MenuRow(
                icon: Icons.tune_rounded,
                label: 'App settings',
                value: 'Notifications, privacy',
                onTap: () => context.push(AppRoutes.settings),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _MenuGroup(
            title: 'Support & legal',
            children: [
              _MenuRow(
                icon: Icons.help_outline_rounded,
                label: 'Help centre',
                onTap: () => context.push(AppRoutes.help),
              ),
              _MenuRow(
                icon: Icons.description_outlined,
                label: 'Terms of use',
                onTap: () => context.push(AppRoutes.terms),
              ),
              _MenuRow(
                icon: Icons.privacy_tip_outlined,
                label: 'Privacy policy',
                onTap: () => context.push(AppRoutes.privacy),
              ),
              _MenuRow(
                icon: Icons.info_outline_rounded,
                label: 'About Chaloo',
                value: 'v1.0.0',
                onTap: () => context.push(AppRoutes.about),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.science_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'FRONTEND DEMO',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Community posts and chats are live through Supabase. '
                  'No real money moves and identity documents are never verified.',
                  style: AppTextStyles.caption.copyWith(height: 1.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    GhostButton(
                      label: 'Log out',
                      icon: Icons.logout_rounded,
                      color: AppColors.textSecondary,
                      onPressed: () => _logout(context),
                    ),
                    const Spacer(),
                    GhostButton(
                      label: 'Reset device',
                      icon: Icons.restart_alt_rounded,
                      color: AppColors.error,
                      onPressed: () => _reset(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Column(
              children: [
                Image.asset(
                  'assets/images/chaloo_wordmark.png',
                  width: 90,
                  opacity: const AlwaysStoppedAnimation(0.5),
                ),
                const SizedBox(height: 6),
                Text(
                  '${AppConstants.tagline}  •  by ${AppConstants.company}',
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message:
          'Your profile, places and preferences stay on this device. Community posts already published stay in the cloud.',
      confirmLabel: 'Log out',
    );
    if (!confirmed || !context.mounted) return;
    await context.read<SessionController>().logout();
  }

  Future<void> _reset(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Reset this device?',
      message:
          'This signs you out and removes the locally saved profile, places and preferences. Community posts already published stay in the cloud. It cannot be undone.',
      confirmLabel: 'Reset everything',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<AppController>().resetAllData();
  }
}

class _MenuGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _MenuGroup({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 9),
          child: Text(title.toUpperCase(), style: AppTextStyles.label),
        ),
        ChalooCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1)
                  const Divider(height: 1, indent: 52),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;

  const _MenuRow({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Icon(icon, size: 19, color: AppColors.textSecondary),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                ),
              ),
              if (value != null)
                Flexible(
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: AppTextStyles.caption.copyWith(fontSize: 11),
                  ),
                ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _StatTile({
    required this.value,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 17, color: AppColors.orange),
          const SizedBox(height: 6),
          Text(value, style: AppTextStyles.h3),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final int badge;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 18, color: AppColors.white),
                  if (badge > 0)
                    Positioned(
                      right: -6,
                      top: -5,
                      child: Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.orange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: AppTextStyles.captionStrong.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
