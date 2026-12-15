import 'package:intl/intl.dart';

/// Utilities for formatting ISO timestamps safely in local time.
abstract final class DateFormatter {
  static final DateFormat _timeFormat = DateFormat('HH:mm:ss');
  static final DateFormat _dateTimeFormat = DateFormat('MMM d, yyyy • HH:mm:ss');

  static String formatTimestamp(DateTime? dateTime, {String fallback = 'Never'}) {
    if (dateTime == null) return fallback;
    final local = dateTime.toLocal();
    return _dateTimeFormat.format(local);
  }

  static String formatTimeOnly(DateTime? dateTime, {String fallback = '--'}) {
    if (dateTime == null) return fallback;
    return _timeFormat.format(dateTime.toLocal());
  }

  static String formatRelative(DateTime? dateTime, {String fallback = 'Never'}) {
    if (dateTime == null) return fallback;
    final diff = DateTime.now().difference(dateTime.toLocal());
    if (diff.isNegative || diff.inSeconds < 5) {
      return 'Just now';
    }
    if (diff.inSeconds < 60) {
      return '${diff.inSeconds}s ago';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    return '${diff.inDays}d ago';
  }
}
