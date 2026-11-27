import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/config/backend_config.dart';

class PhoneAuthException implements Exception {
  final String message;

  const PhoneAuthException(this.message);

  @override
  String toString() => message;
}

/// An OTP that phone.email has accepted and delivered (or re-used).
class PhoneOtpChallenge {
  final String phone;
  final String cookie;
  final bool existingAccount;
  final String allowAuthName;
  final bool codeAlreadySent;

  const PhoneOtpChallenge({
    required this.phone,
    required this.cookie,
    required this.existingAccount,
    required this.allowAuthName,
    required this.codeAlreadySent,
  });
}

/// phone.email sign-in without the hosted page.
///
/// The official Flutter plugin drives the same two endpoints this class calls
/// (`/submit-login` and `/verify-login`), then exchanges the returned access
/// token at `eapi.phone.email/getuser`. Only the public client id is needed, so
/// the number and OTP can be collected by Chaloo's own screens.
abstract final class PhoneAuthService {
  static const String _deviceKey = 'chaloo.phone_email_device';

  static Future<String> deviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var device = prefs.getString(_deviceKey);
    if (device == null || device.isEmpty) {
      device = const Uuid().v4();
      await prefs.setString(_deviceKey, device);
    }
    return device;
  }

  /// Sends a 6-digit code to an Indian mobile number.
  static Future<PhoneOtpChallenge> requestOtp(String rawPhone) async {
    final phone = _normalizeIndianNumber(rawPhone, '91');
    if (phone == null) {
      throw const PhoneAuthException(
        'Enter a valid 10-digit Indian mobile number starting with 6, 7, 8 or 9.',
      );
    }

    final response = await _post(
      BackendConfig.phoneEmailSubmitUrl,
      {
        'phone_country': '+91',
        'phone_no': phone,
        'client_id': BackendConfig.phoneEmailClientId,
        'redirect_url': '',
      },
      cookie: null,
      timeoutMessage:
          'phone.email is taking too long to send the code. Try again.',
      unreachableMessage:
          'Could not reach phone.email. Check your connection and try again.',
    );

    final data = _decodeJson(response.body);
    final flag = _asInt(data?['flag']);

    switch (flag) {
      case 1:
      case 2:
      case 6:
        break;
      case 3:
        throw const PhoneAuthException(
          'Mobile sign-in is not configured correctly. Contact support.',
        );
      case 4:
        throw const PhoneAuthException(
          'Too many attempts on this number. Try again in a few minutes.',
        );
      case 5:
        throw const PhoneAuthException(
          'That mobile number was not accepted. Check it and try again.',
        );
      case 7:
        throw const PhoneAuthException(
          'Please wait 3 minutes before requesting another code.',
        );
      case 8:
        throw const PhoneAuthException(
          'The SMS provider is temporarily out of credit, so no code was sent. Try again later.',
        );
      default:
        throw const PhoneAuthException(
          'phone.email could not send the code. Try again.',
        );
    }

    final cookie = _sessionCookie(response);
    if (cookie == null) {
      throw const PhoneAuthException(
        'phone.email did not start a verification session. Try again.',
      );
    }

    return PhoneOtpChallenge(
      phone: phone,
      cookie: cookie,
      existingAccount: data?['flagNameExist'] == true,
      allowAuthName: data?['flag_allow_auth_name']?.toString() ?? '0',
      codeAlreadySent: flag == 2,
    );
  }

  /// Verifies the code and returns the number confirmed by phone.email.
  static Future<String> verifyOtp({
    required PhoneOtpChallenge challenge,
    required String otp,
  }) async {
    final code = otp.replaceAll(RegExp(r'\D'), '');
    if (code.length != 6) {
      throw const PhoneAuthException('Enter the 6-digit code from the SMS.');
    }

    final device = await deviceId();
    final response = await _post(
      BackendConfig.phoneEmailVerifyUrl,
      {
        'otp': code,
        'client_id': BackendConfig.phoneEmailClientId,
        'device': device,
        'business_name': '',
        'redirect_url': '',
        'fname': '',
        'lname': '',
        'ue': challenge.existingAccount ? '1' : '0',
        'flag_allow_auth_name': challenge.allowAuthName,
      },
      cookie: challenge.cookie,
      timeoutMessage:
          'phone.email is taking too long to check the code. Try again.',
      unreachableMessage:
          'Could not reach phone.email. Check your connection and try again.',
    );

    final data = _decodeJson(response.body);
    final flag = _asInt(data?['flag']);

    if (flag == 2) {
      throw const PhoneAuthException(
        'That code is incorrect or has expired. Request a new one.',
      );
    }
    if (flag != 1) {
      throw const PhoneAuthException(
        'The code could not be verified. Request a new one and try again.',
      );
    }

    // flag == 1 is phone.email's confirmation that this session's number was
    // verified with the code. getuser is only a cross-check: it can reject
    // tokens for accounts created without a name, which must not block sign-in.
    final token = data?['access_token']?.toString() ?? '';
    if (token.isNotEmpty) {
      String? confirmed;
      try {
        confirmed = await fetchVerifiedPhone(
          token,
        ).timeout(const Duration(seconds: 4));
      } catch (_) {
        confirmed = null;
      }
      if (confirmed != null && confirmed != challenge.phone) {
        throw const PhoneAuthException(
          'The verified number does not match the one you entered. Start again.',
        );
      }
      if (confirmed != null) return confirmed;
    }

    final echoed = data?['phone_no']?.toString() ?? '';
    if (echoed.isNotEmpty) {
      var digits = echoed.replaceAll(RegExp(r'\D'), '');
      if (digits.length == 12 && digits.startsWith('91')) {
        digits = digits.substring(2);
      }
      if (digits.length == 11 && digits.startsWith('0')) {
        digits = digits.substring(1);
      }
      if (digits.isNotEmpty && digits != challenge.phone) {
        throw const PhoneAuthException(
          'The verified number does not match the one you entered. Start again.',
        );
      }
    }
    return challenge.phone;
  }

  /// Exchanges a phone.email access token for the verified number.
  static Future<String> fetchVerifiedPhone(String accessToken) async {
    if (accessToken.trim().isEmpty) {
      throw const PhoneAuthException(
        'phone.email did not return a verification token.',
      );
    }

    http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(BackendConfig.phoneEmailUserInfoUrl),
            headers: const {
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {
              'access_token': accessToken,
              'client_id': BackendConfig.phoneEmailClientId,
            },
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const PhoneAuthException(
        'phone.email took too long to confirm your number. Try again.',
      );
    } catch (_) {
      throw const PhoneAuthException(
        'Could not reach phone.email. Check your connection and try again.',
      );
    }

    if (response.statusCode != 200) {
      throw PhoneAuthException(
        'phone.email could not verify this session (HTTP ${response.statusCode}).',
      );
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw const PhoneAuthException(
        'phone.email returned an unexpected response.',
      );
    }

    final status = body['status'];
    if (status is int && status != 1) {
      throw const PhoneAuthException(
        'This phone verification session is no longer valid. Start again.',
      );
    }

    final rawPhone = body['phone_no']?.toString() ?? '';
    final countryCode = body['country_code']?.toString() ?? '';
    final phone = _normalizeIndianNumber(rawPhone, countryCode);
    if (phone == null) {
      throw const PhoneAuthException(
        'phone.email did not return a usable mobile number. Chaloo currently supports Indian numbers.',
      );
    }
    return phone;
  }

  static Future<http.Response> _post(
    String url,
    Map<String, String> body, {
    required String? cookie,
    required String timeoutMessage,
    required String unreachableMessage,
  }) async {
    http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(url),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
              'Accept': 'application/json, text/plain, */*',
              'X-Requested-With': 'XMLHttpRequest',
              'Origin': 'https://auth.phone.email',
              'Referer': BackendConfig.phoneEmailAuthUrl,
              'User-Agent': BackendConfig.httpUserAgent,
              'Cookie': ?cookie,
            },
            body: body,
          )
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw PhoneAuthException(timeoutMessage);
    } catch (_) {
      throw PhoneAuthException(unreachableMessage);
    }

    if (response.statusCode != 200) {
      throw PhoneAuthException(
        'phone.email is unavailable right now (HTTP ${response.statusCode}). Try again.',
      );
    }
    return response;
  }

  /// Reads only PHPSESSID: the OTP is tied to that session between the send
  /// and verify calls.
  static String? _sessionCookie(http.Response response) {
    final header = response.headers['set-cookie'];
    if (header == null) return null;
    final match = RegExp(r'PHPSESSID=([^;,\s]+)').firstMatch(header);
    if (match == null) return null;
    return 'PHPSESSID=${match.group(1)}';
  }

  static Map<String, dynamic>? _decodeJson(String body) {
    try {
      final decoded = jsonDecode(body.trim());
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  static String? _normalizeIndianNumber(String rawPhone, String countryCode) {
    var digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    final country = countryCode.replaceAll(RegExp(r'\D'), '');

    if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    if (digits.length == 12 && digits.startsWith('91')) {
      digits = digits.substring(2);
    }
    if (country.isNotEmpty && country != '91') return null;
    if (digits.length != 10 || !RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return null;
    }
    return digits;
  }
}
