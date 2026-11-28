/// Formats a number as pesos, e.g. 1250 -> ₱1,250 and 99.5 -> ₱99.50
String formatPeso(double amount) {
  final isWhole = amount == amount.roundToDouble();
  final fixed = amount.toStringAsFixed(isWhole ? 0 : 2);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (match) => ',',
  );
  return '₱$whole${parts.length > 1 ? '.${parts[1]}' : ''}';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const _fullMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Shows "Today", "Yesterday", or a short date like "Nov 25".
String formatDate(DateTime date) {
  final now = DateTime.now();
  if (isSameDay(date, now)) return 'Today';
  if (isSameDay(date, now.subtract(const Duration(days: 1)))) {
    return 'Yesterday';
  }
  return '${_months[date.month - 1]} ${date.day}';
}

/// Shows "November 2026".
String formatMonthYear(DateTime date) =>
    '${_fullMonths[date.month - 1]} ${date.year}';