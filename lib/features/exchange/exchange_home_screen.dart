import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../data/models/exchange.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';
import 'exchange_widgets.dart';

class ExchangeHomeScreen extends StatefulWidget {
  const ExchangeHomeScreen({super.key});

  @override
  State<ExchangeHomeScreen> createState() => _ExchangeHomeScreenState();
}

class _ExchangeHomeScreenState extends State<ExchangeHomeScreen> {
  String _direction = 'All';

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final nearby = app.nearbyExchangeRequests.where((request) {
          if (request.isMine(app.meId)) return false;
          if (_direction == 'All') return true;
          return request.direction.shortLabel == _direction;
        }).toList();
        final mine = app.myExchangeRequests;

        return ChalooPage(
          bottomBar: BottomCta(
            child: PrimaryButton(
              label: 'Create exchange request',
              icon: Icons.add_rounded,
              onPressed: () => context.push(AppRoutes.exchangeCreate),
            ),
            note:
                'Requests are limited to ${Formatters.rupees(AppConstants.minExchangeAmount)}–${Formatters.rupees(AppConstants.maxExchangeAmount)}. Chaloo never handles your money.',
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Cash Exchange',
                subtitle: 'Cash ↔ online, with people nearby',
                actions: [
                  CircleIconButton(
                    icon: Icons.add_rounded,
                    filled: true,
                    tooltip: 'New request',
                    onPressed: () => context.push(AppRoutes.exchangeCreate),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.orange.withValues(alpha: 0.2),
                            AppColors.card,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.orange.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: AppColors.orange,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.currency_exchange_rounded,
                                  size: 21,
                                  color: AppColors.black,
                                ),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Text(
                                  'Exchange in person, in public',
                                  style: AppTextStyles.h3.copyWith(
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Count the cash together, confirm the transfer in front of each other, and never share your UPI PIN or OTP.',
                            style: AppTextStyles.caption.copyWith(height: 1.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const SectionTitle(
                      title: 'Nearby requests',
                      subtitle: 'Agree on a safe public meeting point',
                    ),
                    const SizedBox(height: 10),
                    ChoicePills<String>(
                      options: const ['All', 'Cash → Online', 'Online → Cash'],
                      selected: _direction,
                      labelFor: (value) => value,
                      onSelected: (value) =>
                          setState(() => _direction = value),
                    ),
                    const SizedBox(height: 14),
                    if (nearby.isEmpty)
                      EmptyState(
                        icon: Icons.payments_outlined,
                        title: 'No open requests',
                        message:
                            'Create your own request and nearby travellers can respond.',
                        actionLabel: 'Create request',
                        onAction: () => context.push(AppRoutes.exchangeCreate),
                        compact: true,
                      )
                    else
                      for (final request in nearby) ...[
                        ExchangeCard(
                          request: request,
                          mine: false,
                          onTap: () => context.push(
                            AppRoutes.exchangeDetails(request.id),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    if (mine.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const SectionTitle(
                        title: 'Your requests',
                        subtitle: 'Only you can mark them complete',
                      ),
                      const SizedBox(height: 10),
                      for (final request in mine) ...[
                        ExchangeCard(
                          request: request,
                          mine: true,
                          onTap: () => context.push(
                            AppRoutes.exchangeDetails(request.id),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                    const SizedBox(height: 8),
                    InfoBanner(
                      icon: Icons.gpp_maybe_outlined,
                      message:
                          'Limits are ${Formatters.rupees(AppConstants.minExchangeAmount)}–${Formatters.rupees(AppConstants.maxExchangeAmount)} per request. Chaloo does not process money, hold funds or verify notes. Reports go to the moderation queue.',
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
