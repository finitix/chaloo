import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faqs = <(String, String)>[
    (
      'What can I do on Chaloo?',
      'Chaloo has four community features: Airpool (share airport cabs), Travel Buddies (find people on your route), Train Friends (find co-passengers) and Cash Exchange (find someone to exchange cash). Each one includes in-app chat.',
    ),
    (
      'How does matching work?',
      'Each post is stored in the cloud and shown to other travellers. Airpool and Train Friends scores are calculated on your phone from flight, route, date, timing and interests. Scores are estimates, not safety checks.',
    ),
    (
      'Does Chaloo handle payments?',
      'No. Chaloo does not process money, hold funds or ask for a UPI PIN, card number, CVV or OTP. Cash Exchange is a listing so two people can agree in person.',
    ),
    (
      'Is my payment real?',
      'No. There is no payment flow in Chaloo. Payment preferences are labels only and no money moves through the app.',
    ),
    (
      'What is Airpool?',
      'Airpool connects travellers arriving at the same airport around the same time so you can share an airport cab. Create a request with flight and arrival details, then browse compatible travellers.',
    ),
    (
      'Why can I not see phone numbers?',
      'Privacy is on by default. Travellers contact each other through in-app chat. Phone numbers, exact seats and identity documents are never shown publicly.',
    ),
    (
      'How do I report someone?',
      'Open the traveller profile or chat menu and choose Report. Reports are written to the Chaloo moderation queue in Supabase for review.',
    ),
    (
      'Does Chaloo verify identity?',
      'No. ID type and uploads in the profile flow are UI demonstrations. Chaloo does not verify documents, selfies, tickets or co-passengers, and never claims that someone is verified.',
    ),
    (
      'Where is my data stored?',
      'Your profile, saved places and preferences are stored on this device. Community posts and chat messages are stored in Supabase. Your phone number is never written to community tables — only a one-way hash of the digits is used.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return ChalooPage(
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Help centre',
            subtitle: 'Answers about Chaloo',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 26),
              children: [
                ChalooCard(
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.mail_outline_rounded,
                          size: 20,
                          color: AppColors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Still need help?',
                              style: AppTextStyles.bodyStrong.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppConstants.supportEmail,
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy email',
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: AppColors.orange,
                        ),
                        onPressed: () => copyText(
                          context,
                          AppConstants.supportEmail,
                          label: 'Support email copied',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'COMMON QUESTIONS',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                Theme(
                  data: Theme.of(context).copyWith(
                    dividerColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                  ),
                  child: ChalooCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (var i = 0; i < _faqs.length; i++) ...[
                          ExpansionTile(
                            tilePadding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            childrenPadding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 14),
                            iconColor: AppColors.orange,
                            collapsedIconColor: AppColors.textMuted,
                            title: Text(
                              _faqs[i].$1,
                              style: AppTextStyles.bodyStrong.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  _faqs[i].$2,
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 11.5,
                                    height: 1.55,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (i != _faqs.length - 1)
                            const Divider(height: 1, indent: 16, endIndent: 16),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const InfoBanner(
                  icon: Icons.gpp_good_outlined,
                  message:
                      'Safety first: meet in public for cash exchanges, never share OTPs or banking credentials, and use in-app chat until you trust someone.',
                  color: AppColors.success,
                ),
                const SizedBox(height: 14),
                const InfoBanner(
                  icon: Icons.science_outlined,
                  message:
                      'Community posts and chat use Supabase. There is no payment gateway, identity verification, SOS dispatch or live moderation team connected yet.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
