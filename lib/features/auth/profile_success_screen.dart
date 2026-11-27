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
import '../../data/models/user_profile.dart';
import '../../state/session_controller.dart';

class ProfileSuccessScreen extends StatefulWidget {
  const ProfileSuccessScreen({super.key});

  @override
  State<ProfileSuccessScreen> createState() => _ProfileSuccessScreenState();
}

class _ProfileSuccessScreenState extends State<ProfileSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();
    _scale = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final profile = session.profile;
    final cloudSynced = session.cloudSynced;
    if (profile == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go(AppRoutes.profileSetup);
      });
      return const ChalooPage(child: SizedBox.shrink());
    }

    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: 'Explore Chaloo',
          icon: Icons.explore_outlined,
          onPressed: () => context.go(AppRoutes.home),
        ),
        note:
            'Your profile is stored in Chaloo cloud. Identity verification is still pending review.',
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
        children: [
          Center(
            child: ScaleTransition(
              scale: _scale,
              child: Container(
                width: 98,
                height: 98,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.orangeGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.orange.withValues(alpha: 0.3),
                      blurRadius: 38,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 50,
                  color: AppColors.black,
                ),
              ),
            ),
          ),
          const SizedBox(height: 30),
          Text(
            "You're in.",
            textAlign: TextAlign.center,
            style: AppTextStyles.h1.copyWith(fontSize: 34),
          ),
          const SizedBox(height: 8),
          Text(
            'Welcome to Chaloo, ${profile.firstName}. Your travel circle starts here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(fontSize: 14.5),
          ),
          const SizedBox(height: 30),
          ChalooCard(
            child: Column(
              children: [
                Row(
                  children: [
                    ProfileAvatar(
                      name: profile.fullName,
                      seed: profile.avatarSeed,
                      size: 60,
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
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.orange,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            Formatters.maskPhone(profile.phone),
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                    const StatusBadge(
                      label: 'New',
                      color: AppColors.success,
                      icon: Icons.auto_awesome_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const DashedDivider(),
                const SizedBox(height: 12),
                LabelValueRow(
                  label: 'ID type',
                  value: profile.idType.label,
                  trailing: const StatusBadge(
                    label: 'Not verified',
                    color: AppColors.warning,
                    icon: Icons.shield_outlined,
                  ),
                ),
                LabelValueRow(
                  label: 'ID image',
                  value: profile.idSubmitted ? 'Preview added' : 'Not added',
                ),
                LabelValueRow(
                  label: 'Selfie',
                  value: profile.selfieSubmitted ? 'Captured' : 'Not added',
                ),
                LabelValueRow(
                  label: 'Profile',
                  value: '${profile.completionPercent}% complete',
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text('YOUR PRIVACY', style: AppTextStyles.label),
          const SizedBox(height: 10),
          const _PrivacyRow(
            icon: Icons.visibility_off_outlined,
            title: 'Phone numbers stay private',
            body: 'Other travellers cannot see your number by default.',
          ),
          const SizedBox(height: 10),
          const _PrivacyRow(
            icon: Icons.lock_outline_rounded,
            title: 'Documents stay private',
            body: 'Your ID image and selfie are stored in a private Supabase bucket and are never shown to other travellers.',
          ),
          const SizedBox(height: 10),
          const _PrivacyRow(
            icon: Icons.pin_outlined,
            title: 'No ID numbers collected',
            body: 'Chaloo never asks for Aadhaar, passport or licence numbers.',
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.shield_outlined,
                  size: 18,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Uploading a document does not make you a verified traveller. A manual review is required before any verification badge is shown. '
                    'Chaloo never claims an ID is verified automatically.',
                    style: AppTextStyles.caption.copyWith(height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            profile.phone.isEmpty
                ? 'Profile saved'
                : (cloudSynced
                    ? 'Profile synced to Supabase'
                    : 'Saved on this device — cloud sync pending'),
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(fontSize: 10.5),
          ),
          const SizedBox(height: 8),
          GhostButton(
            label: 'Read the privacy summary',
            icon: Icons.privacy_tip_outlined,
            onPressed: () => _showPrivacy(context),
          ),
        ],
      ),
    );
  }

  void _showPrivacy(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text('Privacy in this build', style: AppTextStyles.h3),
        content: Text(
          '• Mobile OTP verification is handled by phone.email over SMS.\n'
          '• ID and selfie images are stored in a private Supabase bucket.\n'
          '• No ID numbers, bank credentials or UPI PINs are collected.\n'
          '• Payments are never processed by Chaloo.\n'
          '• Phone numbers are hidden from community posts.\n'
          '• A separate manual review is required before verification.\n\n'
          'Profile data, community posts and chat are stored in Supabase.',
          style: AppTextStyles.body.copyWith(height: 1.6),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Close',
              style: AppTextStyles.bodyStrong.copyWith(color: AppColors.orange),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacyRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _PrivacyRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.orange.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, size: 17, color: AppColors.orange),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: AppTextStyles.caption.copyWith(height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
