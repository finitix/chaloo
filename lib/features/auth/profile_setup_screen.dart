import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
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
import '../../core/widgets/status_badge.dart';
import '../../data/models/user_profile.dart';
import '../../services/media_service.dart';
import '../../state/session_controller.dart';
import 'selfie_camera_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _username = TextEditingController();

  int _step = 0;
  static const int _totalSteps = 3;

  Gender? _gender;
  DateTime? _dob;
  IdType _idType = IdType.aadhaar;

  PickedMedia? _idImage;
  PickedMedia? _selfie;
  bool _pickingId = false;
  bool _pickingSelfie = false;
  bool _faceCheckSkipped = false;
  bool _understood = false;
  bool _submitting = false;

  String? _nameError;
  String? _usernameError;
  String? _genderError;
  String? _dobError;
  bool? _usernameAvailable;
  bool _checkingUsername = false;
  Timer? _usernameTimer;
  int _usernameCheckSeq = 0;

  @override
  void initState() {
    super.initState();
    _name.addListener(() {
      if (_nameError != null) setState(() => _nameError = null);
    });
  }

  @override
  void dispose() {
    _usernameTimer?.cancel();
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  void _onUsernameChanged(String value) {
    final validation = Validators.username(value);
    final session = context.read<SessionController>();
    final trimmed = value.trim().toLowerCase();
    setState(() {
      _usernameError = value.isEmpty ? null : validation;
      _usernameAvailable = validation == null
          ? session.isUsernameAvailable(trimmed)
          : null;
    });

    _usernameTimer?.cancel();
    if (validation != null || trimmed.isEmpty) return;

    final seq = ++_usernameCheckSeq;
    _usernameTimer = Timer(const Duration(milliseconds: 450), () async {
      if (!mounted) return;
      setState(() => _checkingUsername = true);
      final available = await session.isUsernameAvailableCloud(trimmed);
      if (!mounted || seq != _usernameCheckSeq) return;
      setState(() {
        _checkingUsername = false;
        _usernameAvailable = available;
        if (!available) _usernameError = 'That username is already taken';
      });
    });
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final initial = _dob ?? DateTime(now.year - 20, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 110),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      helpText: 'Date of birth',
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.orange,
                onPrimary: AppColors.black,
                surface: AppColors.card,
              ),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dob = picked;
      _dobError = Validators.dateOfBirth(picked);
    });
  }

  void _continue() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_step == 0) {
      final nameError = Validators.fullName(_name.text);
      final usernameError = Validators.username(_username.text);
      final usernameTaken = usernameError == null &&
          !context.read<SessionController>().isUsernameAvailable(_username.text);
      setState(() {
        _nameError = nameError;
        _usernameError = usernameTaken ? 'That username is already taken' : usernameError;
        _genderError = _gender == null ? 'Select an option' : null;
        _dobError = Validators.dateOfBirth(_dob);
      });
      if (_nameError != null ||
          _usernameError != null ||
          _genderError != null ||
          _dobError != null) {
        return;
      }
      setState(() => _step = 1);
      return;
    }
    if (_step == 1) {
      setState(() => _step = 2);
      return;
    }
    _finish();
  }

  Future<void> _finish() async {
    if (_selfie == null) {
      showAppSnack(
        context,
        'Take your selfie with the front camera to finish setup.',
        error: true,
      );
      return;
    }
    if (!_understood) {
      showAppSnack(
        context,
        'Confirm that you understand Chaloo does not automatically verify your identity.',
        error: true,
      );
      return;
    }
    setState(() => _submitting = true);
    final session = context.read<SessionController>();
    final result = await session.createProfile(
      fullName: _name.text,
      username: _username.text,
      gender: _gender ?? Gender.preferNotToSay,
      dateOfBirth: _dob ?? DateTime(2000),
      idType: _idType,
      idSubmitted: _idImage != null,
      selfieSubmitted: _selfie != null,
      idDocument: _idImage?.bytes,
      selfie: _selfie?.bytes,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result.usernameTaken) {
      setState(() {
        _step = 0;
        _usernameAvailable = false;
        _usernameError = result.message;
      });
      showAppSnack(context, result.message, error: true);
      return;
    }
    if (!result.cloudSaved) {
      showAppSnack(context, result.message, error: true);
    } else if (result.message.contains('failed')) {
      showAppSnack(context, result.message, error: true);
    }
    context.go(AppRoutes.profileSuccess);
  }

  void _back() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_step > 0) {
      setState(() => _step--);
      return;
    }
    _changeNumber();
  }

  Future<void> _changeNumber() async {
    final leave = await showConfirmDialog(
      context,
      title: 'Leave setup?',
      message:
          'You will return to the mobile number screen. Nothing from this profile is saved yet.',
      confirmLabel: 'Leave',
      danger: true,
    );
    if (!leave || !mounted) return;
    await context.read<SessionController>().logout();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  Future<void> _pickIdImage() async {
    setState(() => _pickingId = true);
    final result = await MediaService.pickFromGallery();
    if (!mounted) return;
    setState(() => _pickingId = false);
    if (result.media != null) {
      setState(() => _idImage = result.media);
    } else if (result.error != null) {
      _showMediaError(result);
    }
  }

  Future<void> _takeSelfie() async {
    if (_pickingSelfie) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final captured = await Navigator.of(context).push<PickedMedia>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const SelfieCameraScreen(),
      ),
    );
    if (!mounted || captured == null) return;

    setState(() => _pickingSelfie = true);
    final faceDetected = await MediaService.selfieContainsFace(captured.path);
    if (!mounted) return;
    setState(() => _pickingSelfie = false);

    if (faceDetected == false) {
      final retake = await showConfirmDialog(
        context,
        title: 'No face detected',
        message:
            'Keep your whole face inside the oval, look at the lens in good light, and take the selfie again. A photo without a visible face cannot be used.',
        confirmLabel: 'Retake',
        cancelLabel: 'Not now',
      );
      if (!mounted) return;
      if (retake) await _takeSelfie();
      return;
    }

    setState(() {
      _selfie = captured;
      _faceCheckSkipped = faceDetected == null;
    });
  }

  void _showMediaError(MediaPickResult result) {
    if (result.permissionPermanentlyDenied) {
      showConfirmDialog(
        context,
        title: 'Camera blocked',
        message: result.error ??
            'Camera permission is blocked. Enable camera access in Settings to take your live selfie.',
        confirmLabel: 'Open settings',
      ).then((open) {
        if (open) MediaService.openSystemSettings();
      });
      return;
    }
    showAppSnack(context, result.error!, error: true);
  }

  @override
  Widget build(BuildContext context) {
    return ChalooPage(
      bottomBar: BottomCta(
        child: Row(
          children: [
            if (_step > 0) ...[
              Expanded(
                flex: 2,
                child: SecondaryButton(
                  label: 'Back',
                  height: 52,
                  onPressed: _submitting ? null : _back,
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 3,
              child: PrimaryButton(
                label: _step == 2 ? 'Finish setup' : 'Continue',
                height: 52,
                icon: _step == 2 ? Icons.check_rounded : Icons.arrow_forward_rounded,
                loading: _submitting,
                onPressed: _continue,
              ),
            ),
          ],
        ),
        note:
            'Your ID and selfie are uploaded to private Chaloo storage. They are never shown to other travellers.',
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: Icons.arrow_back_rounded,
                onPressed: _back,
                filled: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StepProgress(
                  step: _step + 1,
                  total: _totalSteps,
                  labels: const ['Basics', 'ID document', 'Selfie'],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'PRIVATE',
                  style: AppTextStyles.label.copyWith(color: AppColors.orange),
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOut,
            child: switch (_step) {
              0 => _buildBasics(),
              1 => _buildIdentity(),
              _ => _buildSelfie(),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBasics() {
    return Column(
      key: const ValueKey('basics'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Introduce yourself.', style: AppTextStyles.h1),
        const SizedBox(height: 8),
        Text(
          'Your name and username help co-passengers recognise you. Your date of birth is used only for age rules.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 28),
        const FieldLabel('Full name'),
        ChalooTextField(
          controller: _name,
          hint: 'e.g. Arjun Mehta',
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          errorText: _nameError,
        ),
        const SizedBox(height: 18),
        const FieldLabel('Username'),
        ChalooTextField(
          controller: _username,
          hint: 'lowercase, 3–20 characters',
          textInputAction: TextInputAction.done,
          errorText: _usernameError,
          onChanged: _onUsernameChanged,
          suffixIcon: _checkingUsername
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : _usernameAvailable == null
                  ? null
                  : Icon(
                      _usernameAvailable!
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      size: 19,
                      color: _usernameAvailable!
                          ? AppColors.success
                          : AppColors.error,
                    ),
        ),
        if (_usernameAvailable != null && _usernameError == null)
          Padding(
            padding: const EdgeInsets.only(top: 7, left: 3),
            child: Text(
              _usernameAvailable!
                  ? '@${_username.text.trim().toLowerCase()} is available'
                  : 'That username is already taken',
              style: AppTextStyles.caption.copyWith(
                color: _usernameAvailable! ? AppColors.success : AppColors.error,
              ),
            ),
          ),
        const SizedBox(height: 20),
        const FieldLabel('Gender'),
        ChoicePills<Gender>(
          options: Gender.values,
          selected: _gender,
          labelFor: (gender) => gender.label,
          onSelected: (gender) => setState(() {
            _gender = gender;
            _genderError = null;
          }),
        ),
        if (_genderError != null)
          Padding(
            padding: const EdgeInsets.only(top: 7, left: 3),
            child: Text(
              _genderError!,
              style: AppTextStyles.caption.copyWith(color: AppColors.error),
            ),
          ),
        const SizedBox(height: 20),
        const FieldLabel('Date of birth'),
        PickerField(
          hint: 'Select your date of birth',
          icon: Icons.cake_outlined,
          value: _dob == null
              ? null
              : '${Formatters.dayMonthYear(_dob!)}  •  ${Formatters.age(_dob!)}',
          onTap: _selectDate,
          errorText: _dobError,
        ),
        const SizedBox(height: 22),
        const InfoBanner(
          icon: Icons.lock_outline_rounded,
          color: AppColors.textSecondary,
          message:
              'Your phone number is never shown to other travellers by default.',
        ),
      ],
    );
  }

  Widget _buildIdentity() {
    return Column(
      key: const ValueKey('identity'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Choose an ID type.', style: AppTextStyles.h1),
        const SizedBox(height: 8),
        Text(
          'Pick the document you would use for verification. You can upload a preview image so this step feels complete.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 24),
        const FieldLabel('Government ID type'),
        ChoicePills<IdType>(
          options: IdType.values,
          selected: _idType,
          labelFor: (type) => type.label,
          onSelected: (type) => setState(() => _idType = type),
        ),
        const SizedBox(height: 24),
        const FieldLabel('ID image'),
        _UploadArea(
          child: _idImage == null
              ? Column(
                  children: [
                    const _UploadIcon(icon: Icons.badge_outlined),
                    const SizedBox(height: 14),
                    Text(
                      'Upload ${_idType.label} image',
                      style: AppTextStyles.bodyStrong,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'JPG or PNG • stored privately',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: _pickingId ? 'Opening gallery…' : 'Choose image',
                      icon: Icons.photo_library_outlined,
                      height: 44,
                      expand: false,
                      loading: _pickingId,
                      onPressed: _pickingId ? null : _pickIdImage,
                    ),
                  ],
                )
              : _IdPreview(
                  media: _idImage!,
                  onReplace: _pickingId ? null : _pickIdImage,
                  onRemove: () => setState(() => _idImage = null),
                ),
        ),
        const SizedBox(height: 20),
        const InfoBanner(
          icon: Icons.shield_outlined,
          color: AppColors.warning,
          message:
              'Do not type ID numbers into Chaloo. Your document is uploaded to a private Supabase bucket, never shown to other travellers, and never written to logs.',
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(
              Icons.skip_next_outlined,
              size: 16,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'You can add an ID image later from your profile.',
                style: AppTextStyles.caption,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSelfie() {
    return Column(
      key: const ValueKey('selfie'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('One quick selfie.', style: AppTextStyles.h1),
        const SizedBox(height: 8),
        Text(
          'Take a live selfie with the front camera. Gallery photos are not accepted here, so the face captured is yours right now.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.camera_front_rounded,
                size: 20,
                color: AppColors.orange,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How the camera is used', style: AppTextStyles.captionStrong.copyWith(
                      color: AppColors.white,
                      fontWeight: FontWeight.w600,
                    )),
                    const SizedBox(height: 4),
                    Text(
                      'The camera opens only when you tap the button below. Chaloo checks on this device that a face is visible, then uploads the photo to private storage for manual review. A face check is not liveness or identity verification.',
                      style: AppTextStyles.caption.copyWith(height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (_selfie == null)
          _UploadArea(
            child: Column(
              children: [
                const _UploadIcon(icon: Icons.person_outline_rounded),
                const SizedBox(height: 14),
                Text('Take your selfie', style: AppTextStyles.bodyStrong),
                const SizedBox(height: 4),
                Text(
                  'Front camera • live capture only',
                  style: AppTextStyles.caption,
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'Open front camera',
                  icon: Icons.photo_camera_front_outlined,
                  height: 46,
                  expand: false,
                  loading: _pickingSelfie,
                  onPressed: _pickingSelfie ? null : _takeSelfie,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.no_photography_outlined,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Gallery uploads are disabled for selfies.',
                        style: AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          _SelfiePreview(
            media: _selfie!,
            faceCheckSkipped: _faceCheckSkipped,
            onRetake: _pickingSelfie ? null : _takeSelfie,
            onRemove: () => setState(() {
              _selfie = null;
              _faceCheckSkipped = false;
            }),
          ),
        const SizedBox(height: 20),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => setState(() => _understood = !_understood),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: _understood,
                    onChanged: (value) =>
                        setState(() => _understood = value ?? false),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'I understand that Chaloo does not automatically verify my identity or government ID.',
                    style: AppTextStyles.caption.copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const StatusBadge(
              label: 'Verification not run',
              color: AppColors.warning,
              icon: Icons.shield_outlined,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'A separate manual review is required before anything is marked verified.',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _UploadArea extends StatelessWidget {
  final Widget child;

  const _UploadArea({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

class _UploadIcon extends StatelessWidget {
  final IconData icon;

  const _UploadIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: AppColors.orange.withValues(alpha: 0.1),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, size: 26, color: AppColors.orange),
    );
  }
}

class _IdPreview extends StatelessWidget {
  final PickedMedia media;
  final VoidCallback? onReplace;
  final VoidCallback onRemove;

  const _IdPreview({
    required this.media,
    required this.onReplace,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Image.memory(media.bytes, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 16,
              color: AppColors.success,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Image selected • uploaded privately on finish',
                style: AppTextStyles.caption.copyWith(color: AppColors.success),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            SmallPillButton(
              label: 'Replace',
              icon: Icons.swap_horiz_rounded,
              filled: false,
              onPressed: onReplace,
            ),
            const SizedBox(width: 8),
            SmallPillButton(
              label: 'Remove',
              icon: Icons.close_rounded,
              filled: false,
              onPressed: onRemove,
            ),
          ],
        ),
      ],
    );
  }
}

class _SelfiePreview extends StatelessWidget {
  final PickedMedia media;
  final bool faceCheckSkipped;
  final VoidCallback? onRetake;
  final VoidCallback onRemove;

  const _SelfiePreview({
    required this.media,
    required this.faceCheckSkipped,
    required this.onRetake,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final Uint8List bytes = media.bytes;
    return Column(
      children: [
        Center(
          child: Container(
            width: 164,
            height: 164,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.orange, width: 2),
            ),
            padding: const EdgeInsets.all(3),
            child: ClipOval(
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                width: 158,
                height: 158,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              faceCheckSkipped
                  ? Icons.info_outline_rounded
                  : Icons.check_circle_rounded,
              size: 15,
              color: faceCheckSkipped
                  ? AppColors.warning
                  : AppColors.success,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                faceCheckSkipped
                    ? 'Captured live — face check unavailable on this device'
                    : 'Captured live — a face was detected',
                style: AppTextStyles.caption.copyWith(
                  color: faceCheckSkipped
                      ? AppColors.warning
                      : AppColors.success,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SmallPillButton(
              label: 'Retake',
              icon: Icons.refresh_rounded,
              filled: false,
              onPressed: onRetake,
            ),
            const SizedBox(width: 8),
            SmallPillButton(
              label: 'Remove',
              icon: Icons.close_rounded,
              filled: false,
              onPressed: onRemove,
            ),
          ],
        ),
      ],
    );
  }
}
