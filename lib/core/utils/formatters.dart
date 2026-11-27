import 'package:intl/intl.dart';

abstract final class Formatters {
  static final DateFormat _dayMonth = DateFormat('d MMM');
  static final DateFormat _dayMonthYear = DateFormat('d MMM yyyy');
  static final DateFormat _weekdayDayMonth = DateFormat('EEE, d MMM');
  static final DateFormat _time = DateFormat('h:mm a');
  static final DateFormat _dayTime = DateFormat('d MMM, h:mm a');

  /// Indian digit grouping, e.g. 123456 -> ₹1,23,456.
  static String rupees(num value) => '₹${groupIndian(value.round())}';

  static String groupIndian(int value) {
    final negative = value < 0;
    final digits = value.abs().toString();
    if (digits.length <= 3) return '${negative ? '-' : ''}$digits';
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) groups.insert(0, rest);
    return '${negative ? '-' : ''}${groups.join(',')},$last3';
  }

  static String amount(double value) {
    if (value == value.roundToDouble()) return rupees(value);
    return '₹${value.toStringAsFixed(2)}';
  }

  static String dayMonth(DateTime date) => _dayMonth.format(date);
  static String dayMonthYear(DateTime date) => _dayMonthYear.format(date);
  static String weekdayDayMonth(DateTime date) => _weekdayDayMonth.format(date);
  static String time(DateTime date) => _time.format(date);
  static String dayTime(DateTime date) => _dayTime.format(date);

  static String dateTime(DateTime date) =>
      '${_dayMonthYear.format(date)} • ${_time.format(date)}';

  static String relative(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return _dayMonth.format(date);
  }

  static String distance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';
  }

  static String duration(int minutes) {
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '$hours hr' : '$hours hr $rest min';
  }

  static String maskPhone(String phone) {
    if (phone.length < 4) return phone;
    return '+91 ••••• ${phone.substring(phone.length - 4)}';
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'C';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  static String firstName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Traveller';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  static String greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  static String monthYear(DateTime date) => DateFormat('MMM yyyy').format(date);

  static String age(DateTime dob) {
    final now = DateTime.now();
    var years = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      years--;
    }
    return '$years yrs';
  }
}
