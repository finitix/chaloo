import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../services/phone_auth_service.dart';

class PhoneVerificationResult {
  final String? phone;
  final String? error;
  final bool cancelled;

  const PhoneVerificationResult._({
    this.phone,
    this.error,
    this.cancelled = false,
  });

  const PhoneVerificationResult.success(String phone) : this._(phone: phone);
  const PhoneVerificationResult.failure(String error) : this._(error: error);
  const PhoneVerificationResult.cancelled() : this._(cancelled: true);
}

/// Collects the SMS code in Chaloo's own UI. The code is checked by
/// phone.email; nothing is treated as verified until they confirm it.
class OtpScreen extends StatefulWidget {
  final PhoneOtpChallenge challenge;

  const OtpScreen({super.key, required this.challenge});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  static const int _resendSeconds = 30;

  late PhoneOtpChallenge _challenge;
  final TextEditingController _otp = TextEditingController();
  final FocusNode _focus = FocusNode();

  Timer? _ticker;
  int _cooldown = _resendSeconds;
  bool _verifying = false;
  bool _resending = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _challenge = widget.challenge;
    _notice = _challenge.codeAlreadySent
        ? 'A code was sent recently. It stays valid for about 3 minutes.'
        : null;
    _startCooldown();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _otp.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _ticker?.cancel();
    setState(() => _cooldown = _resendSeconds);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldown <= 1) {
        timer.cancel();
        setState(() => _cooldown = 0);
      } else {
        setState(() => _cooldown -= 1);
      }
    });
  }

  Future<void> _verify() async {
    if (_verifying || _resending) return;
    final code = _otp.text.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      setState(() => _error = 'Enter all 6 digits from the SMS.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _error = null;
      _notice = null;
    });

    try {
      final phone = await PhoneAuthService.verifyOtp(
        challenge: _challenge,
        otp: code,
      );
      if (!mounted) return;
      Navigator.of(context).pop(PhoneVerificationResult.success(phone));
    } on PhoneAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = error.message;
      });
      _focus.requestFocus();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = 'Could not check the code. Please try again.';
      });
    }
  }

  Future<void> _resend() async {
    if (_cooldown > 0 || _verifying || _resending) return;
    setState(() {
      _resending = true;
      _error = null;
      _notice = null;
    });

    try {
      final challenge = await PhoneAuthService.requestOtp(_challenge.phone);
      if (!mounted) return;
      setState(() {
        _challenge = challenge;
        _resending = false;
        _otp.clear();
        _notice = challenge.codeAlreadySent
            ? 'The code already sent is still valid. Use the newest SMS you received.'
            : 'A new code is on its way.';
      });
      _startCooldown();
      _focus.requestFocus();
    } on PhoneAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _resending = false;
        _error = 'Could not send a new code. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = _challenge.phone;
    final pretty = phone.length == 10
        ? '+91 ${phone.substring(0, 5)} ${phone.substring(5)}'
        : phone;

    return ChalooPage(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(
              children: [
                CircleIconButton(
                  icon: Icons.arrow_back_rounded,
                  filled: true,
                  onPressed: () => Navigator.of(context).pop(
                    const PhoneVerificationResult.cancelled(),
                  ),
                ),
                const SizedBox(width: 12),
                Text('Verify your number', style: AppTextStyles.h3),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.orange.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sms_outlined,
                    size: 24,
                    color: AppColors.orange,
                  ),
                ),
                const SizedBox(height: 22),
                Text('Enter the 6-digit code', style: AppTextStyles.h1),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    text: 'We texted a code to ',
                    style: AppTextStyles.body.copyWith(fontSize: 15),
                    children: [
                      TextSpan(
                        text: pretty,
                        style: AppTextStyles.bodyStrong.copyWith(fontSize: 15),
                      ),
                      const TextSpan(text: '. It expires in a few minutes.'),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _otp,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  textAlign: TextAlign.center,
                  enabled: !_verifying,
                  maxLength: 6,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  style: AppTextStyles.numeric.copyWith(
                    fontSize: 27,
                    letterSpacing: 12,
                  ),
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _verify(),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '------',
                    hintStyle: AppTextStyles.numeric.copyWith(
                      fontSize: 27,
                      letterSpacing: 12,
                      color: AppColors.textMuted,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 18),
                    errorText: _error,
                  ),
                ),
                if (_error == null && _notice != null) ...[
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_notice!, style: AppTextStyles.caption),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 22),
                PrimaryButton(
                  label: _verifying ? 'Verifying…' : 'Verify and continue',
                  icon: Icons.check_circle_outline_rounded,
                  loading: _verifying,
                  onPressed: _verifying ? null : _verify,
                ),
                const SizedBox(height: 18),
                Center(
                  child: _cooldown > 0
                      ? Text(
                          'Resend code in ${_cooldown}s',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textMuted,
                          ),
                        )
                      : GhostButton(
                          label: _resending ? 'Sending…' : 'Resend code',
                          icon: Icons.refresh_rounded,
                          onPressed: _resending ? null : _resend,
                        ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: GhostButton(
                    label: 'Use a different number',
                    icon: Icons.edit_outlined,
                    color: AppColors.textSecondary,
                    onPressed: _verifying
                        ? null
                        : () => Navigator.of(context).pop(
                              const PhoneVerificationResult.cancelled(),
                            ),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Never share this code with anyone. Chaloo will not ask for it by call, email or chat. '
                  'SMS delivery and verification are handled by phone.email.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
