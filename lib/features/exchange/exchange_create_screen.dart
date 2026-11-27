import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../data/mock_data/mock_data.dart';
import '../../data/models/exchange.dart';
import '../../data/models/location_models.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';

class ExchangeCreateScreen extends StatefulWidget {
  const ExchangeCreateScreen({super.key});

  @override
  State<ExchangeCreateScreen> createState() => _ExchangeCreateScreenState();
}

class _ExchangeCreateScreenState extends State<ExchangeCreateScreen> {
  final TextEditingController _amount = TextEditingController(text: '500');
  final TextEditingController _description = TextEditingController();

  ExchangeDirection _direction = ExchangeDirection.cashToOnline;
  PlaceSuggestion _location = MockPlaces.railwayStation;
  String _method = 'UPI';
  String _availability = 'Today, 6:00 PM – 9:00 PM';
  bool _attempted = false;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  String? get _amountError => !_attempted
      ? null
      : Validators.amount(
          _amount.text,
          min: AppConstants.minExchangeAmount,
          max: AppConstants.maxExchangeAmount,
        );

  bool get _valid => _amountError == null;

  Future<void> _pickLocation() async {
    final place = await showPlacePicker(
      context,
      title: 'Meeting area',
    );
    if (place != null) setState(() => _location = place);
  }

  Future<void> _submit(AppController app) async {
    setState(() => _attempted = true);
    if (!_valid || _saving) {
      if (!_valid) {
        showAppSnack(
          context,
          'Enter an amount between ${Formatters.rupees(AppConstants.minExchangeAmount)} and ${Formatters.rupees(AppConstants.maxExchangeAmount)}.',
          error: true,
        );
      }
      return;
    }
    setState(() => _saving = true);
    final outcome = await app.createExchangeRequest(
      direction: _direction,
      amount: double.parse(_amount.text.trim()),
      location: _location,
      method: _method,
      availability: _availability,
      description: _description.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!outcome.ok || outcome.value == null) {
      showAppSnack(context, outcome.message, error: true);
      return;
    }
    showAppSnack(context, outcome.message);
    context.pushReplacement(AppRoutes.exchangeDetails(outcome.value!.id));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: _saving ? 'Creating…' : 'Create request',
          icon: Icons.check_rounded,
          loading: _saving,
          onPressed: () => _submit(app),
        ),
        note:
            'Chaloo does not transfer, hold or verify money. Agree and exchange in person.',
      ),
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Cash exchange request',
            subtitle: 'Tell nearby travellers what you need',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              children: [
                const FieldLabel('What do you need?'),
                ChoicePills<ExchangeDirection>(
                  options: ExchangeDirection.values,
                  selected: _direction,
                  labelFor: (value) => value.label,
                  onSelected: (value) => setState(() => _direction = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Amount', trailing: 'Required'),
                ChalooTextField(
                  controller: _amount,
                  hint: '500',
                  prefixIcon: Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  errorText: _amountError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 6),
                Text(
                  'Allowed range ${Formatters.rupees(AppConstants.minExchangeAmount)}–${Formatters.rupees(AppConstants.maxExchangeAmount)} per request.',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Preferred meeting area'),
                PickerField(
                  value: _location.name,
                  hint: 'Choose a public place',
                  icon: Icons.place_outlined,
                  onTap: _pickLocation,
                ),
                const SizedBox(height: 18),
                const FieldLabel('Online method'),
                ChoicePills<String>(
                  options: const ['UPI', 'Bank transfer'],
                  selected: _method,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _method = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Availability'),
                ChoicePills<String>(
                  options: const [
                    'Today, 4:00 PM onwards',
                    'Today, 6:00 PM – 9:00 PM',
                    'Tomorrow, 9:00 AM – 12:00 PM',
                    'Flexible this week',
                  ],
                  selected: _availability,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _availability = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Note', trailing: 'Optional'),
                ChalooTextField(
                  controller: _description,
                  hint: 'e.g. Need ₹500 online before my bus. Have cash.',
                  maxLines: 3,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 14),
                const InfoBanner(
                  icon: Icons.gpp_good_outlined,
                  message:
                      'Meet in a busy public place and count the cash together. Never share UPI PINs, OTPs, card numbers or banking passwords. Chaloo cannot reverse a bad exchange.',
                  color: AppColors.warning,
                ),
                const SizedBox(height: 10),
                const InfoBanner(
                  icon: Icons.visibility_off_outlined,
                  message:
                      'Your phone number is not shown. Visitors contact you through Chaloo chat only.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
