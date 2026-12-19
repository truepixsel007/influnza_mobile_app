/// Formats an amount with Indian digit grouping, e.g. `₹1,28,500`.
String rupees(int amount) {
  final digits = amount.abs().toString();
  final sign = amount < 0 ? '-' : '';
  if (digits.length <= 3) return '$sign₹$digits';
  final tail = digits.substring(digits.length - 3);
  final head = digits
      .substring(0, digits.length - 3)
      .replaceAllMapped(RegExp(r'\B(?=(\d{2})+$)'), (_) => ',');
  return '$sign₹$head,$tail';
}

/// Shortens a count, e.g. `12500` to `12.5K`.
String compactCount(int value) {
  String trim(double v) =>
      v.toStringAsFixed(v >= 100 ? 0 : 1).replaceFirst(RegExp(r'\.0$'), '');
  if (value >= 1000000) return '${trim(value / 1000000)}M';
  if (value >= 1000) return '${trim(value / 1000)}K';
  return '$value';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String shortDate(DateTime date) => '${date.day} ${_months[date.month - 1]}';

/// Describes the time left until [deadline], e.g. `18h left to respond`.
String timeLeft(DateTime deadline, {DateTime? now}) {
  final left = deadline.difference(now ?? DateTime.now());
  if (left.isNegative) return 'Response time ended';
  if (left.inHours >= 48) return '${left.inDays}d left to respond';
  if (left.inHours >= 1) return '${left.inHours}h left to respond';
  return '${left.inMinutes}m left to respond';
}

/// Describes how long ago [date] was, e.g. `5h ago`.
String timeAgo(DateTime date, {DateTime? now}) {
  final passed = (now ?? DateTime.now()).difference(date);
  if (passed.inMinutes < 1) return 'Just now';
  if (passed.inHours < 1) return '${passed.inMinutes}m ago';
  if (passed.inDays < 1) return '${passed.inHours}h ago';
  if (passed.inDays < 7) return '${passed.inDays}d ago';
  return shortDate(date);
}

/// Describes a count of whole days until a deadline.
String daysLeftLabel(int days) => switch (days) {
  < 0 => 'Closed',
  0 => 'Last day',
  1 => '1 day left',
  _ => '$days days left',
};

/// For example `1 day` or `5 days`.
String dayCount(int days) => days == 1 ? '1 day' : '$days days';

/// Formats an amount in paise, e.g. `₹2,500` or `₹2,499.50`.
String money(int paise) {
  final rupeesPart = rupees(paise ~/ 100);
  final rest = paise.abs() % 100;
  return rest == 0 ? rupeesPart : '$rupeesPart.${rest.toString().padLeft(2, '0')}';
}

/// A budget range in paise, e.g. `₹5,000–₹15,000`.
String moneyRange(int? minPaise, int? maxPaise) => switch ((minPaise, maxPaise)) {
  (final min?, final max?) when min == max => money(min),
  (final min?, final max?) => '${money(min)}–${money(max)}',
  (final min?, null) => 'From ${money(min)}',
  (null, final max?) => 'Up to ${money(max)}',
  _ => 'Open budget',
};

/// A short order reference: the API's own number, or the end of a long id.
String shortRef(String reference) =>
    reference.length > 12 ? '#${reference.substring(reference.length - 6).toUpperCase()}' : reference;

/// A date and time, e.g. `4 Mar, 3:05 pm`.
String dateTime(DateTime date) {
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  return '${shortDate(date)}, $hour:$minute ${date.hour < 12 ? 'am' : 'pm'}';
}

/// A rating such as 4.8, or `New` before the first review.
String ratingLabel(double? rating) => rating == null ? 'New' : rating.toStringAsFixed(1);
