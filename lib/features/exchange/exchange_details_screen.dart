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
import '../../data/models/exchange.dart';
import '../../state/app_controller.dart';
import 'exchange_widgets.dart';

class ExchangeDetailsScreen extends StatelessWidget {
  final String requestId;

  const ExchangeDetailsScreen({super.key, required this.requestId});

  Future<void> _cancel(
    BuildContext context,
    AppController app,
    ExchangeRequest request,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cancel this request?',
      message:
          'The request will stop appearing in nearby listings. You can create a new one any time.',
      confirmLabel: 'Cancel request',
      cancelLabel: 'Keep it',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    final result = await app.cancelExchange(request);
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  Future<void> _complete(
    BuildContext context,
    AppController app,
    ExchangeRequest request,
  ) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Mark as completed?',
      message:
          'Only confirm after you have counted the cash and checked the transfer in person. Chaloo does not process or verify the money.',
      confirmLabel: 'Mark complete',
    );
    if (!confirmed || !context.mounted) return;
    final result = await app.completeExchange(request);
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
  }

  Future<void> _sendRequest(
    BuildContext context,
    AppController app,
    ExchangeRequest request,
  ) async {
    final result = await app.sendExchangeRequest(request);
    if (!context.mounted) return;
    showAppSnack(context, result.message, error: !result.ok);
    final conversationId = result.value;
    if (result.ok && conversationId != null) {
      context.push(AppRoutes.conversation(conversationId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final request = app.exchangeById(requestId);
        if (request == null) {
          return ChalooPage(
            child: Column(
              children: [
                const ChalooAppBar(title: 'Cash exchange'),
                Expanded(
                  child: EmptyState(
                    icon: Icons.payments_outlined,
                    title: 'Request not found',
                    message: 'This exchange request is no longer available.',
                    actionLabel: 'Back to Cash Exchange',
                    onAction: () => context.go(AppRoutes.exchange),
                  ),
                ),
              ],
            ),
          );
        }

        final isMine = request.isMine(app.meId);
        final conversationId = request.conversationId;
        final canChat = conversationId != null;

        return ChalooPage(
          bottomBar: _buildBottomBar(
            context,
            app,
            request,
            isMine: isMine,
            canChat: canChat,
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Cash exchange',
                subtitle: request.id,
                actions: [
                  StatusBadge(
                    label: request.status.label,
                    color: exchangeStatusColor(request.status),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                  children: [
                    _AmountCard(request: request),
                    const SizedBox(height: 14),
                    ChalooCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          ProfileAvatar(
                            name: isMine ? app.meName : request.userName,
                            seed: isMine ? app.meSeed : request.avatarSeed,
                            size: 44,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isMine ? 'Your request' : request.userName,
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Posted ${Formatters.relative(request.createdAt)} • Phone hidden',
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    ChalooCard(
                      child: Column(
                        children: [
                          LabelValueRow(
                            label: 'Direction',
                            value: request.direction.shortLabel,
                          ),
                          LabelValueRow(
                            label: 'Amount',
                            value: Formatters.rupees(request.amount),
                          ),
                          LabelValueRow(
                            label: 'Meeting area',
                            value: request.location,
                          ),
                          LabelValueRow(
                            label: 'Distance',
                            value: Formatters.distance(request.distanceKm),
                          ),
                          LabelValueRow(
                            label: 'Online method',
                            value: request.method,
                          ),
                          LabelValueRow(
                            label: 'Availability',
                            value: request.availability,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    MapPreview(
                      from: request.point,
                      to: request.point,
                      height: 160,
                      fromLabel: 'Suggested meeting area',
                      toLabel: request.location,
                    ),
                    if (request.description.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      ChalooCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Note',
                              style: AppTextStyles.h3.copyWith(fontSize: 15),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              request.description,
                              style: AppTextStyles.body.copyWith(height: 1.55),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const InfoBanner(
                      icon: Icons.gpp_maybe_outlined,
                      message:
                          'Meet in a busy public place. Count the cash together and confirm the transfer before parting. Never share UPI PINs, OTPs, card numbers or banking passwords — Chaloo will never ask for them.',
                      color: AppColors.warning,
                    ),
                    const SizedBox(height: 10),
                    const InfoBanner(
                      icon: Icons.info_outline_rounded,
                      message:
                          'This is a community listing, not a payment service. Chaloo cannot reverse an exchange or guarantee the other person.',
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

  Widget? _buildBottomBar(
    BuildContext context,
    AppController app,
    ExchangeRequest request, {
    required bool isMine,
    required bool canChat,
  }) {
    void openChat() {
      if (request.conversationId == null) return;
      context.push(AppRoutes.conversation(request.conversationId!));
    }

    if (!isMine) {
      if (request.status == ExchangeStatus.open) {
        return BottomCta(
          child: PrimaryButton(
            label: "I'm interested",
            icon: Icons.handshake_outlined,
            onPressed: () => _sendRequest(context, app, request),
          ),
          note:
              'Chat opens so you can agree on a public meeting point. Do not share PINs or OTPs.',
        );
      }
      if (request.status == ExchangeStatus.matched && canChat) {
        return BottomCta(
          child: PrimaryButton(
            label: 'Open chat with ${request.userName.split(' ').first}',
            icon: Icons.chat_bubble_outline_rounded,
            onPressed: openChat,
          ),
        );
      }
      return null;
    }

    switch (request.status) {
      case ExchangeStatus.open:
        return BottomCta(
          child: SecondaryButton(
            label: 'Cancel request',
            icon: Icons.close_rounded,
            onPressed: () => _cancel(context, app, request),
          ),
        );
      case ExchangeStatus.matched:
        return BottomCta(
          child: Column(
            children: [
              PrimaryButton(
                label: 'Mark exchange complete',
                icon: Icons.check_rounded,
                onPressed: () => _complete(context, app, request),
              ),
              if (canChat) ...[
                const SizedBox(height: 8),
                SecondaryButton(
                  label: 'Open chat',
                  icon: Icons.chat_bubble_outline_rounded,
                  height: 46,
                  onPressed: openChat,
                ),
              ],
            ],
          ),
        );
      case ExchangeStatus.completed:
      case ExchangeStatus.cancelled:
        return null;
    }
  }
}

class _AmountCard extends StatelessWidget {
  final ExchangeRequest request;

  const _AmountCard({required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.orangeGradient,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                request.direction == ExchangeDirection.cashToOnline
                    ? Icons.smartphone_rounded
                    : Icons.payments_outlined,
                color: AppColors.black,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  request.direction.label,
                  style: AppTextStyles.captionStrong.copyWith(
                    color: AppColors.black.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            Formatters.rupees(request.amount),
            style: AppTextStyles.display.copyWith(
              color: AppColors.black,
              fontSize: 38,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${request.method} • ${request.location}',
            style: AppTextStyles.captionStrong.copyWith(
              color: AppColors.black.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}
