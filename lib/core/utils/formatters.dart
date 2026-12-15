import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;

class Fmt {
  Fmt._();

  static String price(double? value) {
    if (value == null) return '';
    final f = NumberFormat.currency(symbol: '\$', decimalDigits: value == value.roundToDouble() ? 0 : 2);
    return f.format(value);
  }

  static String co2(double kg) {
    if (kg >= 1000) return '${(kg / 1000).toStringAsFixed(1)} t';
    if (kg >= 100) return '${kg.toStringAsFixed(0)} kg';
    final rounded = kg.toStringAsFixed(1);
    return '${rounded.endsWith('.0') ? kg.toStringAsFixed(0) : rounded} kg';
  }

  static String compact(num value) => NumberFormat.compact().format(value);

  static String timeAgo(DateTime date) => timeago.format(date);

  static String date(DateTime date) => DateFormat('d MMM yyyy').format(date);

  static String time(DateTime date) => DateFormat('HH:mm').format(date);

  static String chatTime(DateTime date) {
    final now = DateTime.now();
    final sameDay = now.year == date.year && now.month == date.month && now.day == date.day;
    if (sameDay) return DateFormat('HH:mm').format(date);
    if (now.difference(date).inDays < 7) return DateFormat('EEE').format(date);
    return DateFormat('d MMM').format(date);
  }

  static String dayHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return DateFormat('EEEE, d MMM').format(date);
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}
