import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/payment.dart';
import '../../state/session_controller.dart';

class PaymentMethodsScreen extends StatelessWidget {
  const PaymentMethodsScreen({super.key});

  IconData _iconFor(PaymentMethod method) => switch (method) {
        PaymentMethod.upi => Icons.qr_code_scanner_rounded,
        PaymentMethod.card => Icons.credit_card_rounded,
        PaymentMethod.netbanking => Icons.account_balance_rounded,
        PaymentMethod.cash => Icons.payments_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final selected = PaymentMethodX.fromName(session.preferredPaymentMethod);

    return ChalooPage(
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Payment preferences',
            subtitle: 'Choose a default for simulated payments',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
              children: [
                const InfoBanner(
                  icon: Icons.science_outlined,
                  message:
                      'Every payment in this build is simulated. No card number, UPI PIN, bank password or OTP is collected or stored. A real payment gateway and server are required before release.',
                  color: AppColors.warning,
                ),
                const SizedBox(height: 20),
                for (final method in PaymentMethod.values) ...[
                  _MethodTile(
                    method: method,
                    icon: _iconFor(method),
                    selected: selected == method,
                    onTap: () async {
                      await context
                          .read<SessionController>()
                          .setPreferredPaymentMethod(method.name);
                      if (context.mounted) {
                        ScaffoldMessenger.maybeOf(context)
                          ?..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(
                              content: Text(
                                '${method.label} set as default (simulated).',
                              ),
                            ),
                          );
                      }
                    },
                  ),
                  const SizedBox(height: 9),
                ],
                const SizedBox(height: 12),
                const InfoBanner(
                  icon: Icons.lock_outline_rounded,
                  message:
                      'Chaloo will never ask you to enter your UPI PIN, card CVV, banking password or OTP inside chat. Treat any such request as fraud.',
                ),
                const SizedBox(height: 18),
                ChalooCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How this works',
                        style: AppTextStyles.h3.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your choice is saved on this phone as a preference. Chaloo does not contact a bank, wallet or payment provider, and no money moves through the app.',
                        style: AppTextStyles.body.copyWith(
                          fontSize: 12.5,
                          height: 1.55,
                        ),
                      ),
                    ],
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

class _MethodTile extends StatelessWidget {
  final PaymentMethod method;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MethodTile({
    required this.method,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChalooCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      color: selected
          ? AppColors.orange.withValues(alpha: 0.08)
          : AppColors.card,
      borderColor: selected
          ? AppColors.orange.withValues(alpha: 0.35)
          : AppColors.border,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.orange.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: AppColors.orange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  method.label,
                  style: AppTextStyles.bodyStrong.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${method.description} • simulated',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            size: 20,
            color: selected ? AppColors.orange : AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
