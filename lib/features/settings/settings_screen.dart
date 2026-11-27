import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/payment.dart';
import '../../state/app_controller.dart';
import '../../state/session_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message:
          'Your saved profile, places and preferences stay on this device. Community posts already published stay in the cloud.',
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

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final app = context.watch<AppController>();

    return ChalooPage(
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Settings',
            subtitle: 'Privacy, alerts and account',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 26),
              children: [
                _Section(
                  title: 'Account',
                  rows: [
                    _Row(
                      icon: Icons.person_outline_rounded,
                      label: 'Edit profile',
                      value: session.profile?.username,
                      onTap: () => context.push(AppRoutes.editProfile),
                    ),
                    _Row(
                      icon: Icons.place_outlined,
                      label: 'Saved places',
                      value: '${session.savedPlaces.length} saved',
                      onTap: () => context.push(AppRoutes.savedPlaces),
                    ),
                    _Row(
                      icon: Icons.account_balance_wallet_outlined,
                      label: 'Payment preferences',
                      value: PaymentMethodX.fromName(
                        session.preferredPaymentMethod,
                      ).label,
                      onTap: () => context.push(AppRoutes.paymentMethods),
                    ),
                    _Row(
                      icon: Icons.health_and_safety_outlined,
                      label: 'Emergency contact',
                      value: session.profile?.emergencyContactName.isNotEmpty ==
                              true
                          ? session.profile!.emergencyContactName
                          : 'Not set',
                      onTap: () => context.push(AppRoutes.emergencyContact),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _Section(
                  title: 'Notifications',
                  rows: [
                    _ToggleRow(
                      icon: Icons.notifications_none_rounded,
                      label: 'Notifications',
                      subtitle: 'Ride and payment updates',
                      value: session.notificationsEnabled,
                      onChanged: session.setNotificationsEnabled,
                    ),
                    _ToggleRow(
                      icon: Icons.groups_outlined,
                      label: 'Community alerts',
                      subtitle: 'Airpool, buddies and train matches',
                      value: session.communityAlerts,
                      onChanged: session.setCommunityAlerts,
                    ),
                    _ToggleRow(
                      icon: Icons.near_me_outlined,
                      label: 'Nearby activity',
                      subtitle: 'Cash exchange requests around you',
                      value: session.nearbyAlerts,
                      onChanged: session.setNearbyAlerts,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _Section(
                  title: 'Privacy',
                  rows: [
                    _ToggleRow(
                      icon: Icons.my_location_rounded,
                      label: 'Location sharing',
                      subtitle:
                          'Used only when you tap current location. Never shared publicly.',
                      value: session.locationSharing,
                      onChanged: session.setLocationSharing,
                    ),
                    _Row(
                      icon: Icons.lock_outline_rounded,
                      label: 'Privacy policy',
                      onTap: () => context.push(AppRoutes.privacy),
                    ),
                    _Row(
                      icon: Icons.description_outlined,
                      label: 'Terms of use',
                      onTap: () => context.push(AppRoutes.terms),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _Section(
                  title: 'Support',
                  rows: [
                    _Row(
                      icon: Icons.help_outline_rounded,
                      label: 'Help centre',
                      onTap: () => context.push(AppRoutes.help),
                    ),
                    _Row(
                      icon: Icons.info_outline_rounded,
                      label: 'About Chaloo',
                      value: 'v1.0.0',
                      onTap: () => context.push(AppRoutes.about),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _Section(
                  title: 'Data controls',
                  rows: [
                    _Row(
                      icon: Icons.cloud_outlined,
                      label: 'Community data',
                      value:
                          '${app.buddies.length} buddies • ${app.groups.length} groups',
                    ),
                    _Row(
                      icon: Icons.restart_alt_rounded,
                      label: 'Reset this device',
                      danger: true,
                      onTap: () => _reset(context),
                    ),
                    _Row(
                      icon: Icons.logout_rounded,
                      label: 'Log out',
                      danger: true,
                      onTap: () => _logout(context),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const InfoBanner(
                  icon: Icons.shield_outlined,
                  message:
                      'Community posts and chat use Supabase and update live. Chaloo does not process payments or verify government IDs, and push notifications are not connected yet.',
                ),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    '${AppConstants.appName} by ${AppConstants.company}',
                    style: AppTextStyles.caption.copyWith(fontSize: 10),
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

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> rows;

  const _Section({required this.title, required this.rows});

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
              for (var i = 0; i < rows.length; i++) ...[
                rows[i],
                if (i != rows.length - 1)
                  const Divider(height: 1, indent: 52),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool danger;

  const _Row({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = danger ? AppColors.error : AppColors.textSecondary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyStrong.copyWith(
                    fontSize: 13.5,
                    color: danger ? AppColors.error : AppColors.white,
                  ),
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
              if (onTap != null) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 10, 11),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.textSecondary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
