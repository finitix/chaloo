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
import '../../core/widgets/inputs.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../data/mock_data/mock_data.dart';
import '../../data/models/buddy.dart';
import '../../data/models/location_models.dart';
import '../../state/app_controller.dart';
import '../community/widgets/community_widgets.dart';

class BuddyGroupCreateScreen extends StatefulWidget {
  const BuddyGroupCreateScreen({super.key});

  @override
  State<BuddyGroupCreateScreen> createState() => _BuddyGroupCreateScreenState();
}

class _BuddyGroupCreateScreenState extends State<BuddyGroupCreateScreen> {
  final TextEditingController _name = TextEditingController();
  final Set<String> _selected = {};
  PlaceSuggestion _source = MockPlaces.chandigarhUniversity;
  PlaceSuggestion _destination = MockPlaces.mohali;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String _time = '9:00 AM';
  bool _attempted = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year, now.month, now.day)
          .add(const Duration(days: 120)),
      helpText: 'Travel date',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickPlace({required bool source}) async {
    final place = await showPlacePicker(
      context,
      title: source ? 'Pick-up point' : 'Destination',
    );
    if (place == null) return;
    setState(() {
      if (source) {
        _source = place;
      } else {
        _destination = place;
      }
    });
  }

  Future<void> _create(AppController app) async {
    setState(() => _attempted = true);
    if (_name.text.trim().isEmpty) {
      showAppSnack(context, 'Give your group a name.', error: true);
      return;
    }
    if (_selected.isEmpty) {
      showAppSnack(context, 'Select at least one buddy.', error: true);
      return;
    }
    final buddies = app.connectedBuddies
        .where((buddy) => _selected.contains(buddy.id))
        .toList();
    final outcome = await app.createBuddyGroup(
      name: _name.text.trim(),
      source: _source,
      destination: _destination,
      travelDate: _date,
      time: _time,
      buddies: buddies,
    );
    if (!mounted) return;
    if (!outcome.ok || outcome.value == null) {
      showAppSnack(context, outcome.message, error: true);
      return;
    }
    context.pushReplacement(AppRoutes.groupDetails(outcome.value!.id));
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final buddies = app.connectedBuddies;

        if (buddies.isEmpty) {
          return ChalooPage(
            child: Column(
              children: [
                const ChalooAppBar(title: 'Create travel group'),
                Expanded(
                  child: EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'Connect a buddy first',
                    message:
                        'Add at least one travel buddy before creating a group.',
                    actionLabel: 'Find buddies',
                    onAction: () => context.push(AppRoutes.buddies),
                  ),
                ),
              ],
            ),
          );
        }

        return ChalooPage(
          bottomBar: BottomCta(
            child: PrimaryButton(
              label: 'Create group',
              icon: Icons.group_add_rounded,
              onPressed: () => _create(app),
            ),
            note:
                'Group members can chat and plan the trip together in one place.',
          ),
          child: Column(
            children: [
              const ChalooAppBar(
                title: 'Create travel group',
                subtitle: 'Plan one ride together',
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
                  children: [
                    const FieldLabel('Group name', trailing: 'Required'),
                    ChalooTextField(
                      controller: _name,
                      hint: 'e.g. Mohali morning crew',
                      prefixIcon: Icons.groups_rounded,
                      textCapitalization: TextCapitalization.words,
                      maxLength: 40,
                      errorText: _attempted && _name.text.trim().isEmpty
                          ? 'Add a group name'
                          : null,
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 18),
                    const FieldLabel('Route'),
                    Row(
                      children: [
                        Expanded(
                          child: PickerField(
                            value: _source.name,
                            hint: 'Pick-up',
                            icon: Icons.trip_origin_rounded,
                            onTap: () => _pickPlace(source: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PickerField(
                            value: _destination.name,
                            hint: 'Destination',
                            icon: Icons.place_outlined,
                            onTap: () => _pickPlace(source: false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel('Travel date'),
                              PickerField(
                                value: Formatters.dayMonthYear(_date),
                                hint: 'Pick a date',
                                icon: Icons.calendar_month_rounded,
                                onTap: _pickDate,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const FieldLabel('Time'),
                              PickerField(
                                value: _time,
                                hint: 'Pick a time',
                                icon: Icons.schedule_rounded,
                                onTap: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: const TimeOfDay(
                                      hour: 9,
                                      minute: 0,
                                    ),
                                  );
                                  if (picked != null) {
                                    setState(() {
                                      _time = picked.format(context);
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Text('Buddies', style: AppTextStyles.h3),
                        const Spacer(),
                        Text(
                          '${_selected.length} of ${buddies.length} selected',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ChalooCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < buddies.length; i++) ...[
                            _BuddyCheckRow(
                              buddy: buddies[i],
                              selected: _selected.contains(buddies[i].id),
                              onChanged: (value) => setState(() {
                                if (value) {
                                  _selected.add(buddies[i].id);
                                } else {
                                  _selected.remove(buddies[i].id);
                                }
                              }),
                            ),
                            if (i != buddies.length - 1)
                              const Divider(height: 1, color: AppColors.border),
                          ],
                        ],
                      ),
                    ),
                    if (_attempted && _selected.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 4),
                        child: Text(
                          'Select at least one buddy.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    const InfoBanner(
                      icon: Icons.shield_outlined,
                      message:
                          'Only first names and Chaloo avatars are shared inside the group. Phone numbers stay hidden.',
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

class _BuddyCheckRow extends StatelessWidget {
  final TravelBuddy buddy;
  final bool selected;
  final ValueChanged<bool> onChanged;

  const _BuddyCheckRow({
    required this.buddy,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!selected),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            ProfileAvatar(
              name: buddy.name,
              seed: buddy.avatarSeed,
              size: 36,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    buddy.name,
                    style: AppTextStyles.bodyStrong.copyWith(fontSize: 13),
                  ),
                  Text(
                    '${buddy.from} → ${buddy.to}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(fontSize: 10),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: selected,
                onChanged: (value) => onChanged(value ?? false),
                activeColor: AppColors.orange,
                checkColor: AppColors.black,
                side: const BorderSide(color: AppColors.border, width: 1.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
