// Date Utils
// Date formatting and manipulation utilities

import 'package:intl/intl.dart';

class DateUtils {
  /// Format time ago (e.g., "il y a 2j", "il y a 3h")
  static String formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 30) {
      return DateFormat('dd MMM yyyy').format(dateTime);
    } else if (difference.inDays > 0) {
      return 'il y a ${difference.inDays}j';
    } else if (difference.inHours > 0) {
      return 'il y a ${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return 'il y a ${difference.inMinutes}min';
    } else {
      return 'à l\'instant';
    }
  }

  /// Format date to readable string
  static String formatDate(DateTime dateTime) {
    return DateFormat('dd MMMM yyyy', 'fr_FR').format(dateTime);
  }

  /// Format time to HH:mm
  static String formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  /// Format date and time
  static String formatDateTime(DateTime dateTime) {
    return DateFormat('dd MMM yyyy à HH:mm', 'fr_FR').format(dateTime);
  }

  /// Format currency (FCFA)
  static String formatCurrency(double? amount) {
    if (amount == null) return 'Prix non spécifié';
    final format = NumberFormat.currency(symbol: 'FCFA', decimalDigits: 0);
    return format.format(amount);
  }

  /// Format number with space separator
  static String formatNumber(num number) {
    final s = number.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final idxFromEnd = s.length - i;
      buf.write(s[i]);
      if (idxFromEnd > 1 && idxFromEnd % 3 == 1) buf.write(' ');
    }
    return buf.toString();
  }
}

