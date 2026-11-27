import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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
import '../../data/models/location_models.dart';
import '../../state/app_controller.dart';

class AirpoolCreateScreen extends StatefulWidget {
  const AirpoolCreateScreen({super.key});

  @override
  State<AirpoolCreateScreen> createState() => _AirpoolCreateScreenState();
}

class _AirpoolCreateScreenState extends State<AirpoolCreateScreen> {
  final TextEditingController _flight = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _area = TextEditingController();
  final TextEditingController _budget = TextEditingController(text: '400');
  final TextEditingController _intro = TextEditingController();

  PlaceSuggestion _airport = MockPlaces.airport;
  PlaceSuggestion _destination = MockPlaces.chandigarhUniversity;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _arrival = '6:30 PM';
  String _preferred = 'Within 1 hour';
  String _luggage = '1 cabin bag';
  int _passengers = 1;
  bool _attempted = false;
  bool _saving = false;

  @override
  void dispose() {
    _flight.dispose();
    _city.dispose();
    _area.dispose();
    _budget.dispose();
    _intro.dispose();
    super.dispose();
  }

  String? get _flightError =>
      _attempted && _flight.text.trim().isEmpty ? 'Enter your flight number' : null;
  String? get _cityError =>
      _attempted && _city.text.trim().isEmpty ? 'Where are you flying from?' : null;
  String? get _areaError =>
      _attempted && _area.text.trim().isEmpty ? 'Add a nearby area' : null;
  String? get _budgetError => _attempted &&
          (_budget.text.trim().isEmpty ||
              (double.tryParse(_budget.text.trim()) ?? 0) <= 0)
      ? 'Enter a valid budget'
      : null;

  bool get _valid =>
      _flightError == null &&
      _cityError == null &&
      _areaError == null &&
      _budgetError == null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year, now.month, now.day)
          .add(const Duration(days: 120)),
      helpText: 'Arrival date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickDestination() async {
    final place = await showAppSheet<PlaceSuggestion>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SheetHeader(
            title: 'Where are you headed?',
            subtitle: 'Pick a drop-off area near the airport.',
          ),
          Flexible(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              children: [
                for (final suggestion in MockPlaces.all)
                  ListTile(
                    onTap: () => Navigator.of(context).pop(suggestion),
                    leading: const Icon(
                      Icons.place_outlined,
                      color: AppColors.orange,
                      size: 20,
                    ),
                    title: Text(
                      suggestion.name,
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                    ),
                    subtitle: Text(
                      suggestion.address,
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (place != null) setState(() => _destination = place);
  }

  Future<void> _submit(AppController app) async {
    setState(() => _attempted = true);
    if (!_valid || _saving) {
      if (!_valid) {
        showAppSnack(context, 'Please check the highlighted fields.', error: true);
      }
      return;
    }
    setState(() => _saving = true);
    final outcome = await app.createAirpoolRequest(
      airport: _airport.name,
      flightNumber: _flight.text.trim(),
      travelDate: _date,
      arrivalTime: _arrival,
      departureCity: _city.text.trim(),
      finalDestination: _destination.name,
      nearbyArea: _area.text.trim(),
      passengers: _passengers,
      luggage: _luggage,
      preferredTime: _preferred,
      budget: double.parse(_budget.text.trim()),
      intro: _intro.text.trim(),
      airportPoint: _airport.point,
      destinationPoint: _destination.point,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!outcome.ok || outcome.value == null) {
      showAppSnack(context, outcome.message, error: true);
      return;
    }
    showAppSnack(context, outcome.message);
    context.pushReplacement(AppRoutes.airpoolDetails(outcome.value!.id));
  }

  String _airportLabel(PlaceSuggestion airport) {
    if (airport == MockPlaces.airport) return 'Chandigarh';
    if (airport == MockPlaces.delhiAirport) return 'Delhi';
    if (airport == MockPlaces.amritsarAirport) return 'Amritsar';
    return airport.name;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final matching = app.airpoolRequests
        .where((request) => !request.isMine(app.meId))
        .where((request) => request.airport == _airport.name)
        .length;

    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: _saving ? 'Creating…' : 'Create request',
          icon: Icons.check_rounded,
          loading: _saving,
          onPressed: () => _submit(app),
        ),
        note: 'Flight details are entered by you; Chaloo does not fetch or verify them.',
      ),
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Create Airpool request',
            subtitle: 'Share your arrival details',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '$matching traveller${matching == 1 ? '' : 's'} already looking at ${_airportLabel(_airport)} Airport.',
                          style: AppTextStyles.captionStrong.copyWith(
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const FieldLabel('Airport'),
                ChoicePills<PlaceSuggestion>(
                  options: MockPlaces.airports,
                  selected: _airport,
                  labelFor: _airportLabel,
                  onSelected: (value) => setState(() => _airport = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Flight number', trailing: 'Required'),
                ChalooTextField(
                  controller: _flight,
                  hint: 'e.g. AI 864',
                  prefixIcon: Icons.flight_rounded,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [UpperCaseTextFormatter()],
                  errorText: _flightError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FieldLabel('Arrival date'),
                          PickerField(
                            value: Formatters.dayMonthYear(_date),
                            hint: 'Pick a date',
                            icon: Icons.calendar_month_rounded,
                            onTap: _pickDate,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FieldLabel('Passengers'),
                          CounterStepper(
                            value: _passengers,
                            min: 1,
                            max: 4,
                            label: 'traveller',
                            onChanged: (value) =>
                                setState(() => _passengers = value),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const FieldLabel('Landing time'),
                ChoicePills<String>(
                  options: const [
                    '6:30 AM',
                    '9:15 AM',
                    '12:40 PM',
                    '3:20 PM',
                    '6:30 PM',
                    '9:45 PM',
                  ],
                  selected: _arrival,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _arrival = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Flying from', trailing: 'Required'),
                ChalooTextField(
                  controller: _city,
                  hint: 'e.g. Mumbai',
                  prefixIcon: Icons.public_rounded,
                  textCapitalization: TextCapitalization.words,
                  errorText: _cityError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Final destination'),
                PickerField(
                  value: _destination.name,
                  hint: 'Choose a drop-off',
                  icon: Icons.place_outlined,
                  onTap: _pickDestination,
                ),
                const SizedBox(height: 18),
                const FieldLabel('Nearby area', trailing: 'Required'),
                ChalooTextField(
                  controller: _area,
                  hint: 'e.g. Phase 7, Mohali',
                  prefixIcon: Icons.my_location_rounded,
                  textCapitalization: TextCapitalization.words,
                  errorText: _areaError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Luggage'),
                ChoicePills<String>(
                  options: const [
                    '1 cabin bag',
                    '1 check-in bag',
                    '2 check-in bags',
                    '3+ bags',
                  ],
                  selected: _luggage,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _luggage = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Preferred pick-up'),
                ChoicePills<String>(
                  options: const [
                    'Within 30 min',
                    'Within 1 hour',
                    'Within 2 hours',
                    'Flexible',
                  ],
                  selected: _preferred,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _preferred = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Budget per person'),
                ChalooTextField(
                  controller: _budget,
                  hint: '400',
                  prefixIcon: Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  errorText: _budgetError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Intro', trailing: 'Optional'),
                ChalooTextField(
                  controller: _intro,
                  hint: 'Anything co-travellers should know?',
                  maxLines: 3,
                  maxLength: 240,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 14),
                const InfoBanner(
                  icon: Icons.visibility_off_outlined,
                  message:
                      'Your phone number is not shown. Co-travellers only see this request, your first name and your Chaloo avatar.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
