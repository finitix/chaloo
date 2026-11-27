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
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../data/mock_data/mock_data.dart';
import '../../data/models/location_models.dart';
import '../../data/models/train.dart';
import '../../state/app_controller.dart';
import '../../state/session_controller.dart';

class TrainCreateScreen extends StatefulWidget {
  const TrainCreateScreen({super.key});

  @override
  State<TrainCreateScreen> createState() => _TrainCreateScreenState();
}

class _TrainCreateScreenState extends State<TrainCreateScreen> {
  late final TextEditingController _number;
  late final TextEditingController _name;
  late final TextEditingController _seat;
  late final TextEditingController _intro;

  late DateTime _date;
  late PlaceSuggestion _boarding;
  late PlaceSuggestion _destination;
  late String _coach;
  late String _language;
  final Set<String> _interests = {};

  bool _attempted = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AppController>().trainProfile;
    _number = TextEditingController(text: profile?.trainNumber ?? '');
    _name = TextEditingController(text: profile?.trainName ?? '');
    _seat = TextEditingController(text: profile?.seat ?? '');
    _intro = TextEditingController(text: profile?.intro ?? '');
    _date = profile?.journeyDate ?? DateTime.now().add(const Duration(days: 2));
    _boarding = _stationByName(profile?.boarding) ??
        MockPlaces.railwayStation;
    _destination =
        _stationByName(profile?.destination) ?? MockPlaces.chandigarh;
    _coach = profile?.coachType ?? AppConstants.coachTypes.first;
    _language = profile?.language ?? 'English';
    if (profile != null) _interests.addAll(profile.interests);
  }

  PlaceSuggestion? _stationByName(String? name) {
    if (name == null) return null;
    for (final place in MockPlaces.trainStations) {
      if (place.name == name) return place;
    }
    return null;
  }

  @override
  void dispose() {
    _number.dispose();
    _name.dispose();
    _seat.dispose();
    _intro.dispose();
    super.dispose();
  }

  String? get _numberError => _attempted && _number.text.trim().isEmpty
      ? 'Enter the train number'
      : null;
  String? get _nameError =>
      _attempted && _name.text.trim().isEmpty ? 'Enter the train name' : null;
  String? get _routeError =>
      _attempted && _boarding.name == _destination.name
          ? 'Boarding and destination must be different'
          : null;
  String? get _interestError =>
      _attempted && _interests.isEmpty ? 'Pick at least one interest' : null;

  bool get _valid =>
      _numberError == null &&
      _nameError == null &&
      _routeError == null &&
      _interestError == null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year, now.month, now.day)
          .add(const Duration(days: 120)),
      helpText: 'Journey date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<PlaceSuggestion?> _pickStation({
    required String title,
    required PlaceSuggestion current,
  }) {
    return showAppSheet<PlaceSuggestion>(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SheetHeader(
            title: title,
            subtitle: 'Choose from popular stations.',
          ),
          Flexible(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              children: [
                for (final station in MockPlaces.trainStations)
                  ListTile(
                    onTap: () => Navigator.of(context).pop(station),
                    leading: Icon(
                      station.name == current.name
                          ? Icons.check_circle_rounded
                          : Icons.train_outlined,
                      color: station.name == current.name
                          ? AppColors.orange
                          : AppColors.textSecondary,
                      size: 20,
                    ),
                    title: Text(
                      station.name,
                      style: AppTextStyles.bodyStrong.copyWith(fontSize: 13.5),
                    ),
                    subtitle: Text(
                      station.address,
                      style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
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
    setState(() => _saving = true);
    final dob = context.read<SessionController>().profile?.dateOfBirth;
    final age = dob == null
        ? 25
        : (DateTime.now().difference(dob).inDays / 365.25).floor().clamp(16, 99);
    final result = await app.saveTrainProfile(
      TrainProfile(
        trainNumber: _number.text.trim(),
        trainName: _name.text.trim(),
        journeyDate: _date,
        boarding: _boarding.name,
        destination: _destination.name,
        coachType: _coach,
        seat: _seat.text.trim(),
        language: _language,
        interests: _interests.toList(),
        intro: _intro.text.trim(),
      ),
      age,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    showAppSnack(context, result.message, error: !result.ok);
    if (!result.ok) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.train);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();

    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: _saving ? 'Saving…' : 'Save train journey',
          icon: Icons.check_rounded,
          loading: _saving,
          onPressed: () => _submit(app),
        ),
        note:
            'Saved to the Chaloo cloud. Your seat number is never shown to others.',
      ),
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Train journey',
            subtitle: 'Help co-passengers find you',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              children: [
                const InfoBanner(
                  icon: Icons.lock_outline_rounded,
                  message:
                      'Only your first name, route, train number, coach type and interests are visible. Exact seat and phone number stay private.',
                ),
                const SizedBox(height: 20),
                const FieldLabel('Train number', trailing: 'Required'),
                ChalooTextField(
                  controller: _number,
                  hint: 'e.g. 12057',
                  prefixIcon: Icons.tag_rounded,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 5,
                  errorText: _numberError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                const FieldLabel('Train name', trailing: 'Required'),
                ChalooTextField(
                  controller: _name,
                  hint: 'e.g. Jan Shatabdi Express',
                  prefixIcon: Icons.train_rounded,
                  textCapitalization: TextCapitalization.words,
                  errorText: _nameError,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Journey date'),
                PickerField(
                  value: Formatters.dayMonthYear(_date),
                  hint: 'Pick a date',
                  icon: Icons.calendar_month_rounded,
                  onTap: _pickDate,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FieldLabel('Boarding'),
                          PickerField(
                            value: _boarding.name,
                            hint: 'Station',
                            icon: Icons.trip_origin_rounded,
                            onTap: () async {
                              final place = await _pickStation(
                                title: 'Boarding station',
                                current: _boarding,
                              );
                              if (place != null) {
                                setState(() => _boarding = place);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const FieldLabel('Destination'),
                          PickerField(
                            value: _destination.name,
                            hint: 'Station',
                            icon: Icons.place_outlined,
                            errorText: _routeError,
                            onTap: () async {
                              final place = await _pickStation(
                                title: 'Destination station',
                                current: _destination,
                              );
                              if (place != null) {
                                setState(() => _destination = place);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const FieldLabel('Coach type'),
                ChoicePills<String>(
                  options: AppConstants.coachTypes,
                  selected: _coach,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _coach = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Seat', trailing: 'Optional • private'),
                ChalooTextField(
                  controller: _seat,
                  hint: 'e.g. B3-42',
                  prefixIcon: Icons.event_seat_outlined,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 12,
                ),
                const SizedBox(height: 6),
                Text(
                  'Your seat helps you compare coaches, but it is never shown on your public card.',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Language'),
                ChoicePills<String>(
                  options: AppConstants.languages,
                  selected: _language,
                  labelFor: (value) => value,
                  onSelected: (value) => setState(() => _language = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Interests', trailing: 'Pick at least one'),
                MultiChoicePills<String>(
                  options: AppConstants.interests,
                  selected: _interests,
                  labelFor: (value) => value,
                  onToggle: (value, selected) {
                    setState(() {
                      if (selected) {
                        _interests.add(value);
                      } else {
                        _interests.remove(value);
                      }
                    });
                  },
                ),
                if (_interestError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 4),
                    child: Text(
                      _interestError!,
                      style:
                          AppTextStyles.caption.copyWith(color: AppColors.error),
                    ),
                  ),
                const SizedBox(height: 18),
                const FieldLabel('Intro', trailing: 'Optional'),
                ChalooTextField(
                  controller: _intro,
                  hint: 'What should co-passengers know?',
                  maxLines: 3,
                  maxLength: 240,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                const InfoBanner(
                  icon: Icons.verified_user_outlined,
                  message:
                      'Chaloo does not verify train tickets, identity or co-passengers. Meet in public, and never share OTPs or banking details.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
