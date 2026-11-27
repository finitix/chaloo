import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../state/session_controller.dart';

class EmergencyContactScreen extends StatefulWidget {
  const EmergencyContactScreen({super.key});

  @override
  State<EmergencyContactScreen> createState() =>
      _EmergencyContactScreenState();
}

class _EmergencyContactScreenState extends State<EmergencyContactScreen> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  String? _nameError;
  String? _phoneError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<SessionController>().profile;
    _name = TextEditingController(text: profile?.emergencyContactName ?? '');
    _phone = TextEditingController(text: profile?.emergencyContactPhone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    final nameError = name.isEmpty ? null : Validators.fullName(name);
    final phoneError = phone.isEmpty ? null : Validators.phone(phone);

    setState(() {
      _nameError = nameError;
      _phoneError = phoneError;
    });
    if (nameError != null || phoneError != null) {
      showAppSnack(context, 'Check the highlighted fields.', error: true);
      return;
    }
    if ((name.isEmpty) != (phone.isEmpty)) {
      setState(() {
        _nameError = name.isEmpty ? 'Add a name too' : null;
        _phoneError = phone.isEmpty ? 'Add a mobile number too' : null;
      });
      return;
    }

    final session = context.read<SessionController>();
    final current = session.profile;
    if (current == null) return;

    setState(() => _saving = true);
    await session.updateProfile(
      fullName: current.fullName,
      username: current.username,
      gender: current.gender,
      dateOfBirth: current.dateOfBirth,
      idType: current.idType,
      bio: current.bio,
      emergencyContactName: name,
      emergencyContactPhone: phone,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    showAppSnack(context, 'Emergency contact saved.');
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final contactName = session.profile?.emergencyContactName ?? '';

    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: _saving ? 'Saving…' : 'Save contact',
          icon: Icons.check_rounded,
          loading: _saving,
          onPressed: _save,
        ),
        note:
            'Saved on this device only. Chaloo does not call or message this contact.',
      ),
      child: Column(
        children: [
          const ChalooAppBar(
            title: 'Emergency contact',
            subtitle: 'Someone we can point you to in an emergency',
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
              children: [
                const InfoBanner(
                  icon: Icons.health_and_safety_outlined,
                  message:
                      'This contact is not shared with co-passengers, drivers or groups. Chaloo does not have an emergency dispatch service.',
                  color: AppColors.warning,
                ),
                const SizedBox(height: 20),
                if (contactName.isNotEmpty) ...[
                  ChalooCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Saved contact: $contactName',
                            style: AppTextStyles.captionStrong.copyWith(
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                const FieldLabel('Contact name'),
                ChalooTextField(
                  controller: _name,
                  hint: 'e.g. Aarav Sharma',
                  prefixIcon: Icons.person_pin_circle_outlined,
                  textCapitalization: TextCapitalization.words,
                  errorText: _nameError,
                  onChanged: (_) => setState(() => _nameError = null),
                ),
                const SizedBox(height: 18),
                const FieldLabel('Mobile number'),
                ChalooTextField(
                  controller: _phone,
                  hint: '10-digit mobile number',
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  errorText: _phoneError,
                  onChanged: (_) => setState(() => _phoneError = null),
                ),
                const SizedBox(height: 18),
                Text(
                  'Leave both fields empty to remove your emergency contact.',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
                const SizedBox(height: 20),
                ChalooCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Safety basics',
                        style: AppTextStyles.h3.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Share your live ride with people you trust outside Chaloo. Meet cash-exchange contacts in public places, and never share OTPs or banking details.',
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
