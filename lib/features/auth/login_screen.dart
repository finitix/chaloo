import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../services/phone_auth_service.dart';
import '../../state/session_controller.dart';
import 'otp_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phone = TextEditingController();
  bool _working = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String get _digits => _phone.text.replaceAll(RegExp(r'\D'), '');

  Future<void> _sendOtp() async {
    if (_working) return;
    final digits = _digits;
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      setState(() {
        _error = 'Enter a valid 10-digit mobile number starting with 6, 7, 8 or 9.';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _working = true;
      _error = null;
    });

    PhoneOtpChallenge challenge;
    try {
      challenge = await PhoneAuthService.requestOtp(digits);
    } on PhoneAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = error.message;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _working = false;
        _error = 'Could not send the code. Check your connection and try again.';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _working = false);

    final result = await Navigator.of(context).push<PhoneVerificationResult>(
      MaterialPageRoute(builder: (_) => OtpScreen(challenge: challenge)),
    );
    if (!mounted) return;

    if (result == null || result.cancelled) return;
    if (result.error != null || result.phone == null) {
      showAppSnack(
        context,
        result.error ?? 'Phone verification did not complete.',
        error: true,
      );
      return;
    }

    await _completeSignIn(result.phone!);
  }

  Future<void> _completeSignIn(String phone) async {
    setState(() {
      _working = true;
      _error = null;
    });

    final signIn = await context
        .read<SessionController>()
        .signInWithVerifiedPhone(phone);
    if (!mounted) return;
    setState(() => _working = false);

    if (signIn.error != null) {
      showAppSnack(
        context,
        'Number verified, but the profile database is unavailable: ${signIn.error}',
        error: true,
      );
    }
    context.go(signIn.signedIn ? AppRoutes.home : AppRoutes.profileSetup);
  }

  Future<void> _openDemo() async {
    if (_working) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _working = true;
      _error = null;
    });
    await context.read<SessionController>().startDemoSession();
    if (!mounted) return;
    setState(() => _working = false);
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return ChalooPage(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/chaloo_wordmark.png',
                width: 116,
                fit: BoxFit.contain,
                semanticLabel: 'Chaloo',
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  'BY ${AppConstants.company}',
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 46),
          Text(
            "Let's get you\nmoving.",
            style: AppTextStyles.display.copyWith(fontSize: 42),
          ),
          const SizedBox(height: 14),
          Text(
            'Enter your mobile number. We will text a 6-digit code to confirm it is yours.',
            style: AppTextStyles.body.copyWith(fontSize: 15),
          ),
          const SizedBox(height: 32),
          _PhoneField(
            controller: _phone,
            enabled: !_working,
            hasError: _error != null,
            onSubmitted: (_) => _sendOtp(),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  size: 15,
                  color: AppColors.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _error!,
                    style: AppTextStyles.caption.copyWith(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: _working ? 'Sending code…' : 'Send OTP',
            icon: Icons.sms_outlined,
            loading: _working,
            onPressed: _working ? null : _sendOtp,
          ),
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Explore with demo profile',
            icon: Icons.science_outlined,
            height: 48,
            onPressed: _working ? null : _openDemo,
          ),
          const SizedBox(height: 6),
          Text(
            'Demo mode skips SMS OTP so you can check the app. The demo profile stays on this phone and is not a verified identity; community posts use a hashed demo identity.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                Icons.lock_outline_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Your number is used only to identify your account and is never shown publicly.',
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const _StepsCard(),
          const SizedBox(height: 26),
          Text(
            'By continuing you agree to the Terms and Privacy notice. '
            'The one-time password is delivered by SMS through phone.email; standard message rates may apply.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _PhoneField extends StatelessWidget {
  final TextEditingController controller;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  const _PhoneField({
    required this.controller,
    required this.enabled,
    required this.hasError,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasError ? AppColors.error : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.cardElevated,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'IN',
                  style: AppTextStyles.label.copyWith(color: AppColors.orange),
                ),
                const SizedBox(width: 6),
                Text('+91', style: AppTextStyles.bodyStrong),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              maxLength: 11,
              inputFormatters: [_PhoneInputFormatter()],
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              style: AppTextStyles.bodyStrong.copyWith(
                fontSize: 18,
                letterSpacing: 0.8,
              ),
              decoration: InputDecoration(
                counterText: '',
                filled: false,
                hintText: '98765 43210',
                hintStyle: AppTextStyles.body.copyWith(
                  fontSize: 17,
                  color: AppColors.textMuted,
                  letterSpacing: 0.8,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 10 ? digits.substring(0, 10) : digits;
    final text = limited.length > 5
        ? '${limited.substring(0, 5)} ${limited.substring(5)}'
        : limited;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B1612), AppColors.card],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: AppColors.orange,
              ),
              const SizedBox(width: 8),
              Text(
                'HOW IT WORKS',
                style: AppTextStyles.label.copyWith(color: AppColors.orange),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _Step(number: '1', text: 'Enter your mobile number'),
          const SizedBox(height: 8),
          const _Step(number: '2', text: 'Type the 6-digit code from the SMS'),
          const SizedBox(height: 8),
          const _Step(
            number: '3',
            text: 'New here? Create your profile. Already registered? Go straight home.',
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final String number;
  final String text;

  const _Step({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.orange,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.body.copyWith(fontSize: 12.5),
          ),
        ),
      ],
    );
  }
}
