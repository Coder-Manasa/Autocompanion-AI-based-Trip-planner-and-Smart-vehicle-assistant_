import 'package:intl/intl.dart';
import '../models.dart';

const Map<String, String> currencySymbols = {
  'USD': '\$',
  'EUR': '€',
  'GBP': '£',
  'INR': '₹',
  'AUD': 'A\$',
  'CAD': 'C\$',
};

final _isoRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');

int? getDaysUntilExpiry(String expiryDate) {
  if (!_isoRegex.hasMatch(expiryDate)) return null;
  final now = DateTime.now();
  final todayUtc = DateTime.utc(now.year, now.month, now.day);
  final parts = expiryDate.split('-').map(int.parse).toList();
  final targetUtc = DateTime.utc(parts[0], parts[1], parts[2]);
  return targetUtc.difference(todayUtc).inDays;
}

ExpiryInfo getExpiryStatus(String expiryDate) {
  final daysLeft = getDaysUntilExpiry(expiryDate);
  if (daysLeft == null) {
    return const ExpiryInfo(
      status: ExpiryStatusType.none,
      daysLeft: null,
      label: 'No expiry',
    );
  }
  if (daysLeft < 0) {
    return ExpiryInfo(
      status: ExpiryStatusType.expired,
      daysLeft: daysLeft,
      label: 'Expired ${daysLeft.abs()}d ago',
    );
  }
  if (daysLeft == 0) {
    return const ExpiryInfo(
      status: ExpiryStatusType.expiring,
      daysLeft: 0,
      label: 'Expires today',
    );
  }
  if (daysLeft <= 30) {
    return ExpiryInfo(
      status: ExpiryStatusType.expiring,
      daysLeft: daysLeft,
      label: 'Expires in ${daysLeft}d',
    );
  }
  return ExpiryInfo(
    status: ExpiryStatusType.valid,
    daysLeft: daysLeft,
    label: 'Valid · ${daysLeft}d left',
  );
}

String formatShortDate(String isoDate) {
  if (!_isoRegex.hasMatch(isoDate)) return '—';
  final parts = isoDate.split('-').map(int.parse).toList();
  return DateFormat('MMM d, y').format(DateTime(parts[0], parts[1], parts[2]));
}

String formatCurrency(num amount, [String currency = 'USD']) {
  final symbol = currencySymbols[currency] ?? '\$';
  final formatted = NumberFormat('#,##0', 'en_US').format(amount.round());
  return '$symbol$formatted';
}

String getTodayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());
