import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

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
import '../../data/models/user_profile.dart';
import '../../state/session_controller.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _bio;
  late final TextEditingController _emergencyName;
  late final TextEditingController _emergencyPhone;

  late Gender _gender;
  late IdType _idType;
  late DateTime _dob;

  String? _nameError;
  String? _usernameError;
  String? _dobError;
  String? _emergencyPhoneError;
  bool? _usernameAvailable;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<SessionController>().profile;
    _name = TextEditingController(text: profile?.fullName ?? '');
    _username = TextEditingController(text: profile?.username ?? '');
    _bio = TextEditingController(text: profile?.bio ?? '');
    _emergencyName =
        TextEditingController(text: profile?.emergencyContactName ?? '');
    _emergencyPhone =
        TextEditingController(text: profile?.emergencyContactPhone ?? '');
    _gender = profile?.gender ?? Gender.preferNotToSay;
    _idType = profile?.idType ?? IdType.aadhaar;
    _dob = profile?.dateOfBirth ?? DateTime(2000);
    _username.addListener(_checkUsername);
  }

  void _checkUsername() {
    final value = _username.text.trim();
    if (value.isEmpty) {
      setState(() {
        _usernameError = null;
        _usernameAvailable = null;
      });
      return;
    }
    final error = Validators.username(value);
    final available = error == null &&
        context.read<SessionController>().isUsernameAvailable(value);
    setState(() {
      _usernameError = error ?? (available ? null : 'That username is taken');
      _usernameAvailable = error == null && available;
    });
  }

  @override
  void dispose() {
    _username.removeListener(_checkUsername);
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _emergencyName.dispose();
    _emergencyPhone.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob,
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      helpText: 'Date of birth',
    );
    if (picked == null) return;
    setState(() {
      _dob = picked;
      _dobError = Validators.dateOfBirth(picked);
    });
  }

  Future<void> _save() async {
    final session = context.read<SessionController>();
    final nameError = Validators.fullName(_name.text);
    final usernameError = Validators.username(_username.text);
    final usernameTaken = usernameError == null &&
        !await session.isUsernameAvailableCloud(_username.text);
    if (!mounted) return;
    final phoneDigits = _emergencyPhone.text.replaceAll(RegExp(r'\D'), '');
    final emergencyError = phoneDigits.isEmpty
        ? null
        : Validators.phone(_emergencyPhone.text);

    setState(() {
      _nameError = nameError;
      _usernameError =
          usernameTaken ? 'That username is already taken' : usernameError;
      _dobError = Validators.dateOfBirth(_dob);
      _emergencyPhoneError = emergencyError;
    });

    if (_nameError != null ||
        _usernameError != null ||
        _dobError != null ||
        _emergencyPhoneError != null) {
      showAppSnack(context, 'Please check the highlighted fields.', error: true);
      return;
    }

    setState(() => _saving = true);
    final result = await session.updateProfile(
      fullName: _name.text,
      username: _username.text,
      gender: _gender,
      dateOfBirth: _dob,
      idType: _idType,
      bio: _bio.text,
      emergencyContactName: _emergencyName.text,
      emergencyContactPhone: _emergencyPhone.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.usernameTaken) {
      setState(() => _usernameError = 'That username is already taken');
      showAppSnack(context, result.message, error: true);
      return;
    }
    showAppSnack(
      context,
      result.cloudSaved
          ? 'Profile updated and synced to Supabase.'
          : 'Profile updated on this device — ${result.message}',
      error: !result.cloudSaved,
    );
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final profile = session.profile;

    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: _saving ? 'Saving…' : 'Save changes',
          icon: Icons.check_rounded,
          loading: _saving,
          onPressed: _save,
        ),
        note:
            'Changing details here never verifies your identity. ID numbers and images are not stored.',
      ),
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Edit profile',
            subtitle: 'Keep your co-passengers informed',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              children: [
                if (profile != null)
                  ChalooCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 17,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            session.isDemoSession
                                ? 'Demo profile — ${Formatters.maskPhone(profile.phone)} is not a verified number.'
                                : 'Mobile ${Formatters.maskPhone(profile.phone)} was verified with phone.email.',
                            style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                const FieldLabel('Full name'),
                ChalooTextField(
                  controller: _name,
                  hint: 'Your full name',
                  prefixIcon: Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words,
                  errorText: _nameError,
                  onChanged: (_) => setState(() => _nameError = null),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Username'),
                ChalooTextField(
                  controller: _username,
                  hint: 'e.g. chaloo_traveller',
                  prefixIcon: Icons.alternate_email_rounded,
                  errorText: _usernameError,
                  suffixIcon: _usernameAvailable == null
                      ? null
                      : Icon(
                          _usernameAvailable!
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: _usernameAvailable!
                              ? AppColors.success
                              : AppColors.error,
                        ),
                ),
                if (_usernameAvailable != null && _usernameError == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 4),
                    child: Text(
                      '@${_username.text.trim().toLowerCase()} is available',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.success,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                const FieldLabel('Gender'),
                ChoicePills<Gender>(
                  options: Gender.values,
                  selected: _gender,
                  labelFor: (value) => value.label,
                  onSelected: (value) => setState(() => _gender = value),
                ),
                const SizedBox(height: 20),
                const FieldLabel('Date of birth'),
                PickerField(
                  value: Formatters.dayMonthYear(_dob),
                  hint: 'Pick your date of birth',
                  icon: Icons.cake_outlined,
                  errorText: _dobError,
                  onTap: _pickDob,
                ),
                const SizedBox(height: 20),
                const FieldLabel('Government ID type'),
                ChoicePills<IdType>(
                  options: IdType.values,
                  selected: _idType,
                  labelFor: (value) => value.label,
                  onSelected: (value) => setState(() => _idType = value),
                ),
                const SizedBox(height: 8),
                Text(
                  'Only the ID type is saved. Document images and ID numbers are never stored.',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Bio', trailing: 'Optional'),
                ChalooTextField(
                  controller: _bio,
                  hint: 'A short line about you',
                  maxLines: 3,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 14),
                const InfoBanner(
                  icon: Icons.health_and_safety_outlined,
                  message:
                      'Emergency contact is only shown inside Chaloo and is never shared with co-passengers automatically.',
                ),
                const SizedBox(height: 18),
                const FieldLabel('Emergency contact name'),
                ChalooTextField(
                  controller: _emergencyName,
                  hint: 'e.g. Aarav Sharma',
                  prefixIcon: Icons.person_pin_circle_outlined,
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 18),
                const FieldLabel('Emergency contact mobile'),
                ChalooTextField(
                  controller: _emergencyPhone,
                  hint: '10-digit mobile number',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  errorText: _emergencyPhoneError,
                  onChanged: (_) =>
                      setState(() => _emergencyPhoneError = null),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
