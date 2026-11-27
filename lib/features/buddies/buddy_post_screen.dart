import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../data/mock_data/mock_data.dart';
import '../../data/models/location_models.dart';
import '../../state/app_controller.dart';
import '../../state/session_controller.dart';

class BuddyPostScreen extends StatefulWidget {
  const BuddyPostScreen({super.key});

  @override
  State<BuddyPostScreen> createState() => _BuddyPostScreenState();
}

class _BuddyPostScreenState extends State<BuddyPostScreen> {
  final TextEditingController _age = TextEditingController();
  final TextEditingController _budget = TextEditingController(text: '250');
  final TextEditingController _intro = TextEditingController();

  PlaceSuggestion _from = MockPlaces.chandigarhUniversity;
  PlaceSuggestion _to = MockPlaces.mohali;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _time = '9:00 AM';
  int _passengers = 1;
  final Set<String> _interests = {'Travel'};
  bool _saving = false;
  bool _attempted = false;

  @override
  void initState() {
    super.initState();
    final dob = context.read<SessionController>().profile?.dateOfBirth;
    if (dob != null) {
      _age.text = _ageFrom(dob).toString();
    }
  }

  int _ageFrom(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age.clamp(16, 99);
  }

  @override
  void dispose() {
    _age.dispose();
    _budget.dispose();
    _intro.dispose();
    super.dispose();
  }

  String? get _ageError {
    final value = int.tryParse(_age.text.trim());
    if (!_attempted) return null;
    if (value == null || value < 16 || value > 99) {
      return 'Enter an age between 16 and 99';
    }
    return null;
  }

  String? get _budgetError {
    if (!_attempted) return null;
    final value = double.tryParse(_budget.text.trim());
    if (value == null || value <= 0) return 'Enter a valid budget';
    return null;
  }

  bool get _valid => _ageError == null && _budgetError == null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate:
          DateTime(now.year, now.month, now.day).add(const Duration(days: 120)),
      helpText: 'Travel date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickPlace({required bool from}) async {
    final place = await showAppSheet<PlaceSuggestion>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            title: from ? 'Leaving from' : 'Going to',
            subtitle: 'Pick the route you want to share.',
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
    if (place == null) return;
    setState(() {
      if (from) {
        _from = place;
      } else {
        _to = place;
      }
    });
  }

  Future<void> _submit(AppController app) async {
    setState(() => _attempted = true);
    if (!_valid || _saving) {
      if (!_valid) {
        showAppSnack(
          context,
          'Please check the highlighted fields.',
          error: true,
        );
      }
      return;
    }
    if (_from.name == _to.name) {
      showAppSnack(
        context,
        'Pick two different places for your route.',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    final outcome = await app.createBuddyPost(
      age: int.parse(_age.text.trim()),
      from: _from,
      to: _to,
      travelDate: _date,
      time: _time,
      budget: double.parse(_budget.text.trim()),
      passengers: _passengers,
      interests: _interests.toList(),
      intro: _intro.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    showAppSnack(context, outcome.message, error: !outcome.ok);
    if (outcome.ok) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: _saving ? 'Publishing…' : 'Publish trip',
          icon: Icons.check_rounded,
          loading: _saving,
          onPressed: () => _submit(app),
        ),
        note:
            'Your post is stored in the Chaloo cloud. Phone numbers and exact addresses are never shown.',
      ),
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Post your trip',
            subtitle: 'Let travel buddies find you',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              children: [
                const FieldLabel('Age', trailing: 'Shown on your post'),
                ChalooTextField(
                  controller: _age,
                  hint: '22',
                  prefixIcon: Icons.cake_outlined,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  errorText: _ageError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Leaving from'),
                PickerField(
                  value: _from.name,
                  hint: 'Choose pickup',
                  icon: Icons.trip_origin_rounded,
                  onTap: () => _pickPlace(from: true),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Going to'),
                PickerField(
                  value: _to.name,
                  hint: 'Choose destination',
                  icon: Icons.place_outlined,
                  onTap: () => _pickPlace(from: false),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FieldLabel('Date'),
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
                          const FieldLabel('Travellers'),
                          CounterStepper(
                            value: _passengers,
                            min: 1,
                            max: 6,
                            label: 'person',
                            onChanged: (value) =>
                                setState(() => _passengers = value),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const FieldLabel('Preferred time'),
                ChoicePills<String>(
                  options: const [
                    '6:00 AM',
                    '8:15 AM',
                    '9:00 AM',
                    '12:30 PM',
                    '5:30 PM',
                    '8:00 PM',
                  ],
                  selected: _time,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _time = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Budget per person'),
                ChalooTextField(
                  controller: _budget,
                  hint: '250',
                  prefixIcon: Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  errorText: _budgetError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Interests', trailing: 'Pick a few'),
                MultiChoicePills<String>(
                  options: AppConstants.interests,
                  selected: _interests,
                  labelFor: (value) => value,
                  onToggle: (value, selected) => setState(() {
                    if (selected) {
                      _interests.add(value);
                    } else {
                      _interests.remove(value);
                    }
                  }),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Intro', trailing: 'Optional'),
                ChalooTextField(
                  controller: _intro,
                  hint: 'Anything a co-traveller should know?',
                  maxLines: 3,
                  maxLength: 240,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 14),
                const InfoBanner(
                  icon: Icons.visibility_off_outlined,
                  message:
                      'Your phone number is never shown. Other travellers see your first name, age, route and interests only.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
