import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _InfoPage(
      eyebrow: 'Legal',
      title: 'Terms of use',
      subtitle: 'Last updated November 2026',
      sections: [
        (
          'What Chaloo provides',
          'Chaloo is a community app for Airpool, Travel Buddies, Train Friends and Cash Exchange. It helps travellers find each other and chat. It does not operate cabs or trains, process payments, or act as a bank or exchange service. No real money moves through the app.',
        ),
        (
          'No verification claims',
          'Identity documents, selfies, tickets and co-passengers are not verified. The app must never describe a person as verified until a real verification service confirms it. Profile uploads are not proof of identity.',
        ),
        (
          'Community conduct',
          'Only connect with people you are comfortable travelling or exchanging with. Match scores are estimates calculated on the device, not safety checks. Meet in public places and confirm details in person.',
        ),
        (
          'Cash exchange',
          'Cash Exchange is a community listing feature, not a banking or payment service. Chaloo does not hold funds, guarantee notes or reverse exchanges. Meet in busy public places and confirm transfers in person.',
        ),
        (
          'Never share credentials',
          'Chaloo will never ask for your UPI PIN, OTP, card number, CVV or banking password inside chat. Treat any such request as fraud and report it.',
        ),
        (
          'Community safety',
          'Harassment, fraud, impersonation and sharing another person’s private information are not allowed. Profiles and conversations can be blocked or reported. Reports are written to the moderation queue for review.',
        ),
        (
          'Data',
          'Profile information and preferences are stored on your device and synced to the Chaloo cloud profile table. Community posts and messages are stored in Supabase. Phone numbers are not written to community tables.',
        ),
        (
          'Production use',
          'A production launch requires a payment gateway (if payments are added), a moderation team, identity verification (if claimed), legal review and platform policy compliance.',
        ),
      ],
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _InfoPage(
      eyebrow: 'Legal',
      title: 'Privacy policy',
      subtitle: 'Privacy-first defaults',
      sections: [
        (
          'Profile data',
          'Your name, username, gender, date of birth, ID type, bio, emergency contact, saved places and preferences are stored on this device and synced to the Chaloo cloud profile table. They are never written into community posts or chats.',
        ),
        (
          'Identity documents and selfies',
          'Document images and selfie images are kept only in memory for preview during the profile flow. They are not persisted, logged or uploaded. ID numbers are not collected. A document upload is not verification.',
        ),
        (
          'Phone numbers',
          'Phone numbers are hidden by default. Co-passengers, buddies and train friends contact you through in-app chat. Community tables store only a one-way hash derived from your phone digits, never the number itself.',
        ),
        (
          'Location',
          'Community posts contain the place names and coordinates you choose for your route. Your live location is not broadcast.',
        ),
        (
          'Chats and reports',
          'Conversations and messages are stored in Supabase so both sides can see them. Blocking is enforced on the server. Reports are written to the moderation queue for review.',
        ),
        (
          'Payments',
          'No payment instrument details are collected. Cash Exchange is a listing only — Chaloo does not hold funds or verify notes. Payment method choices are preference labels.',
        ),
        (
          'Your controls',
          'You can edit your profile, remove saved places, change payment preferences and reset this device from Settings or your Profile. Reset removes local profile and preference data from this device; community posts already published stay in the cloud.',
        ),
        (
          'Production requirements',
          'A real deployment needs a lawful data-retention policy, consent management, encryption in transit and at rest, access controls, deletion workflows, breach response, and compliance with applicable Indian data protection law.',
        ),
      ],
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChalooPage(
      child: Column(
        children: [
          const ChalooAppBar(title: 'About Chaloo'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
              children: [
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: AppColors.orangeGradient,
                          borderRadius: BorderRadius.circular(26),
                        ),
                        child: const Icon(
                          Icons.local_taxi_rounded,
                          size: 38,
                          color: AppColors.black,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppConstants.appName,
                        style: AppTextStyles.h1.copyWith(fontSize: 28),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'by ${AppConstants.company}',
                        style: AppTextStyles.captionStrong.copyWith(
                          color: AppColors.orange,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppConstants.tagline,
                        style: AppTextStyles.body.copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Version 1.0.0',
                        style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const ChalooCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AboutPill(
                        icon: Icons.flight_takeoff_rounded,
                        title: 'Airpool',
                        body:
                            'Share airport cabs with travellers landing at the same time.',
                      ),
                      SizedBox(height: 14),
                      _AboutPill(
                        icon: Icons.people_alt_rounded,
                        title: 'Travel buddies',
                        body:
                            'Post your route, find compatible travellers and plan in chat.',
                      ),
                      SizedBox(height: 14),
                      _AboutPill(
                        icon: Icons.train_rounded,
                        title: 'Train friends',
                        body:
                            'Find co-passengers on your train without exposing seats or phone numbers.',
                      ),
                      SizedBox(height: 14),
                      _AboutPill(
                        icon: Icons.currency_exchange_rounded,
                        title: 'Cash exchange',
                        body:
                            'Coordinate cash ↔ online exchanges with nearby travellers, in public places.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const InfoBanner(
                  icon: Icons.cloud_done_outlined,
                  message:
                      'Community posts and chat are live through Supabase. Real payments, identity verification and push notifications are not connected.',
                ),
                const SizedBox(height: 14),
                const InfoBanner(
                  icon: Icons.mail_outline_rounded,
                  message:
                      'Support: ${AppConstants.supportEmail} • © 2026 ${AppConstants.company}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AboutPill extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;

  const _AboutPill({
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
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.09),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: AppColors.orange),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.bodyStrong.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 10.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoPage extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final List<(String, String)> sections;

  const _InfoPage({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooPage(
      child: Column(
        children: [
          ChalooAppBar(title: title),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              children: [
                Text(
                  eyebrow.toUpperCase(),
                  style: AppTextStyles.label.copyWith(color: AppColors.orange),
                ),
                const SizedBox(height: 6),
                Text(title, style: AppTextStyles.h1.copyWith(fontSize: 27)),
                const SizedBox(height: 6),
                Text(subtitle, style: AppTextStyles.caption),
                const SizedBox(height: 20),
                for (var i = 0; i < sections.length; i++) ...[
                  ChalooCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sections[i].$1,
                          style: AppTextStyles.bodyStrong.copyWith(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          sections[i].$2,
                          style: AppTextStyles.body.copyWith(
                            fontSize: 12.5,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    '${AppConstants.appName} • ${AppConstants.company} • 2026',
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
