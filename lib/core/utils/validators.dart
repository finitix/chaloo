import 'package:flutter/services.dart';

abstract final class Validators {
  static String? phone(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Enter your mobile number';
    if (digits.length != 10) return 'Enter a 10-digit mobile number';
    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
      return 'Indian mobile numbers start with 6, 7, 8 or 9';
    }
    return null;
  }

  static String? otp(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Enter the 6-digit OTP';
    if (digits.length != 6) return 'OTP must be 6 digits';
    return null;
  }

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter your full name';
    if (name.length < 3) return 'Name is too short';
    if (!RegExp(r"^[A-Za-z][A-Za-z .'\-]{2,49}$").hasMatch(name)) {
      return 'Use letters, spaces, dots or hyphens';
    }
    return null;
  }

  static String? username(String? value) {
    final username = value?.trim().toLowerCase() ?? '';
    if (username.isEmpty) return 'Choose a username';
    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(username)) {
      return '3–20 characters: a–z, 0–9 or _';
    }
    return null;
  }

  static String? dateOfBirth(DateTime? dob) {
    if (dob == null) return 'Select your date of birth';
    final now = DateTime.now();
    if (dob.isAfter(now)) return 'Date of birth cannot be in the future';
    final age = now.difference(dob).inDays / 365.25;
    if (age < 13) return 'You must be at least 13 years old';
    if (age > 110) return 'Please check the date of birth';
    return null;
  }

  static String? amount(
    String? value, {
    double min = 1,
    double max = 100000,
  }) {
    final cleaned = (value ?? '').replaceAll(RegExp(r'[^0-9.]'), '');
    if (cleaned.isEmpty) return 'Enter an amount';
    final parsed = double.tryParse(cleaned);
    if (parsed == null) return 'Enter a valid amount';
    if (parsed < min) return 'Minimum is ₹${min.round()}';
    if (parsed > max) return 'Maximum is ₹${max.round()}';
    return null;
  }

  static String? trainNumber(String? value) {
    final number = value?.trim() ?? '';
    if (number.isEmpty) return 'Enter the train number';
    if (!RegExp(r'^\d{4,6}$').hasMatch(number)) {
      return 'Train numbers have 4–6 digits';
    }
    return null;
  }

  static String? flightNumber(String? value) {
    final number = value?.trim().toUpperCase() ?? '';
    if (number.isEmpty) return 'Enter the flight number';
    if (!RegExp(r'^[A-Z0-9]{2,3} ?\d{2,4}$').hasMatch(number)) {
      return 'Try a format like AI 864 or 6E 2134';
    }
    return null;
  }

  static String? requiredText(String? value, String label, {int min = 2}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter $label';
    if (text.length < min) return '${_capitalize(label)} is too short';
    return null;
  }

  static String? optionalText(String? value, String label, {int max = 200}) {
    final text = value?.trim() ?? '';
    if (text.length > max) return 'Keep $label under $max characters';
    return null;
  }

  static String? passwordlessOtp(String? value) => otp(value);

  static String _capitalize(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
